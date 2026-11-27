extends Node
# Écran de chargement : première scène du jeu, et passage obligé entre le menu et la partie.
# 1. charge les modèles, textures et la scène suivante en arrière-plan (fils de chargement) ;
# 2. construit le décor une étape par image (World.build_steps) pour que l'écran reste animé ;
# 3. au premier lancement, promène une caméra dans chaque quartier derrière l'écran pour compiler les shaders ;
# 4. confie le décor prêt à la scène suivante (take_world) et s'efface en fondu une fois qu'elle s'affiche.

signal progressed(value: float)
signal finished

const Style := preload("res://scripts/style.gd")
const Transit := preload("res://scripts/transit.gd")
const SELF_SCENE := "res://scenes/chargement.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
const GAME_SCENE := "res://scenes/main.tscn"
const WORLD_SCRIPT := "res://scripts/world.gd"
const PRELOAD_DIRS := ["res://assets", "res://shaders"]
const PRELOAD_EXT := ["glb", "gltf", "tscn", "scn", "tres", "res", "gdshader", "wav", "ogg"]   # images : lues par World.load_tex
const STATIONS := ["Gares", "Charles-de-Gaulle", "République", "Sainte-Anne"]
const TIPS := [
	["CONSEIL", "Ne garde jamais la weed en main devant une patrouille."],
	["CONSEIL", "Ferme les volets ou les rideaux du studio : depuis la rue, la police voit les plants par la fenêtre."],
	["CONSEIL", "Le sprint s'épuise en quatre secondes. À pied, on ne distance la police que de justesse."],
	["CONSEIL", "480 € avant la fin du cinquième jour, sinon le loyer passe en retard."],
	["RENNES", "Il pleut sur Rennes. Comme d'habitude."],
	["RENNES", "Au bout de la ligne, il y a le Sud."],
]
# part de la barre : modèles, construction du décor, préchauffage
const W_LOAD := 0.4
const W_BUILD := 0.4

static var next_scene := MENU_SCENE
static var _world: Node3D           # décor construit ici, repris par la scène suivante
static var _keep: Array = []        # ressources gardées en mémoire pour toute la partie
static var _warmed := false         # shaders déjà préchauffés pendant cette session
static var _test_started := false

var overlay: Overlay
var progress := 0.0
var step_times: Array = []          # durée (ms) de chaque étape exécutée sur le fil principal
var world: Node3D
var _scene: PackedScene


static func go(tree: SceneTree, scene: String) -> void:
	# Passe par l'écran de chargement pour ouvrir le menu ou la partie.
	next_scene = scene
	tree.change_scene_to_file(SELF_SCENE)


static func take_world() -> Node3D:
	# Le décor préparé par l'écran de chargement (null si la scène a été lancée directement, comme dans les tests).
	var w := _world
	_world = null
	return w


func _ready() -> void:
	overlay = Overlay.new()
	add_child(overlay)
	if OS.get_cmdline_user_args().has("--test-chargement") and not _test_started:
		_test_started = true
		var at: Node = load("res://scripts/autotest.gd").new()
		get_tree().root.add_child.call_deferred(at)
		at.run_loading.call_deferred(self)
	_run.call_deferred()


func _set_progress(v: float, status: String) -> void:
	progress = clampf(v, progress, 1.0)
	overlay.target = progress
	overlay.status = status
	progressed.emit(progress)


func _run() -> void:
	await get_tree().process_frame
	await _load_resources()
	await _build_world()
	if not _warmed and next_scene == MENU_SCENE:
		await _warmup()
		_warmed = true
	_set_progress(1.0, "Direction le Sud")
	await overlay.reach_end()
	_hand_over()


# ---------- 1. ressources en arrière-plan ----------

func _load_resources() -> void:
	var paths: Array = [next_scene, WORLD_SCRIPT]
	if _keep.is_empty():
		for d in PRELOAD_DIRS:
			_collect(d, paths)
	var pending: Array = []
	for p in paths:
		if ResourceLoader.has_cached(p) and p != next_scene:
			continue
		if ResourceLoader.load_threaded_request(p) == OK:
			pending.append(p)
	var total := maxi(pending.size(), 1)
	var prog := []
	while true:
		var sum := 0.0
		var done := true
		for p in pending:
			var st := ResourceLoader.load_threaded_get_status(p, prog)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				done = false
				sum += float(prog[0]) if prog.size() > 0 else 0.0
			else:
				sum += 1.0
		_set_progress(W_LOAD * sum / total, "Les gens de Rennes se réveillent")
		if done:
			break
		await get_tree().process_frame
	for p in pending:
		var r: Resource = ResourceLoader.load_threaded_get(p)
		if r == null:
			continue
		if p == next_scene:
			_scene = r as PackedScene
		else:
			_keep.append(r)
	if _scene == null:
		_scene = load(next_scene) as PackedScene


