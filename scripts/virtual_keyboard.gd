extends ColorRect
# Clavier virtuel pour saisir un nom (nom de sauvegarde) à la manette. Navigation : croix directionnelle ou stick,
# A = touche, B = annuler, Y = effacer, X = espace, Menu = valider.

const Style := preload("res://scripts/style.gd")

signal submitted(text: String)
signal cancelled

const ROWS := [
	["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
	["a", "z", "e", "r", "t", "y", "u", "i", "o", "p"],
	["q", "s", "d", "f", "g", "h", "j", "k", "l", "m"],
	["w", "x", "c", "v", "b", "n", "-", "'", ".", "_"],
	["é", "è", "ê", "à", "â", "ç", "ù", "î", "ô", "ï"],
]

var text := ""
var max_length := 24
var upper := true
var keys: Array = []                  # boutons-lettres (pour la bascule majuscules)
var shown: Label
var first_key: Button
var is_open := false
var help: Label
var title_label: Label
var auto_caps := false                # prénom : majuscule automatique après un tiret ou une espace


func _ready() -> void:
	theme = Style.theme()
	color = Color(Style.BG_SOLID, 0.88)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Style.panel(Style.BG_RAISED, Style.BORDER_STRONG, Style.R_MD, Vector2(Style.SP_24, Style.SP_16))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	title_label = Style.title("Nom de la partie", Style.FS_TITLE, Style.TEXT)
	v.add_child(title_label)
	shown = Style.mono("", Style.FS_LEAD, Style.ACCENT)
	shown.custom_minimum_size = Vector2(0, 40)
	v.add_child(shown)
	for row in ROWS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		for k in row:
			var b := _key(str(k), func(): _type(str(k)))
			b.set_meta("base", str(k))
			keys.append(b)
			h.add_child(b)
			if first_key == null:
				first_key = b
		v.add_child(h)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	var shift := _key("Maj", func(): _toggle_case(), 96)
	bottom.add_child(shift)
	bottom.add_child(_key("Espace", func(): _type(" "), 200))
	bottom.add_child(_key("Effacer", func(): _backspace(), 130))
	var ok := _key("Valider", func(): _submit(), 130)
	ok.theme_type_variation = "AccentButton"
	bottom.add_child(ok)
	bottom.add_child(_key("Annuler", func(): _cancel(), 130))
	v.add_child(bottom)
	help = Style.label("", Style.FS_CAPTION, Style.TEXT_3)
	v.add_child(help)
	_refresh()


func _key(label: String, cb: Callable, w := 56) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(w, 46)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	return b


func _refresh_help() -> void:
	help.text = "%s : touche · %s : effacer · %s : espace · %s : valider · %s : annuler" % [Pad.joy_name(JOY_BUTTON_A), Pad.joy_name(JOY_BUTTON_Y),
		Pad.joy_name(JOY_BUTTON_X), Pad.joy_name(JOY_BUTTON_START), Pad.joy_name(JOY_BUTTON_B)]


func open(current: String, max_len := 24, title := "Nom de la partie", caps_after_dash := false) -> void:
	if title_label != null:
		title_label.text = title
	auto_caps = caps_after_dash
	_refresh_help()
	text = current
	max_length = max_len
	upper = text == ""
	is_open = true
	visible = true
	_refresh()
	if first_key != null:
		first_key.grab_focus.call_deferred()


func close() -> void:
	is_open = false
	visible = false


func _refresh() -> void:
	if shown == null:
		return
	shown.text = text + "▏"
	for b in keys:
		var base: String = b.get_meta("base")
		b.text = base.to_upper() if upper else base


func _type(ch: String) -> void:
	if text.length() >= max_length:
		return
	text += ch.to_upper() if (upper and ch != " ") else ch
	if upper and text.length() == 1:
		upper = false                     # majuscule automatique en début de nom seulement
	elif upper and auto_caps and ch != "-" and ch != " ":
		upper = false
	if auto_caps and (ch == "-" or ch == " "):
		upper = true                      # « Jean-Pierre », « Marie Claire »
	_refresh()


func _backspace() -> void:
	if text.length() > 0:
		text = text.substr(0, text.length() - 1)
	if text == "":
		upper = true
	_refresh()


func _toggle_case() -> void:
	upper = not upper
	_refresh()


func _submit() -> void:
	close()
	submitted.emit(text)


func _cancel() -> void:
	close()
	cancelled.emit()


func _input(event: InputEvent) -> void:
	if not is_open or event.is_echo():
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_Y:
				_backspace()
			JOY_BUTTON_X:
				_type(" ")
			JOY_BUTTON_START:
				_submit()
			JOY_BUTTON_B:
				_cancel()
			_:
				return
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
