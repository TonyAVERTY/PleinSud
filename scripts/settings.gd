extends Node
# Paramètres communs aux trois sauvegardes (user://settings.cfg) : commandes, vidéo, audio, interface.

signal video_changed
signal ui_changed
signal bindings_changed
signal fov_changed

const AudioGen := preload("res://scripts/audio_gen.gd")

const ACTIONS := [
	{"id": "move_forward", "label": "Avancer", "default": KEY_Z},
	{"id": "move_back", "label": "Reculer", "default": KEY_S},
	{"id": "move_left", "label": "Aller à gauche", "default": KEY_Q},
	{"id": "move_right", "label": "Aller à droite", "default": KEY_D},
	{"id": "interact", "label": "Interagir", "default": KEY_E},
	{"id": "jump", "label": "Sauter", "default": KEY_SPACE},
	{"id": "sprint", "label": "Sprinter (ou double appui sur Avancer)", "default": KEY_CTRL},
	{"id": "crouch", "label": "S'accroupir (maintenir)", "default": KEY_C},
	{"id": "view", "label": "Changer de vue", "default": KEY_F5},
	{"id": "toggle_phone", "label": "Téléphone", "default": KEY_T},
	{"id": "toggle_map", "label": "Carte (afficher / masquer)", "default": KEY_TAB},
	{"id": "map_full", "label": "Carte agrandie", "default": KEY_M},
]
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const FPS_OPTIONS := [0, 30, 60, 120, 144]
const QUALITY := [
	{"name": "Faible", "msaa": Viewport.MSAA_DISABLED, "dir_shadows": false, "omni_shadows": false, "shadow_size": 1024, "shadow_splits": 2, "fog": false, "glow": false, "rain": 0},
	{"name": "Moyen", "msaa": Viewport.MSAA_2X, "dir_shadows": true, "omni_shadows": false, "shadow_size": 2048, "shadow_splits": 2, "fog": true, "glow": true, "rain": 1200},
	{"name": "Élevé", "msaa": Viewport.MSAA_4X, "dir_shadows": true, "omni_shadows": true, "shadow_size": 4096, "shadow_splits": 4, "fog": true, "glow": true, "rain": 2500},
]
const KEY_NAMES := {
	KEY_SPACE: "Espace", KEY_SHIFT: "Maj", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_ENTER: "Entrée",
	KEY_BACKSPACE: "Retour arrière", KEY_UP: "Haut", KEY_DOWN: "Bas", KEY_LEFT: "Gauche", KEY_RIGHT: "Droite",
	KEY_CAPSLOCK: "Verr. Maj",
}

var cfg_path := "user://settings.cfg"
var bindings := {}
var display_mode := 0                    # 0 fenêtré, 1 plein écran
var resolution := Vector2i(1280, 720)
var vsync := true
var fps_limit := 60                      # 0 = illimité
var quality := 1
var vol_master := 0.8
var vol_music := 0.6
var vol_sfx := 0.8
var mouse_sens := 1.0
var invert_y := false
var hud_scale := 1.0
var crosshair := true
var show_fps := false            # stats de rendu : réservées au réglage (Interface et souris)
var camera_bob := true                   # léger balancement de la caméra en marchant (première personne)
var reduce_motion := false               # « Mouvement réduit » : pas de glissement ni de fondu à l'ouverture des panneaux
var fov := 75.0
var map_on := true                       # minicarte affichée en jeu (Tab) : conservée d'une partie et d'une scène à l'autre

var music_player: AudioStreamPlayer
var _pad_stream: AudioStream
var sfx_players: Array = []
var sfx := {}
var _dirty := false
var _dirty_t := 0.0
var _last_test := 0.0


const GAME_TITLE := "Plein Sud"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().has("--test-sandbox"):
		cfg_path = "user://_test_settings.cfg"
	_migrate_old_user_dir()
	_setup_buses()
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", click)
	_defaults_controls()
	_load()
	apply_bindings()
	# Titre de la fenêtre.
	get_tree().root.title = GAME_TITLE
	apply_audio()
	apply_video()
	_setup_sounds()


const OLD_USER_DIR := "Kerdalu - Brume (prototype)"     # ancien nom du projet : ancien dossier des sauvegardes


func _migrate_old_user_dir() -> void:
	# Le projet s'appelle « Plein Sud » : son dossier de données change. Au premier lancement, les sauvegardes et réglages
	# de l'ancien dossier sont COPIÉS dans le nouveau (l'ancien reste intact).
	if OS.get_cmdline_user_args().has("--test-sandbox"):
		return
	var here := OS.get_user_data_dir()
	var old := here.get_base_dir().path_join(OLD_USER_DIR)
	if here.get_file() == OLD_USER_DIR or not DirAccess.dir_exists_absolute(old):
		return
	if DirAccess.dir_exists_absolute(here.path_join("saves")) or FileAccess.file_exists(here.path_join("settings.cfg")):
		return                                  # le nouveau dossier est déjà utilisé : rien à reprendre
	_copy_dir(old, here)