func _collect(dir: String, out: Array) -> void:
	for f in ResourceLoader.list_directory(dir):
		var path := dir.path_join(f.trim_suffix("/"))
		if f.ends_with("/"):
			_collect(path, out)
		elif PRELOAD_EXT.has(f.get_extension().to_lower()) and ResourceLoader.exists(path):
			out.append(path)


# ---------- 2. décor, une étape par image ----------

func _build_world() -> void:
	var holder := Node3D.new()
	holder.name = "Decor"
	add_child(holder)
	world = (load(WORLD_SCRIPT) as GDScript).new()
	holder.add_child(world)
	var steps: Array = world.build_steps()
	for i in steps.size():
		var t0 := Time.get_ticks_usec()
		(steps[i] as Callable).call()
		step_times.append((Time.get_ticks_usec() - t0) / 1000.0)
		_set_progress(W_LOAD + W_BUILD * float(i + 1) / steps.size(), "Rennes se construit sous la pluie")
		await get_tree().process_frame


# ---------- 3. préchauffage des shaders ----------

func _warmup() -> void:
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.make_current()
	var prev_zone: String = world.zone
	var prev_rain: bool = world.rain.emitting
	var prev_rain_pos: Vector3 = world.rain.position
	var views := [
		[Vector3(0, 1.7, 12), Vector3(0, 1.4, -6)], [Vector3(0, 1.7, -12), Vector3(0, 1.4, 6)],
		[Vector3(-18, 2.0, 0), Vector3(0, 1.4, 0)], [Vector3(18, 2.0, 0), Vector3(0, 1.4, 0)],
		[Vector3(0, 26, 30), Vector3(0, 0, 0)],
	]
	var zones: Array = Transit.ZONES.keys()
	var n := zones.size() * views.size()
	var k := 0
	for z in zones:
		var o: Vector3 = Transit.ZONES[z]["origin"]
		world.set_zone(z)
		for v in views:
			cam.position = o + v[0]
			cam.look_at(o + v[1])
			world.follow(cam.position)
			for f in 2:
				await get_tree().process_frame
			k += 1
			_set_progress(W_LOAD + W_BUILD + (1.0 - W_LOAD - W_BUILD) * float(k) / n, "Les lampadaires s'allument")
	world.rennes.show_zone(prev_zone)
	world.zone = prev_zone
	world.rain.emitting = prev_rain
	world.rain.position = prev_rain_pos
	cam.queue_free()


# ---------- 4. passage de relais ----------

func _hand_over() -> void:
	var holder := world.get_parent()
	holder.remove_child(world)
	_world = world
	overlay.reparent(get_tree().root)
	finished.emit()
	get_tree().change_scene_to_packed(_scene)
	overlay.leave()


# =====================================================================
# Habillage (maquettes 4g et 4h) : fond plein, pluie, toits en silhouette, titre en signalétique,
# la ligne a comme barre de progression (une station s'allume à chaque palier), un conseil.

