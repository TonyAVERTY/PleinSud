extends Control
# Menu principal : Charger, Nouvelle partie (3 emplacements), Paramètres, Quitter.

const Style := preload("res://scripts/style.gd")
const WorldScript := preload("res://scripts/world.gd")
const SettingsPanel := preload("res://scripts/settings_panel.gd")
const AutotestScript := preload("res://scripts/autotest.gd")
const Chargement := preload("res://scripts/chargement.gd")
const VirtualKeyboard := preload("res://scripts/virtual_keyboard.gd")
const CharacterCreator := preload("res://scripts/character_creator.gd")
var creator: Control
var _creating_slot := 0
var _creating_name := ""
const GAME_SCENE := "res://scenes/main.tscn"

var current := "main"
var pages := {}
var btn_load: Button
var btn_new: Button
var main_info: Label
var load_list: VBoxContainer
var new_list: VBoxContainer
var load_hint: Label
var new_error: Label
var settings_panel: VBoxContainer
var delete_overlay: ColorRect
var delete_label: Label
var delete_cancel_btn: Button
var pending_delete := 0
var name_edits := {}
var host: VBoxContainer
var title_block: VBoxContainer
var world: Node3D
var cam: Camera3D
var dim: ColorRect
var _t := 0.0


func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	SaveManager.active_slot = 0
	SaveManager.current_data = {}

	# fond : la vraie rue de Kerdalu, de nuit, avec une caméra qui dérive lentement
	world = Chargement.take_world()   # déjà construit par l'écran de chargement
	if world == null:
		world = WorldScript.new()
		add_child(world)
		world.build()
	else:
		add_child(world)
	cam = Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	cam.position = Vector3(-4.0, 1.8, 3.6)
	cam.make_current()
	cam.look_at(Vector3(11.0, 2.4, 8.0))

	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(Style.BG_SOLID, 0.94), Color(Style.BG_SOLID, 0.0)])
	grad.offsets = PackedFloat32Array([0.28, 0.82])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim = ColorRect.new()
	dim.color = Color(Style.BG_SOLID, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 64)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)
	title_block = VBoxContainer.new()
	title_block.add_theme_constant_override("separation", 6)
	title_block.add_child(Style.title("Plein Sud", 104, Style.TEXT))
	var route := HBoxContainer.new()
	route.add_theme_constant_override("separation", Style.SP_12)
	route.add_child(Style.line_badge("a", Style.LINE_A, 26))
	route.add_child(Style.mono("RENNES", Style.FS_LEAD, Style.TEXT_2))
	var rule := ColorRect.new()
	rule.color = Style.ACCENT
	rule.custom_minimum_size = Vector2(84, 3)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	route.add_child(rule)
	route.add_child(Style.mono("MONTPELLIER", Style.FS_LEAD, Style.TEXT_2))
	route.add_child(Style.line_badge("b", Style.LINE_B, 26))
	title_block.add_child(route)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 28)
	title_block.add_child(spacer)
	col.add_child(title_block)
	host = VBoxContainer.new()
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(host)
	hints_box = HBoxContainer.new()
	hints_box.add_theme_constant_override("separation", Style.SP_32)
	col.add_child(hints_box)
	_fill_hints()
	Pad.device_changed.connect(func(_k): _fill_hints())

	_build_main_page()
	_build_load_page()
	_build_new_page()
	_build_settings_page()
	_build_delete_overlay()
	refresh()
	show_page("main")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			var at := AutotestScript.new()
			add_child(at)
			at.run_menu(self, a.get_slice("=", 1))


var hints_box: HBoxContainer
var _return_focus: Control          # bouton du menu principal qui a ouvert le sous-menu : la sélection y revient
var _del_btns := {}
var _go_btns := {}
var _del_slot := 0
var keyboard: ColorRect