static func _copy_dir(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f in DirAccess.get_files_at(src):
		if not FileAccess.file_exists(dst.path_join(f)):
			DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for d in DirAccess.get_directories_at(src):
		_copy_dir(src.path_join(d), dst.path_join(d))


func _process(delta: float) -> void:
	if _dirty:
		_dirty_t -= delta
		if _dirty_t <= 0.0:
			save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _dirty:
		save_now()


# ---------- persistance ----------

func _defaults_controls() -> void:
	for a in ACTIONS:
		bindings[a["id"]] = a["default"]


func save_soon() -> void:
	_dirty = true
	_dirty_t = 0.4


func save_now() -> int:
	_dirty = false
	var c := ConfigFile.new()
	c.load(cfg_path)                      # garde les sections écrites par d'autres modules
	Pad.write_to(c)
	for a in ACTIONS:
		c.set_value("controls", a["id"], int(bindings[a["id"]]))
	c.set_value("video", "display_mode", display_mode)
	c.set_value("video", "res_x", resolution.x)
	c.set_value("video", "res_y", resolution.y)
	c.set_value("video", "vsync", vsync)
	c.set_value("video", "fps_limit", fps_limit)
	c.set_value("video", "quality", quality)
	c.set_value("audio", "master", vol_master)
	c.set_value("audio", "music", vol_music)
	c.set_value("audio", "sfx", vol_sfx)
	c.set_value("ui", "mouse_sens", mouse_sens)
	c.set_value("ui", "invert_y", invert_y)
	c.set_value("ui", "hud_scale", hud_scale)
	c.set_value("ui", "crosshair", crosshair)
	c.set_value("ui", "show_fps", show_fps)
	c.set_value("ui", "reduce_motion", reduce_motion)
	c.set_value("ui", "camera_bob", camera_bob)
	c.set_value("ui", "fov", fov)
	c.set_value("ui", "map_on", map_on)
	return c.save(cfg_path)


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(cfg_path) != OK:
		return
	for a in ACTIONS:
		var k := int(c.get_value("controls", a["id"], a["default"]))
		bindings[a["id"]] = k if k > 0 else a["default"]
	# ancien fichier (avant la carte) : Tab ouvrait le téléphone ; Tab devient la carte et T le téléphone
	if not c.has_section_key("controls", "toggle_map") and int(bindings["toggle_phone"]) == KEY_TAB:
		bindings["toggle_phone"] = KEY_T
	# deux actions ne doivent jamais partager la même touche
	var seen := {}
	for a in ACTIONS:
		var k: int = bindings[a["id"]]
		if seen.has(k):
			_defaults_controls()
			break
		seen[k] = true
	display_mode = clampi(int(c.get_value("video", "display_mode", 0)), 0, 1)
	resolution = Vector2i(int(c.get_value("video", "res_x", 1280)), int(c.get_value("video", "res_y", 720)))
	if resolution.x < 640 or resolution.y < 360:
		resolution = Vector2i(1280, 720)
	vsync = bool(c.get_value("video", "vsync", true))
	fps_limit = int(c.get_value("video", "fps_limit", 60))
	if not FPS_OPTIONS.has(fps_limit):
		fps_limit = 60
	quality = clampi(int(c.get_value("video", "quality", 1)), 0, QUALITY.size() - 1)
	vol_master = clampf(float(c.get_value("audio", "master", 0.8)), 0.0, 1.0)
	vol_music = clampf(float(c.get_value("audio", "music", 0.6)), 0.0, 1.0)
	vol_sfx = clampf(float(c.get_value("audio", "sfx", 0.8)), 0.0, 1.0)
	mouse_sens = clampf(float(c.get_value("ui", "mouse_sens", 1.0)), 0.2, 3.0)
	invert_y = bool(c.get_value("ui", "invert_y", false))
	hud_scale = clampf(float(c.get_value("ui", "hud_scale", 1.0)), 0.8, 1.5)
	crosshair = bool(c.get_value("ui", "crosshair", true))
	show_fps = bool(c.get_value("ui", "show_fps", false))
	reduce_motion = bool(c.get_value("ui", "reduce_motion", false))
	camera_bob = bool(c.get_value("ui", "camera_bob", true))
	fov = clampf(float(c.get_value("ui", "fov", 75.0)), 60.0, 110.0)
	map_on = bool(c.get_value("ui", "map_on", true))


# ---------- commandes ----------

func apply_bindings() -> void:
	for a in ACTIONS:
		var id: String = a["id"]
		if not InputMap.has_action(id):
			InputMap.add_action(id)
		InputMap.action_erase_events(id)
		var ev := InputEventKey.new()
		ev.keycode = bindings[id]
		InputMap.action_add_event(id, ev)
	bindings_changed.emit()


func keycode_text(code: int) -> String:
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	return OS.get_keycode_string(code)


func key_text(action: String) -> String:
	# à la manette : le bouton de la manette (glyphe du type réellement branché) ; sinon la touche
	if Pad.pad_active():
		var g: String = Pad.glyph(action)
		if g != "":
			return g
	return keycode_text(int(bindings.get(action, 0)))


func action_label(action: String) -> String:
	for a in ACTIONS:
		if a["id"] == action:
			return a["label"]
	return action


func action_using(code: int, except := "") -> String:
	for a in ACTIONS:
		if a["id"] != except and int(bindings[a["id"]]) == code:
			return a["id"]
	return ""


func set_binding(action: String, code: int) -> void:
	bindings[action] = code
	apply_bindings()
	save_soon()


func swap_bindings(action: String, other: String) -> void:
	var tmp: int = bindings[action]
	bindings[action] = bindings[other]
	bindings[other] = tmp
	apply_bindings()
	save_soon()


func reset_controls() -> void:
	_defaults_controls()
	apply_bindings()
	save_soon()


# ---------- vidéo ----------

func quality_params() -> Dictionary:
	return QUALITY[quality]


func quality_description(i: int) -> String:
	var q: Dictionary = QUALITY[i]
	var parts := []
	if q["msaa"] == Viewport.MSAA_DISABLED:
		parts.append("sans anticrénelage")
	elif q["msaa"] == Viewport.MSAA_2X:
		parts.append("anticrénelage MSAA ×2")
	else:
		parts.append("anticrénelage MSAA ×4")
	parts.append("ombres du soleil" if q["dir_shadows"] else "sans ombres")
	if q["omni_shadows"]:
		parts.append("ombres des lampadaires")
	parts.append("ombres %d px" % q["shadow_size"])
	parts.append("brume" if q["fog"] else "sans brume")
	parts.append("lueur" if q["glow"] else "sans lueur")
	parts.append("pluie" if q["rain"] > 0 else "sans pluie")
	return " · ".join(parts)


func available_resolutions() -> Array:
	var out := []
	var screen := Vector2i(0, 0)
	if DisplayServer.get_name() != "headless":
		screen = DisplayServer.screen_get_size()
	for r in RESOLUTIONS:
		if screen.x <= 0 or (r.x <= screen.x and r.y <= screen.y):
			out.append(r)
	if screen.x > 0 and not out.has(screen):
		out.append(screen)          # résolution native de l'écran
	if not out.has(resolution):
		out.append(resolution)
	return out


func apply_video() -> void:
	if DisplayServer.get_name() != "headless":
		var w := get_window()
		var scale3d := 1.0
		if display_mode == 1:
			w.mode = Window.MODE_FULLSCREEN
			# plein écran : la résolution choisie est la résolution de rendu 3D (étirée à l'écran)
			var screen := DisplayServer.screen_get_size()
			if screen.y > 0:
				scale3d = clampf(float(resolution.y) / float(screen.y), 0.25, 1.0)
		else:
			w.mode = Window.MODE_WINDOWED
			# Une fenêtre aussi grande que l'écran ressemble au plein écran (titre hors écran) : on la réduit pour qu'elle tienne.
			var sz := resolution
			var usable := DisplayServer.screen_get_usable_rect().size
			if usable.x > 0 and (sz.x > usable.x - 60 or sz.y > usable.y - 110):
				var k := minf(float(usable.x - 60) / float(sz.x), float(usable.y - 110) / float(sz.y))
				sz = Vector2i(int(sz.x * k) / 2 * 2, int(sz.y * k) / 2 * 2)
			w.size = sz
			w.move_to_center()
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		get_viewport().scaling_3d_scale = scale3d
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = fps_limit
	apply_quality()


func apply_quality() -> void:
	var q: Dictionary = QUALITY[quality]
	var vp := get_viewport()
	vp.msaa_3d = q["msaa"]
	vp.positional_shadow_atlas_size = q["shadow_size"]
	RenderingServer.directional_shadow_atlas_set_size(q["shadow_size"], true)
	video_changed.emit()


func video_snapshot() -> Dictionary:
	return {"mode": display_mode, "res": resolution}


func restore_video(s: Dictionary) -> void:
	display_mode = s["mode"]
	resolution = s["res"]
	apply_video()
	save_soon()


func set_display_mode(m: int) -> void:
	display_mode = clampi(m, 0, 1)
	apply_video()
	save_soon()


func set_resolution(r: Vector2i) -> void:
	resolution = r
	apply_video()
	save_soon()


func _apply_vsync() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func set_vsync(v: bool) -> void:
	vsync = v
	_apply_vsync()          # ne touche pas à la taille ni à la position de la fenêtre
	save_soon()


func set_fps_limit(v: int) -> void:
	fps_limit = v
	Engine.max_fps = v
	save_soon()


func set_quality(i: int) -> void:
	quality = clampi(i, 0, QUALITY.size() - 1)
	apply_quality()
	save_soon()


func reset_video() -> void:
	display_mode = 0
	resolution = Vector2i(1280, 720)
	vsync = true
	fps_limit = 60
	quality = 1
	apply_video()
	save_soon()


# ---------- audio ----------

func _setup_buses() -> void:
	for n in ["Musique", "Effets"]:
		if AudioServer.get_bus_index(n) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")


func _set_bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(v) if v > 0.001 else -80.0)


