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
const BG := Color(0.02, 0.025, 0.045)
const SODIUM := Color(1.0, 0.66, 0.26)
const LINE_A := Color(0.86, 0.16, 0.2)
const STATIONS := ["Gares", "Charles-de-Gaulle", "République", "Sainte-Anne"]
const PHRASES := [
	"Il pleut sur Rennes. Comme d'habitude.",
	"Les lampadaires des quais s'allument un par un.",
	"Quelque part dans ta poche, le téléphone vibre.",
	"Cinq jours pour payer le loyer.",
	"Au bout de la ligne, il y a le Sud.",
	"Le dernier métro ne t'attendra pas.",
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
# Habillage : nuit, pluie, lampadaire au sodium, ligne a du métro comme barre de progression.

class Overlay extends CanvasLayer:
	var target := 0.0
	var shown := 0.0
	var status := ""
	var splash := false             # true : image fixe pour l'écran de démarrage (sans pluie ni texte)
	var root: Control
	var rain: Rain
	var line: MetroLine
	var status_label: Label
	var phrase_label: Label
	var halo: TextureRect
	var _t := 0.0
	var _phrase := -1

	func _ready() -> void:
		layer = 120
		process_mode = Node.PROCESS_MODE_ALWAYS
		root = Control.new()
		root.mouse_filter = Control.MOUSE_FILTER_STOP
		root.theme = Style.theme()
		add_child(root)
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var bg := ColorRect.new()
		bg.color = BG
		root.add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sky := TextureRect.new()
		sky.texture = _vertical(Color(0.06, 0.055, 0.075), BG, 0.0, 0.7)
		sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sky.stretch_mode = TextureRect.STRETCH_SCALE
		root.add_child(sky)
		sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# halo du lampadaire et flaque de lumière au sol
		halo = _radial(Color(SODIUM, 0.34))
		root.add_child(halo)
		_place(halo, Vector2(0.74, 0.0), Vector2(0.98, 0.52))
		var pool := _radial(Color(SODIUM, 0.16))
		root.add_child(pool)
		_place(pool, Vector2(0.66, 0.80), Vector2(1.06, 1.02))
		root.add_child(Skyline.new())
		root.get_child(-1).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(Lamp.new())
		root.get_child(-1).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rain = Rain.new()
		rain.visible = not splash
		root.add_child(rain)
		rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# titre
		var title := VBoxContainer.new()
		title.add_theme_constant_override("separation", 6)
		root.add_child(title)
		title.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		title.position = Vector2(64, 150)
		title.add_child(Style.label("PLEIN SUD", 88, Style.ACCENT))
		var rule := ColorRect.new()
		rule.color = Style.ACCENT
		rule.custom_minimum_size = Vector2(120, 4)
		rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		title.add_child(rule)
		title.add_child(Style.label("Rennes, la nuit", 22, Style.DIM))
		# ligne de métro = barre de progression
		line = MetroLine.new()
		root.add_child(line)
		line.anchor_left = 0.0
		line.anchor_right = 1.0
		line.anchor_top = 1.0
		line.anchor_bottom = 1.0
		line.offset_left = 64
		line.offset_right = -64
		line.offset_top = -170
		line.offset_bottom = -90
		status_label = Style.label("", 17, Style.DIM)
		root.add_child(status_label)
		status_label.anchor_top = 1.0
		status_label.anchor_bottom = 1.0
		status_label.offset_left = 64
		status_label.offset_top = -214
		status_label.offset_bottom = -190
		phrase_label = Style.label("", 18, Style.FAINT)
		root.add_child(phrase_label)
		phrase_label.anchor_top = 1.0
		phrase_label.anchor_bottom = 1.0
		phrase_label.anchor_right = 1.0
		phrase_label.offset_left = 64
		phrase_label.offset_right = -64
		phrase_label.offset_top = -66
		phrase_label.offset_bottom = -40
		phrase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		phrase_label.modulate.a = 0.0
		if not splash:
			_next_phrase()

	func _process(delta: float) -> void:
		_t += delta
		shown = move_toward(shown, target, delta * 1.6)
		line.value = shown
		line.queue_redraw()
		halo.modulate.a = 0.93 + 0.07 * sin(_t * 2.3) * sin(_t * 0.7)
		if splash:
			return
		status_label.text = "%s… %d %%" % [status, int(round(shown * 100.0))] if status != "" else ""
		var pt := fmod(_t, 4.5)
		phrase_label.modulate.a = clampf(minf(pt / 0.6, (4.5 - pt) / 0.6), 0.0, 1.0)
		if pt < delta:
			_next_phrase()

	func _next_phrase() -> void:
		var i := randi() % PHRASES.size()
		if i == _phrase:
			i = (i + 1) % PHRASES.size()
		_phrase = i
		phrase_label.text = PHRASES[i]

	func reach_end() -> void:
		# laisse la barre affichée rattraper la vraie progression (au plus 0,6 s)
		var t0 := Time.get_ticks_msec()
		while shown < 0.999 and Time.get_ticks_msec() - t0 < 600:
			await get_tree().process_frame
		shown = 1.0

	func leave() -> void:
		# quelques images de la scène suivante rendues derrière l'écran, puis fondu
		for i in 4:
			await get_tree().process_frame
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween()
		tw.tween_property(root, "modulate:a", 0.0, 0.45)
		tw.tween_callback(queue_free)

	static func _place(c: Control, a: Vector2, b: Vector2) -> void:
		c.anchor_left = a.x
		c.anchor_top = a.y
		c.anchor_right = b.x
		c.anchor_bottom = b.y
		c.offset_left = 0
		c.offset_top = 0
		c.offset_right = 0
		c.offset_bottom = 0

	static func _radial(col: Color) -> TextureRect:
		var g := Gradient.new()
		g.colors = PackedColorArray([col, Color(col, col.a * 0.35), Color(col, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		var r := TextureRect.new()
		r.texture = t
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return r

	static func _vertical(top: Color, bottom: Color, a: float, b: float) -> GradientTexture2D:
		var g := Gradient.new()
		g.colors = PackedColorArray([top, bottom])
		g.offsets = PackedFloat32Array([a, b])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		t.width = 8
		t.height = 128
		return t


class Rain extends Control:
	var drops: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 170:
			drops.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(14.0, 34.0), rng.randf_range(0.9, 1.5)))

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
			var a := 0.10 + 0.14 * (d.w - 0.9) / 0.6
			draw_line(p, p + Vector2(-d.z * 0.18, d.z), Color(0.72, 0.76, 0.86, a), 1.2)


class Skyline extends Control:
	# toits de la rue en silhouette, quelques fenêtres encore allumées
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var s := size
		var rng := RandomNumberGenerator.new()
		rng.seed = 35
		var x := 0.0
		var base := s.y * 0.80
		while x < s.x:
			var w := rng.randf_range(90.0, 190.0)
			var h := rng.randf_range(s.y * 0.16, s.y * 0.34)
			draw_rect(Rect2(x, base - h, w + 1.0, h), Color(0.062, 0.066, 0.092))
			if rng.randf() < 0.5:
				draw_rect(Rect2(x + w * 0.3, base - h - 14.0, 8.0, 14.0), Color(0.062, 0.066, 0.092))
			var cols := int(w / 34.0)
			var rows := int(h / 46.0)
			for r in rows:
				for c in cols:
					if rng.randf() < 0.14:
						var warm := Color(1.0, 0.74, 0.38, rng.randf_range(0.22, 0.45))
						draw_rect(Rect2(x + 12.0 + c * 34.0, base - h + 16.0 + r * 46.0, 12.0, 18.0), warm)
			x += w
		draw_rect(Rect2(0, base, s.x, s.y - base), Color(0.045, 0.047, 0.065))
		# reflets mouillés sous les fenêtres et le lampadaire
		for i in 26:
			var rx := rng.randf() * s.x
			draw_rect(Rect2(rx, base + 6.0 + rng.randf() * 40.0, rng.randf_range(10.0, 40.0), 2.0), Color(1.0, 0.72, 0.35, 0.06))


class Lamp extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var s := size
		var head := Vector2(s.x * 0.86, s.y * 0.26)
		var foot := s.y * 0.84
		var pole := Color(0.05, 0.055, 0.07)
		draw_rect(Rect2(head.x + 34.0, head.y - 6.0, 7.0, foot - head.y + 6.0), pole)
		draw_rect(Rect2(head.x - 6.0, head.y - 8.0, 47.0, 6.0), pole)
		draw_rect(Rect2(head.x - 18.0, head.y - 4.0, 36.0, 8.0), pole)
		draw_rect(Rect2(head.x - 14.0, head.y + 4.0, 28.0, 3.0), Color(1.0, 0.8, 0.45))


class MetroLine extends Control:
	var value := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font := get_theme_default_font()
		var y := 26.0
		var x0 := 46.0
		var x1 := size.x - 10.0
		var last := x0 + (x1 - x0) * 0.8       # Sainte-Anne ; au-delà, le train vers le Sud
		var head := x0 + (x1 - x0) * value
		# pastille de ligne
		draw_circle(Vector2(12.0, y), 12.0, LINE_A)
		draw_string(font, Vector2(6.5, y + 6.0), "a", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
		# tracé : métro jusqu'à Sainte-Anne, puis pointillés jusqu'au Sud
		draw_line(Vector2(x0, y), Vector2(last, y), Style.BORDER, 6.0)
		draw_dashed_line(Vector2(last, y), Vector2(x1, y), Style.BORDER, 3.0, 10.0)
		if head > x0:
			draw_line(Vector2(x0, y), Vector2(minf(head, last), y), Style.ACCENT, 6.0)
			if head > last:
				draw_dashed_line(Vector2(last, y), Vector2(head, y), Style.ACCENT, 3.0, 10.0)
		for i in STATIONS.size():
			var sx := x0 + (last - x0) * float(i) / (STATIONS.size() - 1)
			var lit := head >= sx - 0.5
			draw_circle(Vector2(sx, y), 10.0, Style.ACCENT if lit else Style.BG_SOLID)
			draw_arc(Vector2(sx, y), 10.0, 0.0, TAU, 24, Style.ACCENT if lit else Style.FAINT, 2.5)
			var nm: String = STATIONS[i]
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var tx := clampf(sx - tw * 0.5, 0.0, size.x - tw)
			draw_string(font, Vector2(tx, y + 38.0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.TEXT if lit else Style.FAINT)
		var end_lit := value >= 0.999
		var sud := "Montpellier"
		var sw := font.get_string_size(sud, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_rect(Rect2(x1 - 7.0, y - 7.0, 14.0, 14.0), Style.ACCENT if end_lit else Style.BG_SOLID)
		draw_rect(Rect2(x1 - 7.0, y - 7.0, 14.0, 14.0), Style.ACCENT if end_lit else Style.FAINT, false, 2.0)
		draw_string(font, Vector2(x1 - sw, y + 38.0), sud, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.ACCENT if end_lit else Style.FAINT)
		# la rame : un point lumineux en tête
		if value > 0.0 and value < 0.999:
			draw_circle(Vector2(head, y), 9.0, Color(SODIUM, 0.25))
			draw_circle(Vector2(head, y), 5.0, Color(1.0, 0.93, 0.8))