class Overlay extends CanvasLayer:
	var target := 0.0
	var shown := 0.0
	var status := ""
	var splash := false             # true : image fixe de démarrage (sans pluie, conseil ni pourcentage)
	var root: Control
	var rain: Rain
	var line: MetroLine
	var status_label: Label
	var pct_label: Label
	var tip_kind: Label
	var tip_label: Label
	var tip_box: VBoxContainer
	var _t := 0.0
	var _tip := -1

	func _ready() -> void:
		layer = 120
		process_mode = Node.PROCESS_MODE_ALWAYS
		root = Control.new()
		root.mouse_filter = Control.MOUSE_FILTER_STOP
		root.theme = Style.theme()
		add_child(root)
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var bg := ColorRect.new()
		bg.color = Style.BG_SOLID
		root.add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sky := Skyline.new()
		root.add_child(sky)
		sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rain = Rain.new()
		rain.visible = not splash
		root.add_child(rain)
		rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var m := Style.SP_64
		# titre : écran de démarrage en grand, chargement en petit au-dessus du conseil
		var title := Style.title("Plein Sud", 150 if splash else Style.FS_DISPLAY, Style.TEXT)
		root.add_child(title)
		title.position = Vector2(m, 120 if splash else m)
		# conseil (4g)
		tip_box = VBoxContainer.new()
		tip_box.add_theme_constant_override("separation", Style.SP_8)
		root.add_child(tip_box)
		tip_box.position = Vector2(m + 48, 210)
		tip_box.custom_minimum_size = Vector2(820, 0)
		tip_kind = Style.mono("", Style.FS_SMALL, Style.ACCENT)
		tip_box.add_child(tip_kind)
		tip_label = Style.wrap_label("", Style.FS_TITLE, Style.TEXT, 820)
		tip_box.add_child(tip_label)
		tip_box.visible = not splash
		# ligne a
		line = MetroLine.new()
		root.add_child(line)
		line.anchor_right = 1.0
		line.anchor_top = 1.0
		line.anchor_bottom = 1.0
		line.offset_left = m + 40
		line.offset_right = -m - 24
		line.offset_top = -330
		line.offset_bottom = -210
		# bas : état du chargement et pourcentage
		status_label = Style.mono("", Style.FS_BODY, Style.TEXT_2)
		root.add_child(status_label)
		status_label.anchor_top = 1.0
		status_label.anchor_bottom = 1.0
		status_label.offset_left = m + 48
		status_label.offset_top = -150
		status_label.offset_bottom = -120
		pct_label = Style.mono("", Style.FS_LEAD, Style.TEXT)
		root.add_child(pct_label)
		pct_label.anchor_left = 1.0
		pct_label.anchor_right = 1.0
		pct_label.anchor_top = 1.0
		pct_label.anchor_bottom = 1.0
		pct_label.offset_left = -m - 220
		pct_label.offset_right = -m - 24
		pct_label.offset_top = -152
		pct_label.offset_bottom = -120
		pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_label.visible = not splash
		pct_label.visible = not splash
		if not splash:
			_next_tip()

	func _process(delta: float) -> void:
		_t += delta
		shown = move_toward(shown, target, delta * 1.6)
		line.value = shown
		line.queue_redraw()
		if splash:
			return
		status_label.text = "Chargement · %s" % status if status != "" else "Chargement"
		pct_label.text = "%d %%" % int(round(shown * 100.0))
		# un conseil toutes les 6 s, fondu de 320 ms
		var pt := fmod(_t, 6.0)
		tip_box.modulate.a = clampf(minf(pt / Style.T_SLOW, (6.0 - pt) / Style.T_SLOW), 0.0, 1.0)
		if pt < delta:
			_next_tip()

	func _next_tip() -> void:
		var i := randi() % TIPS.size()
		if i == _tip:
			i = (i + 1) % TIPS.size()
		_tip = i
		tip_kind.text = str(TIPS[i][0])
		tip_label.text = str(TIPS[i][1])

	func reach_end() -> void:
		# laisse la barre affichée rattraper la vraie progression (au plus 0,6 s)
		var t0 := Time.get_ticks_msec()
		while shown < 0.999 and Time.get_ticks_msec() - t0 < 600:
			await get_tree().process_frame
		shown = 1.0

	func leave() -> void:
		# quelques images de la scène suivante rendues derrière l'écran, puis fondu (courbe cubique)
		for i in 4:
			await get_tree().process_frame
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "modulate:a", 0.0, Style.T_SLOW)
		tw.tween_callback(queue_free)


class Rain extends Control:
	var drops: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 150:
			drops.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(16.0, 40.0), rng.randf_range(0.9, 1.5)))

	func _process(delta: float) -> void:
		for i in drops.size():
			var d: Vector4 = drops[i]
			d.y += delta * d.w
			if d.y > 1.05:
				d.y -= 1.1
			drops[i] = d
		queue_redraw()

	func _draw() -> void:
		var s := size
		for d: Vector4 in drops:
			var p := Vector2(d.x * s.x, d.y * s.y)
			var a := 0.06 + 0.08 * (d.w - 0.9) / 0.6
			draw_line(p, p + Vector2(-d.z * 0.22, d.z), Color(Style.TEXT, a), 1.0)