func apply_audio() -> void:
	_set_bus("Master", vol_master)
	_set_bus("Musique", vol_music)
	_set_bus("Effets", vol_sfx)


func set_volume(which: String, v: float, test := true) -> void:
	v = clampf(v, 0.0, 1.0)
	match which:
		"master": vol_master = v
		"music": vol_music = v
		"sfx": vol_sfx = v
	apply_audio()
	save_soon()
	var now := Time.get_ticks_msec() / 1000.0
	if test and which != "music" and now - _last_test > 0.12:
		_last_test = now
		play_sfx("click")


func reset_audio() -> void:
	vol_master = 0.8
	vol_music = 0.6
	vol_sfx = 0.8
	apply_audio()
	save_soon()


func _setup_sounds() -> void:
	sfx = {
		"click": AudioGen.click(),
		"phone": AudioGen.phone(),
		"message": AudioGen.message(),
		"sale": AudioGen.sale(),
		"nope": AudioGen.nope(),
		"hit": AudioGen.hit(),
		"hurt": AudioGen.hurt(),
		"gull": AudioGen.gull(),
		"siren": AudioGen.siren(),
		"shot": AudioGen.shot(),
		"glass": AudioGen.glass(),
		"reload": AudioGen.reload_sound(),          # pas « reload() » : nom déjà pris par Script.reload(), qui renvoyait un code d'erreur au lieu du son
		"vent": AudioGen.wind(),
		"carnet": AudioGen.notebook(),
		"papier": AudioGen.paper(),
		"chaise": load("res://assets/audio/chaise.wav") if ResourceLoader.exists("res://assets/audio/chaise.wav") else AudioGen.chair(),     # enregistrement CC0 (docs/CREDITS_ASSETS.md), sinon synthèse
	}
	for i in range(4):
		var p := AudioStreamPlayer.new()
		p.bus = "Effets"
		add_child(p)
		sfx_players.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Musique"
	music_player.stream = AudioGen.pad()
	add_child(music_player)
	music_player.play()


