extends CanvasLayer
# Menu pause : Reprendre, Sauvegarder, Paramètres, Sauvegarder et revenir au menu principal.

const Style := preload("res://scripts/style.gd")
const SettingsPanel := preload("res://scripts/settings_panel.gd")

var game: Node
var is_open := false
var open_frame := -1
var page := "menu"

var root: Control
var menu_page: VBoxContainer
var settings_panel: VBoxContainer
var name_label: Label
var error_box: PanelContainer
var error_label: Label
var saved_toast: PanelContainer
var saved_time := 0.0
var btn_resume: Button


func setup(g: Node) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	root = Control.new()
	root.theme = Style.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false

	var dim := ColorRect.new()
	dim.color = Color(Style.BG_SOLID, 0.9)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	menu_page = VBoxContainer.new()
	menu_page.add_theme_constant_override("separation", Style.SP_8)
	menu_page.custom_minimum_size = Vector2(520, 0)
	center.add_child(menu_page)
	menu_page.add_child(Style.title("Pause", 88))
	name_label = Style.mono("", Style.FS_SMALL, Style.TEXT_2)
	menu_page.add_child(name_label)
	menu_page.add_child(Control.new())
	btn_resume = _button("Reprendre", func(): game.close_pause())
	_button("Sauvegarder", do_save)
	_button("Paramètres", func(): show_page("settings"))
	_button("Sauvegarder et revenir au menu principal", do_save_and_quit)
	error_box = Style.panel(Style.BG_RAISED, Style.ALERT, Style.R_MD, Vector2(Style.SP_12, Style.SP_12))
	error_label = Style.wrap_label("", Style.FS_SMALL, Style.TEXT, 490)
	error_box.add_child(error_label)
	error_box.visible = false
	menu_page.add_child(error_box)

	settings_panel = SettingsPanel.new()
	settings_panel.back_requested.connect(func(): show_page("menu"))
	var sp := Style.panel(Style.BG_SOLID, Style.BORDER, Style.R_MD, Vector2(Style.SP_32, Style.SP_24))
	sp.add_child(settings_panel)
	sp.visible = false
	center.add_child(sp)
	settings_panel.set_meta("holder", sp)

	saved_toast = Style.panel(Style.BG_PANEL, Style.BORDER, Style.R_MD, Vector2(Style.SP_16, Style.SP_8))
	saved_toast.add_child(Style.label("Partie sauvegardée", Style.FS_SMALL, Style.TEXT))
	saved_toast.visible = false
	root.add_child(saved_toast)
	saved_toast.anchor_left = 1
	saved_toast.anchor_right = 1
	saved_toast.anchor_top = 1
	saved_toast.anchor_bottom = 1
	saved_toast.offset_left = -24
	saved_toast.offset_right = -24
	saved_toast.offset_top = -24
	saved_toast.offset_bottom = -24
	saved_toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	saved_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _button(text: String, cb: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 52)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.theme_type_variation = "AccentButton" if accent else "MenuRow"
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())   # un seul indicateur de sélection
	b.pressed.connect(cb)
	menu_page.add_child(b)
	return b


func open() -> void:
	is_open = true
	open_frame = Engine.get_process_frames()
	root.visible = true
	error_box.visible = false
	name_label.text = "Partie : %s" % str(SaveManager.current_data.get("name", "sans emplacement"))
	show_page("menu")


func close() -> void:
	is_open = false
	root.visible = false


func show_page(p: String) -> void:
	page = p
	menu_page.visible = (p == "menu")
	(settings_panel.get_meta("holder") as Control).visible = (p == "settings")
	if p == "menu":
		btn_resume.grab_focus()
	else:
		settings_panel.focus_first()


func _input(event: InputEvent) -> void:
	if not is_open or not (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")) or event.is_echo():
		return
	if open_frame == Engine.get_process_frames():
		return
	get_viewport().set_input_as_handled()
	if page == "settings":
		if not settings_panel.consume_escape():
			show_page("menu")
	else:
		game.close_pause()


func _process(delta: float) -> void:
	if saved_time > 0.0:
		saved_time -= delta
		if saved_time <= 0.0:
			saved_toast.visible = false


func do_save() -> bool:
	var err: String = game.save_game()
	if err == "":
		error_box.visible = false
		saved_toast.visible = true
		saved_time = 2.5
		GameSettings.play_sfx("click")
		return true
	show_error(err)
	return false


func show_error(err: String) -> void:
	saved_toast.visible = false
	error_label.text = "La sauvegarde a échoué : %s\nLa partie reste ouverte, tu peux réessayer." % err
	error_box.visible = true
	GameSettings.play_sfx("nope")


func do_save_and_quit() -> void:
	if do_save():
		game.go_to_menu()