func _fill_hints() -> void:
	for c in hints_box.get_children():
		hints_box.remove_child(c)
		c.queue_free()
	var pad: bool = Pad.pad_active()
	hints_box.add_child(Style.hint("Croix directionnelle" if pad else "↑↓", "Naviguer"))
	hints_box.add_child(Style.hint(Pad.glyph("ui_accept") if pad else "Entrée", "Valider"))
	hints_box.add_child(Style.hint(Pad.glyph("ui_cancel") if pad else "Échap", "Retour"))


func _process(delta: float) -> void:
	_t += delta
	cam.position = Vector3(-4.0 + sin(_t * 0.15) * 5.0, 1.8 + sin(_t * 0.23) * 0.08, 3.6)
	cam.look_at(Vector3(11.0, 2.4 + sin(_t * 0.1) * 0.3, 8.0))


# ---------- construction ----------

func _page(id: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.visible = false
	host.add_child(v)
	pages[id] = v
	return v


func _btn(parent: Control, text: String, cb: Callable, accent := false, width := 420, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 56)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.theme_type_variation = "AccentButton" if accent else "MenuRow"
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())   # un seul indicateur de sélection
	var on_main: bool = pages.has("main") and parent == pages["main"]
	b.pressed.connect(func():
		if on_main:
			_return_focus = b
		cb.call())
	parent.add_child(b)
	if icon_name != "":
		Style.add_row_icon(b, icon_name)
	return b


func _build_main_page() -> void:
	var p := _page("main")
	btn_load = _btn(p, "Charger une partie", func(): show_page("load"), false, 420, "folder-open")
	btn_new = _btn(p, "Nouvelle partie", func(): show_page("new"), false, 420, "play")
	_btn(p, "Paramètres", func(): show_page("settings"), false, 420, "settings")
	_btn(p, "Quitter", _quit, false, 420, "door-exit")
	main_info = Style.wrap_label("", Style.FS_SMALL, Style.TEXT_3, 420)
	p.add_child(main_info)
	var rows: Array = []
	for c in p.get_children():
		if c is Button:
			rows.append(c)
	Style.wrap_focus(rows)


func _build_load_page() -> void:
	var p := _page("load")
	p.add_child(Style.banner("Charger une partie", "3 emplacements", 40))
	load_hint = Style.wrap_label("", Style.FS_SMALL, Style.TEXT_2, 760)
	p.add_child(load_hint)
	load_list = VBoxContainer.new()
	load_list.add_theme_constant_override("separation", 12)
	p.add_child(load_list)
	_btn(p, "Retour", func(): show_page("main"), false, 200)


func _build_new_page() -> void:
	var p := _page("new")
	p.add_child(Style.banner("Nouvelle partie", "3 emplacements", 40))
	p.add_child(Style.wrap_label("Choisis un emplacement libre et donne un nom à ta partie.", Style.FS_SMALL, Style.TEXT_2, 760))
	new_list = VBoxContainer.new()
	new_list.add_theme_constant_override("separation", 12)
	p.add_child(new_list)
	new_error = Style.wrap_label("", Style.FS_SMALL, Style.ALERT, 760)
	p.add_child(new_error)
	_btn(p, "Retour", func(): show_page("main"), false, 200)


func _build_settings_page() -> void:
	var p := _page("settings")
	settings_panel = SettingsPanel.new()
	settings_panel.back_requested.connect(func(): show_page("main"))
	p.add_child(settings_panel)


