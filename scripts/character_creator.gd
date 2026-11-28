extends Control
# Création du personnage : apparence (Homme / Femme), prénom, aperçu 3D qu'on fait tourner, confirmation.
# Clavier, souris et manette (clavier virtuel pour le prénom). Utilisé par le menu (nouvelle partie) et par le jeu
# (ancienne sauvegarde sans personnage, proposé une seule fois).

const Style := preload("res://scripts/style.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const VirtualKeyboard := preload("res://scripts/virtual_keyboard.gd")

const NAME_MAX := 20

signal confirmed(kind: String, first_name: String)
signal cancelled

var kind := "h"
var hero: Node3D
var turntable: Node3D
var viewport: SubViewport
var view_box: SubViewportContainer
var name_edit: LineEdit
var error_label: Label
var btn_h: Button
var btn_f: Button
var btn_ok: Button
var btn_back: Button
var confirm_box: Control
var confirm_label: Label
var btn_start: Button
var btn_edit: Button
var keyboard: Control
var allow_back := true
var _drag := false
var _spin := 0.0


static func clean_name(raw: String) -> String:
	# Prénom accepté : lettres (accents compris), espaces, tirets, apostrophes ; 1 à 20 caractères ; « Jean-Pierre », « N'Golo ».
	var t := raw.replace("’", "'").strip_edges()
	while "  " in t:
		t = t.replace("  ", " ")
	if t == "" or t.length() > NAME_MAX:
		return ""
	var re := RegEx.new()
	re.compile("^[\\p{L}](?:[\\p{L}]|[ '\\-](?=[\\p{L}]))*$")
	return t if re.search(t) != null else ""


func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Style.BG_SOLID
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mc := MarginContainer.new()
	add_child(mc)
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, 32)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	mc.add_child(row)
	# aperçu 3D
	view_box = SubViewportContainer.new()
	view_box.stretch = true
	view_box.custom_minimum_size = Vector2(520, 600)
	view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view_box.mouse_filter = Control.MOUSE_FILTER_STOP
	view_box.gui_input.connect(_on_view_input)
	row.add_child(view_box)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	view_box.add_child(viewport)
	_build_stage()
	# formulaire
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(440, 0)
	side.add_theme_constant_override("separation", 14)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	side.add_child(Style.caption("Nouvelle partie"))
	side.add_child(Style.title("Ton personnage", Style.FS_TITLE, Style.TEXT))
	side.add_child(Style.wrap_label("Choisis ton apparence et ton prénom. Tu pourras changer de tenue plus tard chez Fil & Aiguille.", Style.FS_SMALL, Style.TEXT_2, 440))
	side.add_child(Style.bold("Apparence", Style.FS_BODY, Style.TEXT))
	var ap := HBoxContainer.new()
	ap.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	btn_h = _choice("Homme", group, func(): set_kind("h"))
	btn_f = _choice("Femme", group, func(): set_kind("f"))
	ap.add_child(btn_h)
	ap.add_child(btn_f)
	side.add_child(ap)
	side.add_child(Style.bold("Prénom", Style.FS_BODY, Style.TEXT))
	name_edit = LineEdit.new()
	name_edit.max_length = NAME_MAX
	name_edit.placeholder_text = "Ton prénom"
	name_edit.custom_minimum_size = Vector2(440, 48)
	name_edit.text_changed.connect(func(_t): _validate())
	name_edit.text_submitted.connect(func(_t):
		if Pad.pad_active():
			open_keyboard()
		else:
			request_confirm())
	name_edit.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_A:
			name_edit.accept_event()
			open_keyboard())
	side.add_child(name_edit)
	error_label = Style.wrap_label("Lettres (accents compris), tiret et apostrophe : « Élodie », « Jean-Pierre », « N'Golo ».", Style.FS_CAPTION, Style.TEXT_3, 440)
	side.add_child(error_label)
	side.add_child(Style.wrap_label("Faire tourner : glisser à la souris, Q / D ou flèches, stick droit ou LB / RB.", Style.FS_CAPTION, Style.TEXT_3, 440))
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 10)
	btn_back = Button.new()
	btn_back.text = "Retour"
	btn_back.custom_minimum_size = Vector2(150, 48)
	btn_back.pressed.connect(func(): cancel())
	acts.add_child(btn_back)
	btn_ok = Button.new()
	btn_ok.text = "Confirmer"
	btn_ok.theme_type_variation = "AccentButton"
	btn_ok.custom_minimum_size = Vector2(240, 48)
	btn_ok.pressed.connect(func(): request_confirm())
	acts.add_child(btn_ok)
	side.add_child(acts)
	_build_confirm()
	set_kind("h")
	_validate()


func _choice(text: String, group: ButtonGroup, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = Vector2(200, 52)
	b.pressed.connect(cb)
	return b


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.19)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.82, 0.84)
	e.ambient_light_energy = 0.22
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.95
	env.environment = e
	viewport.add_child(env)
	# éclairage neutre : principale (blanc), contre-jour léger, débouchage
	var key := DirectionalLight3D.new()
	key.light_color = Color(1, 1, 1)
	key.light_energy = 0.5
	key.rotation_degrees = Vector3(-28, 28, 0)
	key.shadow_enabled = true
	viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_energy = 0.18
	rim.rotation_degrees = Vector3(-15, 200, 0)
	viewport.add_child(rim)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.12
	fill.rotation_degrees = Vector3(-10, -60, 0)
	viewport.add_child(fill)
	var floor_mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.75
	disc.bottom_radius = 0.75
	disc.height = 0.02
	floor_mi.mesh = disc
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.26, 0.27, 0.3)
	floor_mi.material_override = fm
	floor_mi.position.y = -0.01
	viewport.add_child(floor_mi)
	turntable = Node3D.new()
	turntable.rotation.y = PI            # le modèle regarde -Z : on le présente de face
	viewport.add_child(turntable)
	hero = HeroModel.new()
	turntable.add_child(hero)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.05, 3.9)
	viewport.add_child(cam)
	cam.look_at(Vector3(0, 0.92, 0), Vector3.UP)
	cam.current = true