func set_chase_music(on: bool) -> void:
	if music_player == null:
		return
	if on:
		if _pad_stream == null:
			_pad_stream = music_player.stream
		music_player.stream = AudioGen.chase()
	elif _pad_stream != null:
		music_player.stream = _pad_stream
	music_player.play()


func play_sfx(sound: String) -> void:
	if not sfx.has(sound):
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = sfx[sound]
			p.play()
			return


# ---------- interface et souris ----------

func set_mouse_sens(v: float) -> void:
	mouse_sens = clampf(v, 0.2, 3.0)
	save_soon()


func set_invert_y(v: bool) -> void:
	invert_y = v
	save_soon()


func set_hud_scale(v: float) -> void:
	hud_scale = clampf(v, 0.8, 1.5)
	ui_changed.emit()
	save_soon()


func set_crosshair(v: bool) -> void:
	crosshair = v
	ui_changed.emit()
	save_soon()


func set_fov(v: float) -> void:
	fov = clampf(v, 60.0, 110.0)
	fov_changed.emit()
	save_soon()


func motion_ok() -> bool:
	return not reduce_motion


func set_reduce_motion(v: bool) -> void:
	reduce_motion = v
	save_soon()


func set_camera_bob(v: bool) -> void:
	camera_bob = v
	save_soon()


func set_show_fps(v: bool) -> void:
	show_fps = v
	ui_changed.emit()
	save_soon()


func reset_ui() -> void:
	reduce_motion = false
	camera_bob = true
	show_fps = false
	fov = 75.0
	fov_changed.emit()
	mouse_sens = 1.0
	invert_y = false
	hud_scale = 1.0
	crosshair = true
	ui_changed.emit()
	save_soon()