func _build_delete_overlay() -> void:
	delete_overlay = ColorRect.new()
	delete_overlay.color = Style.SCRIM
	delete_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	delete_overlay.visible = false
	add_child(delete_overlay)
	delete_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	delete_overlay.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := Style.panel(Style.BG_SOLID, Style.BORDER, Style.R_MD, Vector2(Style.SP_32, Style.SP_24))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.add_child(Style.banner("Supprimer la partie", "définitif", 30, Style.ALERT, Color("#1A0B09")))
	delete_label = Style.wrap_label("", Style.FS_LEAD, Style.TEXT, 460)
	v.add_child(delete_label)
	v.add_child(Style.wrap_label("Cette action est définitive.", Style.FS_SMALL, Style.TEXT_2, 460))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	delete_cancel_btn = Button.new()
	delete_cancel_btn.text = "Annuler"
	delete_cancel_btn.theme_type_variation = "AccentButton"
	delete_cancel_btn.custom_minimum_size = Vector2(200, 48)
	delete_cancel_btn.pressed.connect(cancel_delete)
	row.add_child(delete_cancel_btn)
	var ok := Button.new()
	ok.text = "Supprimer"
	ok.theme_type_variation = "DangerButton"
	ok.custom_minimum_size = Vector2(200, 48)
	ok.pressed.connect(confirm_delete)
	row.add_child(ok)
	v.add_child(row)
	box.add_child(v)
	c.add_child(box)


# ---------- données affichées ----------

func can_create() -> bool:
	return SaveManager.can_create()


func refresh() -> void:
	var used := SaveManager.used_count()
	btn_new.disabled = not can_create()
	btn_new.theme_type_variation = "MenuRowAccent" if used == 0 else "MenuRow"
	if used >= SaveManager.SLOT_COUNT:
		main_info.text = "%d emplacements utilisés sur %d" % [used, SaveManager.SLOT_COUNT]
	elif used == 0:
		main_info.text = "Aucune sauvegarde : commence par une nouvelle partie."
	else:
		main_info.text = ""
	_fill_load_list()
	_fill_new_list()