func _build_confirm() -> void:
	confirm_box = ColorRect.new()
	(confirm_box as ColorRect).color = Color(0, 0, 0, 0.6)
	add_child(confirm_box)
	confirm_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_box.visible = false
	var center := CenterContainer.new()
	confirm_box.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Style.panel(Style.BG_RAISED, Style.BORDER_STRONG, Style.R_MD, Vector2(Style.SP_24, Style.SP_16))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	v.add_child(Style.title("Confirmer", Style.FS_TITLE, Style.TEXT))
	confirm_label = Style.wrap_label("", Style.FS_BODY, Style.TEXT, 460)
	v.add_child(confirm_label)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	btn_edit = Button.new()
	btn_edit.text = "Modifier"
	btn_edit.custom_minimum_size = Vector2(160, 48)
	btn_edit.pressed.connect(func(): close_confirm())
	h.add_child(btn_edit)
	btn_start = Button.new()
	btn_start.text = "Commencer"
	btn_start.theme_type_variation = "AccentButton"
	btn_start.custom_minimum_size = Vector2(220, 48)
	btn_start.pressed.connect(func(): accept())
	h.add_child(btn_start)
	v.add_child(h)


func open(p_kind := "h", p_name := "", p_allow_back := true) -> void:
	allow_back = p_allow_back
	btn_back.visible = allow_back
	name_edit.text = p_name
	set_kind(p_kind)
	_validate()
	confirm_box.visible = false
	visible = true
	_focus.call_deferred()


func _focus() -> void:
	if Pad.pad_active():
		(btn_f if kind == "f" else btn_h).grab_focus()
	else:
		name_edit.grab_focus()


func set_kind(k: String) -> void:
	kind = k if HeroModel.KINDS.has(k) else "h"
	btn_h.button_pressed = kind == "h"
	btn_f.button_pressed = kind == "f"
	if hero != null:
		hero.setup(kind)


func _validate() -> bool:
	var ok := clean_name(name_edit.text) != ""
	btn_ok.disabled = not ok
	if name_edit.text.strip_edges() != "" and not ok:
		error_label.text = "Ce prénom n'est pas accepté : lettres, accents, tiret, apostrophe ou espace, 20 caractères au plus."
		error_label.add_theme_color_override("font_color", Style.ALERT)
	else:
		error_label.text = "Lettres (accents compris), tiret et apostrophe : « Élodie », « Jean-Pierre », « N'Golo »."
		error_label.add_theme_color_override("font_color", Style.TEXT_3)
	return ok


func request_confirm() -> void:
	if not _validate():
		return
	confirm_label.text = "Commencer l'histoire avec %s (%s) ?\n« Modifier » pour corriger ; la partie démarre dès que tu confirmes." % [clean_name(name_edit.text), HeroModel.KIND_NAMES[kind]]
	confirm_box.visible = true
	btn_start.grab_focus.call_deferred()


func close_confirm() -> void:
	confirm_box.visible = false
	btn_ok.grab_focus.call_deferred()


func accept() -> void:
	var n := clean_name(name_edit.text)
	if n == "":
		return
	confirm_box.visible = false
	visible = false
	confirmed.emit(kind, n)


func cancel() -> void:
	if not allow_back:
		return
	confirm_box.visible = false
	visible = false
	cancelled.emit()


func open_keyboard() -> void:
	if keyboard == null:
		keyboard = VirtualKeyboard.new()
		add_child(keyboard)
		keyboard.submitted.connect(func(t: String):
			name_edit.text = t.left(NAME_MAX)
			if _validate():
				btn_ok.grab_focus.call_deferred()
			else:
				name_edit.grab_focus.call_deferred())
		keyboard.cancelled.connect(func(): name_edit.grab_focus.call_deferred())
	keyboard.open(name_edit.text, NAME_MAX, "Prénom", true)


func keyboard_open() -> bool:
	return keyboard != null and keyboard.is_open


func rotate_by(rad: float) -> void:
	turntable.rotation.y = wrapf(turntable.rotation.y + rad, -PI, PI)


func _on_view_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_drag = ev.pressed
	elif ev is InputEventMouseMotion and _drag:
		rotate_by(ev.relative.x * 0.012)


func _process(delta: float) -> void:
	if not visible or confirm_box.visible or keyboard_open():
		return
	var d := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) if Input.get_connected_joypads().size() > 0 else 0.0
	if absf(d) > 0.2:
		rotate_by(d * 2.4 * delta)
	if not name_edit.has_focus():
		if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_LEFT):
			rotate_by(-2.0 * delta)
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			rotate_by(2.0 * delta)


func _input(event: InputEvent) -> void:
	if not visible or keyboard_open():
		return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			rotate_by(-0.5)
			get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			rotate_by(0.5)
			get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if confirm_box.visible:
			close_confirm()
		else:
			cancel()