class Skyline extends Control:
	# toits de la rue en silhouette, à plat, quelques fenêtres encore allumées
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var s := size
		var rng := RandomNumberGenerator.new()
		rng.seed = 35
		var x := 0.0
		var base := s.y
		var roof := Color(Style.BG_RAISED, 0.55)
		while x < s.x:
			var w := rng.randf_range(90.0, 190.0)
			var h := rng.randf_range(s.y * 0.22, s.y * 0.42)
			draw_rect(Rect2(x, base - h, w + 1.0, h), roof)
			var cols := int(w / 34.0)
			var rows := int(h / 46.0)
			for r in rows:
				for c in cols:
					if rng.randf() < 0.07:
						draw_rect(Rect2(x + 12.0 + c * 34.0, base - h + 16.0 + r * 46.0, 12.0, 18.0), Color(Style.ACCENT, rng.randf_range(0.10, 0.22)))
			x += w
		# voile pour garder le texte lisible au-dessus des toits
		draw_rect(Rect2(Vector2.ZERO, s), Color(Style.BG_SOLID, 0.35))


class MetroLine extends Control:
	# ligne a : stations en capitales au-dessus, cercles, pointillés vers Montpellier (terminus)
	var value := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var sign_font := Style.signage_font()
		var mono := Style.mono_font()
		var y := 64.0
		var x0 := 10.0
		var x1 := size.x - 16.0
		var last := x0 + (x1 - x0) * 0.62       # Sainte-Anne ; au-delà, sortie de Rennes vers le Sud
		var head := x0 + (x1 - x0) * value
		draw_line(Vector2(x0, y), Vector2(last, y), Style.BORDER, 6.0)
		draw_dashed_line(Vector2(last, y), Vector2(x1, y), Style.BORDER, 6.0, 14.0)
		if head > x0:
			draw_line(Vector2(x0, y), Vector2(minf(head, last), y), Style.ACCENT, 6.0)
			if head > last:
				draw_dashed_line(Vector2(last, y), Vector2(head, y), Style.ACCENT, 6.0, 14.0)
		for i in STATIONS.size():
			var sx := x0 + (last - x0) * float(i) / (STATIONS.size() - 1)
			var lit := head >= sx - 0.5
			_stop(Vector2(sx, y), lit)
			var nm: String = STATIONS[i].to_upper()
			draw_string(sign_font, Vector2(sx - 14.0, y - 26.0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.FS_LEAD, Style.TEXT if lit else Style.TEXT_2)
			if i == 0:
				draw_string(mono, Vector2(sx - 14.0, y + 44.0), "départ", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.FS_CAPTION, Style.TEXT_3)
			elif i == STATIONS.size() - 1:
				draw_string(mono, Vector2(sx - 14.0, y + 44.0), "sortie de Rennes", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.FS_CAPTION, Style.TEXT_3)
		var end_lit := value >= 0.999
		_stop(Vector2(x1, y), end_lit)
		var sud := "MONTPELLIER"
		var sw := sign_font.get_string_size(sud, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.FS_TITLE).x
		draw_string(sign_font, Vector2(x1 + 12.0 - sw, y - 26.0), sud, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.FS_TITLE, Style.TEXT if end_lit else Style.TEXT_2)
		var tw := mono.get_string_size("terminus", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.FS_CAPTION).x
		draw_string(mono, Vector2(x1 + 12.0 - tw, y + 44.0), "terminus", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.FS_CAPTION, Style.TEXT_3)
		# la rame : pastille sodium en tête de ligne
		if value > 0.0 and value < 0.999:
			draw_circle(Vector2(head, y), 15.0, Style.ACCENT)
			draw_rect(Rect2(head - 7.0, y - 5.0, 14.0, 8.0), Style.ON_ACCENT, false, 2.0)
			draw_line(Vector2(head - 7.0, y + 6.0), Vector2(head + 7.0, y + 6.0), Style.ON_ACCENT, 2.0)

	func _stop(c: Vector2, lit: bool) -> void:
		if lit:
			draw_circle(c, 11.0, Style.ACCENT)
		else:
			draw_circle(c, 11.0, Style.BG_SOLID)
			draw_arc(c, 10.0, 0.0, TAU, 32, Style.TEXT, 3.0, true)