func _fill_load_list() -> void:
	for c in load_list.get_children():
		load_list.remove_child(c)
		c.queue_free()
	_del_btns.clear()
	load_hint.text = "Aucune sauvegarde pour l'instant. Lance une nouvelle partie." if SaveManager.used_count() == 0 else ""
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var info := SaveManager.read_slot(slot)
		var card := Style.panel(Style.BG_RAISED, Style.BORDER, Style.R_MD, Vector2(Style.SP_16, Style.SP_12))
		card.custom_minimum_size = Vector2(760, 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", Style.SP_16)
		var badge := Style.line_badge(str(slot), Style.BORDER_STRONG if info["status"] != "ok" else Style.LINE_A, 32)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(badge)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		h.add_child(v)
		if info["status"] == "empty":
			v.add_child(Style.caption("Emplacement %d · vide" % slot))
			v.add_child(Style.label("Aucune partie", Style.FS_BODY, Style.TEXT_3))
		elif info["status"] == "corrupt":
			v.add_child(Style.caption("Emplacement %d" % slot))
			v.add_child(Style.bold("Sauvegarde illisible", Style.FS_BODY, Style.ALERT))
			var del := Button.new()
			_del_btns[slot] = del
			del.text = "Supprimer"
			del.theme_type_variation = "DangerButton"
			del.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			del.custom_minimum_size = Vector2(150, 48)
			del.pressed.connect(func(): request_delete(slot))
			h.add_child(del)
		else:
			var d: Dictionary = info["data"]
			v.add_child(Style.caption("Emplacement %d" % slot))
			v.add_child(Style.bold(str(d["name"]), Style.FS_LEAD, Style.TEXT))
			v.add_child(Style.label(SaveManager.summary(d), Style.FS_SMALL, Style.TEXT_2))
			v.add_child(Style.mono("Sauvegarde : %s" % SaveManager.format_date(float(d.get("saved_at", 0))), Style.FS_CAPTION, Style.TEXT_3))
			var load_b := Button.new()
			load_b.text = "Charger"
			load_b.theme_type_variation = "AccentButton"
			load_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			load_b.custom_minimum_size = Vector2(170, 48)
			load_b.pressed.connect(func(): load_game(slot))
			h.add_child(load_b)
			var del2 := Button.new()
			_del_btns[slot] = del2
			del2.text = "Supprimer"
			del2.theme_type_variation = "DangerButton"
			del2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			del2.custom_minimum_size = Vector2(150, 48)
			del2.pressed.connect(func(): request_delete(slot))
			h.add_child(del2)
		card.add_child(h)
		load_list.add_child(card)


func _fill_new_list() -> void:
	for c in new_list.get_children():
		new_list.remove_child(c)
		c.queue_free()
	name_edits.clear()
	_go_btns.clear()
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var info := SaveManager.read_slot(slot)
		var card := Style.panel(Style.BG_RAISED, Style.BORDER, Style.R_MD, Vector2(Style.SP_16, Style.SP_12))
		card.custom_minimum_size = Vector2(760, 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", Style.SP_16)
		var nb := Style.line_badge(str(slot), Style.LINE_A if info["status"] == "empty" else Style.BORDER_STRONG, 32)
		h.add_child(nb)
		var l := Style.bold("Emplacement %d" % slot, Style.FS_BODY, Style.TEXT if info["status"] == "empty" else Style.TEXT_3)
		l.custom_minimum_size = Vector2(150, 0)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		if info["status"] == "empty":
			var e := LineEdit.new()
			e.text = SaveManager.default_name(slot)
			e.max_length = SaveManager.MAX_NAME
			e.custom_minimum_size = Vector2(280, 44)
			e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			e.text_submitted.connect(func(_t: String):
				if Pad.pad_active():
					open_keyboard(slot)       # à la manette, « valider » dans le champ ouvre le clavier virtuel
				else:
					_create_from_ui(slot))
			e.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_A:
					e.accept_event()
					open_keyboard(slot))
			h.add_child(e)
			name_edits[slot] = e
			var go := Button.new()
			_go_btns[slot] = go
			go.text = "Commencer"
			go.theme_type_variation = "AccentButton"
			go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			go.custom_minimum_size = Vector2(160, 44)
			go.pressed.connect(func(): _create_from_ui(slot))
			h.add_child(go)
		else:
			var name_txt := "Emplacement utilisé"
			if info["status"] == "ok":
				name_txt = "Utilisé : %s" % str(info["data"]["name"])
			var u := Style.label(name_txt, Style.FS_SMALL, Style.TEXT_3)
			u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(u)
		card.add_child(h)
		new_list.add_child(card)


# ---------- navigation ----------

func show_page(id: String) -> void:
	current = id
	title_block.visible = (id == "main")
	dim.color.a = 0.0 if id == "main" else 0.82   # on gagne de la place sur les écrans détaillés
	for k in pages:
		pages[k].visible = (k == id)
	new_error.text = ""
	refresh()
	match id:
		"main":
			var back_to: Control = _return_focus if (_return_focus != null and is_instance_valid(_return_focus) and not (_return_focus as Button).disabled) else (btn_load if SaveManager.used_count() > 0 else btn_new)
			_safe_focus.call_deferred(back_to)
		"settings":
			_safe_focus.call_deferred(settings_panel.tabs.get_tab_bar())
		"new":
			if not name_edits.is_empty():
				var k0: int = name_edits.keys()[0]
				# à la manette : « Commencer » (le nom par défaut convient), la saisie du nom se fait en allant sur le champ
				_safe_focus.call_deferred(_go_btns[k0] if (Pad.pad_active() and _go_btns.has(k0)) else name_edits[k0])
		"load":
			for c in load_list.get_children():
				var b := _first_button(c)
				if b != null and not b.disabled:
					_safe_focus.call_deferred(b)
					break


func open_keyboard(slot: int) -> void:
	var e: LineEdit = name_edits.get(slot)
	if e == null:
		return
	if keyboard == null:
		keyboard = VirtualKeyboard.new()
		add_child(keyboard)
	for c in keyboard.submitted.get_connections():
		keyboard.submitted.disconnect(c["callable"])
	for c in keyboard.cancelled.get_connections():
		keyboard.cancelled.disconnect(c["callable"])
	keyboard.submitted.connect(func(t: String):
		e.text = t
		_safe_focus.call_deferred(e))
	keyboard.cancelled.connect(func(): _safe_focus.call_deferred(e))
	keyboard.open(e.text, SaveManager.MAX_NAME)


func _safe_focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus()


func _first_button(n: Node) -> Button:
	if n is Button:
		return n
	for c in n.get_children():
		var b := _first_button(c)
		if b != null:
			return b
	return null


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or event.is_echo():
		return
	if creator != null and creator.visible:
		return                            # l'écran de création gère son propre retour
	if keyboard != null and keyboard.is_open:
		return
	get_viewport().set_input_as_handled()
	if delete_overlay.visible:
		cancel_delete()
	elif current == "settings":
		if not settings_panel.consume_escape():
			show_page("main")
	elif current != "main":
		show_page("main")


func _quit() -> void:
	GameSettings.save_now()
	get_tree().quit()


# ---------- actions ----------

func _create_from_ui(slot: int) -> void:
	# Emplacement choisi : création du personnage avant d'écrire quoi que ce soit (un retour laisse l'emplacement libre).
	var e: LineEdit = name_edits.get(slot)
	if slot < 1 or slot > SaveManager.SLOT_COUNT or not SaveManager.is_free(slot):
		new_error.text = "Cet emplacement est déjà utilisé."
		return
	open_creator(slot, e.text if e != null else "")


func open_creator(slot: int, save_name: String) -> void:
	_creating_slot = slot
	_creating_name = save_name
	if creator == null:
		creator = CharacterCreator.new()
		add_child(creator)
		creator.confirmed.connect(func(k: String, n: String):
			var err := create_game(_creating_slot, _creating_name, true, {"kind": k, "name": n})
			if err != "":
				show_page("new")
				new_error.text = err)
		creator.cancelled.connect(func():
			_creating_slot = 0
			show_page("new"))
	creator.open("h", "", true)


func create_game(slot: int, raw_name: String, start := true, hero: Dictionary = SaveManager.DEFAULT_HERO) -> String:
	if slot < 1 or slot > SaveManager.SLOT_COUNT:
		return "Emplacement invalide."
	if not SaveManager.is_free(slot):
		return "Cet emplacement est déjà utilisé."
	var data := SaveManager.new_data(SaveManager.clean_name(raw_name, slot), hero)
	var err := SaveManager.write_slot(slot, data)
	if err != "":
		return "Impossible de créer la partie : %s" % err
	refresh()
	if start:
		_start(slot, data)
	return ""


func load_game(slot: int, start := true) -> String:
	var info := SaveManager.read_slot(slot)
	if info["status"] != "ok":
		return "Sauvegarde introuvable ou illisible."
	if start:
		_start(slot, info["data"])
	return ""


func _start(slot: int, data: Dictionary) -> void:
	SaveManager.active_slot = slot
	SaveManager.current_data = data
	GameSettings.save_now()
	Chargement.go(get_tree(), GAME_SCENE)


func request_delete(slot: int) -> void:
	var info := SaveManager.read_slot(slot)
	if info["status"] == "empty":
		return
	pending_delete = slot
	_del_slot = slot
	var nm := "cette sauvegarde illisible" if info["status"] == "corrupt" else "la partie « %s »" % str(info["data"]["name"])
	delete_label.text = "Supprimer %s (emplacement %d) ?" % [nm, slot]
	delete_overlay.visible = true
	delete_cancel_btn.grab_focus.call_deferred()


func cancel_delete() -> void:
	pending_delete = 0
	delete_overlay.visible = false
	refresh()
	if _del_btns.has(_del_slot):
		_safe_focus.call_deferred(_del_btns[_del_slot])      # la sélection revient sur le bouton « Supprimer » d'où l'on vient


func confirm_delete() -> void:
	if pending_delete > 0:
		SaveManager.delete_slot(pending_delete)
	pending_delete = 0
	delete_overlay.visible = false
	refresh()
	show_page(current)
