extends CanvasLayer
# Interface en jeu : HUD, téléphone et bilan de fin de soirée.

const Style := preload("res://scripts/style.gd")
const WorldScript := preload("res://scripts/world.gd")
const Inventory := preload("res://scripts/inventory.gd")
const HeartsScript := preload("res://scripts/hearts.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Transit := preload("res://scripts/transit.gd")
const PhotoScript := preload("res://scripts/photo.gd")
const Variants := preload("res://scripts/variants.gd")

signal offer_accepted(id: String)
signal notif_opened(id: String)
signal offer_cancelled(id: String)
signal call_requested
signal metro_chosen(index: int)
signal metro_closed
signal notif_choice(nid: String, idx: int)
signal lot_selected(id: int)
signal ingredient_bought(id: String)
signal dialog_choice(idx: int)
signal purchase_requested(id: String)
signal card_choice(idx: int)
signal replay_requested
signal menu_requested

var offers := {}
var shown_message := ""

var hud_root: Control
var phone: PanelContainer
var phone_body: VBoxContainer
var bilan: ColorRect
var bilan_title: Label
var bilan_text: Label
var bilan_lines: Label

# HUD : éléments
var _obj_label: Label
var _money_panel: PanelContainer
var _money_label: Label
var _gain_label: Label
var _gain_tween: Tween
var _crosshair: Panel
var _prompt_panel: PanelContainer
var _prompt_key: Label
var _prompt_text: Label
var _item_label: Label
var hotbar_slots: Array = []
var _slots: Array = []
var _selected := 0
var _notice_panel: PanelContainer
var _notice_key: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _fps_panel: PanelContainer
var _hearts: Control
var _bar_panel: Control
var _stam_root: Control
var _stam_fill: ColorRect
var _stam_fade := 0.0
var _player: Node
var _clock_panel: PanelContainer
var _clock_label: Label
var _phone_clock: Label
var _flash: ColorRect
var _fade: ColorRect
var _health := 10.0
var _clock_text := "07:30"
var _day_text := "Jour 1"
var _fps_label: Label
var _fps_timer := 0.0
var _goal_label: Label
var _zone_name := "Gares"
var metro_panel: PanelContainer
var metro_box: VBoxContainer
var metro_buttons: Array = []
var card_root: ColorRect
var card_box: VBoxContainer
var card_buttons: Array = []
var card_title_text := ""
var card_text := ""
var card_photo := ""
var dialog_panel: PanelContainer
var dialog_box: VBoxContainer
var dialog_buttons: Array = []
var dialog_text := ""
var dialog_speaker := ""
var _tab := "demandes"
var _opened := {}              # notifications dépliées dans le téléphone

# valeurs mises en cache (le HUD peut être reconstruit si la taille change)
var _objective := ""
var _goal_text := ""
var _money := 0
var _stock := 0
var _prompt_action_id := ""
var _prompt_action_text := ""
var _toast_text := ""
var _toast_time := 0.0
var _notice_time := 0.0
var _phone_open := false
var _pause_open := false
var _ended := false
var _last_state := {}


func setup(offers_data: Dictionary) -> void:
	offers = offers_data
	_build_hud()
	_build_phone()
	_build_bilan()
	_build_metro()
	_build_dialog()
	_build_card()
	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.05, 0.08, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameSettings.ui_changed.connect(_on_ui_changed)
	GameSettings.bindings_changed.connect(_on_bindings_changed)


func bind(game: Node) -> void:
	_player = game.player
	game.state_changed.connect(refresh)
	game.money_changed.connect(_on_money_changed)
	game.message_received.connect(notify_message)
	game.interaction_changed.connect(set_interaction)
	game.health_changed.connect(_on_health)
	game.clock_changed.connect(set_clock)
	game.inventory_changed.connect(_on_inventory)
	game.phone_tab_requested.connect(show_tab)
	notif_opened.connect(game.read_notif)
	call_requested.connect(game.call_yanis)
	game.zone_changed.connect(func(_id, zn): set_zone(zn))
	metro_chosen.connect(func(i): game.ride(game.metro_options[i]))
	metro_closed.connect(game.close_metro)


func _s(v: float) -> int:
	return int(round(v * GameSettings.hud_scale))


# ---------- HUD ----------

func _anchor(c: Control, ax: float, ay: float, ox: float, oy: float, gh: int, gv: int) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = ox
	c.offset_right = ox
	c.offset_top = oy
	c.offset_bottom = oy
	c.grow_horizontal = gh
	c.grow_vertical = gv


func _hud_panel(accent_left := false) -> PanelContainer:
	var p := Style.panel(Style.BG, Color(0.3, 0.31, 0.34, 0.6), 10, Vector2(_s(16), _s(10)))
	if accent_left:
		var st: StyleBoxFlat = p.get_theme_stylebox("panel")
		st.border_width_left = 4
		st.border_color = Style.ACCENT
	return p


func _keycap(text: String) -> PanelContainer:
	var k := Style.panel(Style.ACCENT, Color(0, 0, 0, 0), 6, Vector2(_s(10), _s(3)))
	var l := Style.label(text, _s(20), Style.ON_ACCENT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(_s(16), 0)
	k.add_child(l)
	return k


func _build_hud() -> void:
	if hud_root != null:
		remove_child(hud_root)
		hud_root.queue_free()
	hud_root = Control.new()
	hud_root.theme = Style.theme()
	add_child(hud_root)
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := Style.MARGIN
	var end := Control.GROW_DIRECTION_END
	var begin := Control.GROW_DIRECTION_BEGIN
	var both := Control.GROW_DIRECTION_BOTH

	# objectif (haut gauche)
	var obj := _hud_panel(true)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 2)
	ov.add_child(Style.label("OBJECTIF", _s(12), Style.ACCENT))
	_obj_label = Style.wrap_label("", _s(19), Style.TEXT, _s(360))
	ov.add_child(_obj_label)
	_goal_label = Style.wrap_label("", _s(15), Style.ACCENT, _s(360))
	ov.add_child(_goal_label)
	obj.add_child(ov)
	hud_root.add_child(obj)
	_anchor(obj, 0, 0, m, m, end, end)

	# argent (haut droite)
	_money_panel = _hud_panel()
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", _s(12))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 0)
	mv.add_child(Style.label("SOLDE", _s(12), Style.DIM))
	_money_label = Style.label("", _s(30), Style.TEXT)
	mv.add_child(_money_label)
	mh.add_child(mv)
	_gain_label = Style.label("", _s(22), Style.ACCENT)
	_gain_label.custom_minimum_size = Vector2(_s(80), 0)
	_gain_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_gain_label.modulate.a = 0.0
	mh.add_child(_gain_label)
	_money_panel.add_child(mh)
	hud_root.add_child(_money_panel)
	_anchor(_money_panel, 1, 0, -m, m, begin, end)

	# message reçu (haut centre)
	_notice_panel = _hud_panel(true)
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", _s(10))
	nh.add_child(Style.label("Nouveau message", _s(18), Style.ACCENT))
	var nk := _keycap("")
	_notice_key = nk.get_child(0)
	nh.add_child(nk)
	nh.add_child(Style.label("pour ouvrir le téléphone", _s(18), Style.TEXT))
	_notice_panel.add_child(nh)
	hud_root.add_child(_notice_panel)
	_anchor(_notice_panel, 1, 0, -m, m + _s(88), begin, end)

	# viseur (centre)
	_crosshair = Panel.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(1, 1, 1, 0.75)
	cs.set_corner_radius_all(4)
	cs.shadow_color = Color(0, 0, 0, 0.6)
	cs.shadow_size = 2
	_crosshair.add_theme_stylebox_override("panel", cs)
	_crosshair.custom_minimum_size = Vector2(_s(6), _s(6))
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_crosshair)
	_anchor(_crosshair, 0.5, 0.5, -_s(3), -_s(3), end, end)
	_crosshair.size = Vector2(_s(6), _s(6))

	# indication d'interaction (sous le viseur)
	_prompt_panel = _hud_panel()
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", _s(10))
	var pk := _keycap("")
	_prompt_key = pk.get_child(0)
	ph.add_child(pk)
	_prompt_text = Style.label("", _s(20), Style.TEXT)
	ph.add_child(_prompt_text)
	_prompt_panel.add_child(ph)
	hud_root.add_child(_prompt_panel)
	_anchor(_prompt_panel, 0.5, 0.5, 0, _s(34), both, end)

	# horloge (haut centre)
	_clock_panel = _hud_panel()
	_clock_label = Style.label("", _s(17), Style.TEXT)
	_clock_panel.add_child(_clock_label)
	hud_root.add_child(_clock_panel)
	_anchor(_clock_panel, 0.5, 0, 0, m, both, end)

	# barre d'inventaire (bas centre) : 9 emplacements
	var bar := _hud_panel()
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", _s(4))
	_hearts = HeartsScript.new()
	_hearts.px = _s(22)
	_hearts.value = _health
	bv.add_child(_hearts)
	_bar_panel = bar
	# jauge d'endurance (sprint) : fine, visible seulement quand elle n'est pas pleine
	_stam_root = Control.new()
	_stam_root.custom_minimum_size = Vector2(_s(230), _s(8))
	_stam_root.modulate.a = 0.0
	var st_track := ColorRect.new()
	st_track.color = Color(0.03, 0.04, 0.06, 0.9)
	st_track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stam_root.add_child(st_track)
	_stam_fill = ColorRect.new()
	_stam_fill.color = Color(0.35, 0.82, 0.95)
	_stam_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stam_fill.anchor_right = 1.0
	_stam_root.add_child(_stam_fill)
	var st_wrap := CenterContainer.new()
	st_wrap.add_child(_stam_root)
	bv.add_child(st_wrap)
	_item_label = Style.label("", _s(16), Style.TEXT)
	_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_item_label)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", _s(6))
	hotbar_slots.clear()
	for i in range(Inventory.SIZE):
		var slot := _make_slot(i)
		bh.add_child(slot)
		hotbar_slots.append(slot)
	bv.add_child(bh)
	bar.add_child(bv)
	hud_root.add_child(bar)
	_anchor(bar, 0.5, 1, 0, -m, both, begin)

	# bandeau de texte (au-dessus de l'inventaire)
	_toast_panel = _hud_panel()
	_toast_label = Style.wrap_label("", _s(19), Style.TEXT, _s(520))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)
	hud_root.add_child(_toast_panel)
	_anchor(_toast_panel, 0.5, 1, 0, -(m + _s(150)), both, begin)

	# statistiques de rendu (bas gauche)
	_fps_panel = _hud_panel()
	_fps_label = Style.label("", _s(15), Style.DIM)
	_fps_panel.add_child(_fps_label)
	hud_root.add_child(_fps_panel)
	_anchor(_fps_panel, 0, 1, m, -m, end, begin)

	_refresh_hud_values()


func _make_slot(i: int) -> Control:
	var sz := _s(54)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(sz, sz)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var num := Style.label(str(i + 1), _s(12), Style.FAINT)
	num.position = Vector2(_s(5), _s(1))
	p.add_child(num)
	var icon := Style.label("", _s(26), Style.TEXT)
	icon.name = "Icon"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.size = Vector2(sz, sz)
	p.add_child(icon)
	var qty := Style.label("", _s(15), Style.ACCENT)
	qty.name = "Qty"
	qty.position = Vector2(sz - _s(26), sz - _s(24))
	qty.size = Vector2(_s(22), _s(20))
	qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(qty)
	return p


func _update_hotbar() -> void:
	if hotbar_slots.is_empty():
		return
	var defs: Dictionary = Inventory.defs()
	for i in range(hotbar_slots.size()):
		var p: Panel = hotbar_slots[i]
		var sel: bool = i == _selected
		var e: Dictionary = _slots[i] if i < _slots.size() else {}
		p.add_theme_stylebox_override("panel", Style.box(Color(0.2, 0.21, 0.24, 0.95) if sel else Color(0.12, 0.125, 0.14, 0.8), Style.ACCENT if sel else Style.BORDER, 8, 3 if sel else 1, Vector2(0, 0)))
		var icon: Label = p.get_node("Icon")
		var qty: Label = p.get_node("Qty")
		if e.is_empty():
			icon.text = ""
			qty.text = ""
		else:
			var d: Dictionary = defs[e["id"]]
			icon.text = d["letter"]
			icon.add_theme_color_override("font_color", d["color"])
			qty.text = "×%d" % e["qty"] if int(e["qty"]) > 1 else ""
	var cur: Dictionary = _slots[_selected] if _selected < _slots.size() else {}
	_item_label.text = "" if cur.is_empty() else str(defs[cur["id"]]["name"])


func _on_health(v: float) -> void:
	_health = v
	if _hearts != null:
		_hearts.set_value(v)


func set_clock(day: int, minutes: float) -> void:
	var m := int(minutes) % 1440
	_clock_text = "%02d:%02d" % [m / 60, m % 60]
	_day_text = "Jour %d" % day
	if _clock_label != null:
		_clock_label.text = "%s  ·  %s  ·  %s" % [_day_text, _clock_text, _zone_name]
	if _phone_clock != null:
		_phone_clock.text = _clock_text


func flash_damage() -> void:
	_flash.color.a = 0.38
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.45)


func fade_to(alpha: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, seconds)
	await tw.finished


func fade_alpha() -> float:
	return _fade.color.a


func _on_inventory(slots: Array, selected: int) -> void:
	_slots = slots
	_selected = selected
	_update_hotbar()


func _refresh_hud_values() -> void:
	_clock_label.text = "%s  ·  %s  ·  %s" % [_day_text, _clock_text, _zone_name]
	_hearts.set_value(_health)
	_obj_label.text = _objective
	_goal_label.text = _goal_text
	_money_label.text = Campaign.fmt(_money)
	_update_hotbar()
	_notice_key.text = GameSettings.key_text("toggle_phone")
	_toast_label.text = _toast_text
	_update_prompt_labels()
	_apply_visibility()


func _update_prompt_labels() -> void:
	if _prompt_key == null:
		return
	_prompt_key.text = GameSettings.key_text(_prompt_action_id) if _prompt_action_id != "" else ""
	_prompt_text.text = _prompt_action_text


func prompt_key_text() -> String:
	return _prompt_key.text if _prompt_key != null else ""


func _apply_visibility() -> void:
	hud_root.visible = not _pause_open and not _ended
	_money_panel.visible = not _phone_open
	_notice_panel.visible = _notice_time > 0.0 and not _phone_open
	_toast_panel.visible = _toast_text != "" and not _phone_open
	_prompt_panel.visible = _prompt_action_text != "" and not _phone_open
	_crosshair.visible = GameSettings.crosshair and not _phone_open
	_fps_panel.visible = GameSettings.show_fps
	if _bar_panel != null:
		_bar_panel.visible = not (dialog_panel != null and dialog_panel.visible)


func _on_ui_changed() -> void:
	_build_hud()


func _on_bindings_changed() -> void:
	if hud_root == null:
		return
	_notice_key.text = GameSettings.key_text("toggle_phone")
	_update_prompt_labels()
	if not _last_state.is_empty():
		refresh(_last_state)


func _update_fps() -> void:
	var fps := Engine.get_frames_per_second()
	var ms := 1000.0 / maxf(1.0, float(fps))
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_fps_label.text = "%d FPS  ·  %.1f ms  ·  %d appels de rendu" % [fps, ms, calls]


func fps_text() -> String:
	return _fps_label.text


func _update_stamina(delta: float) -> void:
	if _player == null or _stam_root == null or not is_instance_valid(_stam_root):
		return
	var v: float = _player.stamina
	var show: bool = v < 0.995 or _player.sprinting
	_stam_fade = move_toward(_stam_fade, 1.0 if show else 0.0, delta * (6.0 if show else 2.5))
	_stam_root.modulate.a = _stam_fade
	_stam_fill.anchor_right = clampf(v, 0.0, 1.0)
	_stam_fill.offset_right = 0.0
	_stam_fill.color = Color(0.95, 0.55, 0.2) if _player.exhausted else Color(0.35, 0.82, 0.95)


func _process(delta: float) -> void:
	_update_stamina(delta)
	_fps_timer -= delta
	if _fps_timer <= 0.0 and _fps_label != null:
		_fps_timer = 0.25
		_update_fps()
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast_text = ""
			_toast_label.text = ""
			_apply_visibility()
	if _notice_time > 0.0:
		_notice_time -= delta
		if _notice_time <= 0.0:
			_apply_visibility()


func toast(text: String, seconds := 6.0) -> void:
	_toast_text = text
	_toast_label.text = text
	_toast_time = seconds
	_apply_visibility()


func notify_message() -> void:
	_notice_key.text = GameSettings.key_text("toggle_phone")
	_notice_time = 7.0
	_apply_visibility()
	GameSettings.play_sfx("message")


func set_interaction(action_id: String, text: String) -> void:
	_prompt_action_id = action_id
	_prompt_action_text = text
	_update_prompt_labels()
	_apply_visibility()


func _on_money_changed(total: int, delta: int) -> void:
	_money = total
	_money_label.text = Campaign.fmt(total)
	if delta == 0:
		return
	_gain_label.text = ("+%d €" % delta) if delta > 0 else ("−%d €" % -delta)
	_gain_label.modulate.a = 1.0
	if _gain_tween != null:
		_gain_tween.kill()
	_gain_tween = create_tween()
	_gain_tween.tween_interval(1.8)
	_gain_tween.tween_property(_gain_label, "modulate:a", 0.0, 0.7)


func gain_text() -> String:
	return _gain_label.text


func set_overlay(phone_open: bool, pause_open: bool) -> void:
	_phone_open = phone_open
	_pause_open = pause_open
	_apply_visibility()


# ---------- Téléphone ----------

func _build_phone() -> void:
	phone = Style.panel(Color(0.075, 0.08, 0.095, 0.97), Color(0.34, 0.35, 0.39), 28, Vector2(0, 0))
	phone.theme = Style.theme()
	add_child(phone)
	phone.anchor_left = 1
	phone.anchor_right = 1
	phone.anchor_top = 0.5
	phone.anchor_bottom = 0.5
	phone.offset_left = -390
	phone.offset_right = -30
	phone.offset_top = -330
	phone.offset_bottom = 330
	phone_body = VBoxContainer.new()
	phone_body.add_theme_constant_override("separation", 10)
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, 18)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	phone_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(phone_body)
	mc.add_child(scroll)
	phone.add_child(mc)


func show_phone(v: bool) -> void:
	phone.visible = v
	_phone_open = v
	_apply_visibility()


func refresh(st: Dictionary) -> void:
	_last_state = st
	_objective = str(st["objective"])
	_goal_text = str(st["goal_line"])
	_money = int(st["money"])
	_stock = int(st["stock"])
	if _obj_label != null:
		_refresh_hud_values()
	_build_phone_content(st)


func set_zone(zone_name: String) -> void:
	_zone_name = zone_name
	if _clock_label != null:
		_clock_label.text = "%s  ·  %s  ·  %s" % [_day_text, _clock_text, _zone_name]


func _build_metro() -> void:
	metro_panel = Style.panel(Color(0.075, 0.08, 0.095, 0.97), Color(0.34, 0.35, 0.39), 20, Vector2(0, 0))
	metro_panel.theme = Style.theme()
	add_child(metro_panel)
	metro_panel.visible = false
	metro_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	metro_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	metro_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, 22)
	metro_panel.add_child(mc)
	metro_box = VBoxContainer.new()
	metro_box.add_theme_constant_override("separation", 8)
	metro_box.custom_minimum_size = Vector2(460, 0)
	mc.add_child(metro_box)


func _build_dialog() -> void:
	dialog_panel = Style.panel(Color(0.075, 0.08, 0.095, 0.97), Color(0.34, 0.35, 0.39), 20, Vector2(0, 0))
	dialog_panel.theme = Style.theme()
	add_child(dialog_panel)
	dialog_panel.visible = false
	# En bas de l'écran : le visage du personnage qui parle reste visible au centre.
	dialog_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 36)
	dialog_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, 22)
	dialog_panel.add_child(mc)
	dialog_box = VBoxContainer.new()
	dialog_box.add_theme_constant_override("separation", 10)
	dialog_box.custom_minimum_size = Vector2(520, 0)
	mc.add_child(dialog_box)


func _build_card() -> void:
	card_root = ColorRect.new()
	card_root.color = Color(0, 0, 0, 1)
	card_root.theme = Style.theme()
	add_child(card_root)
	card_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_root.mouse_filter = Control.MOUSE_FILTER_STOP
	card_root.visible = false
	var center := CenterContainer.new()
	card_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_box = VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 16)
	card_box.custom_minimum_size = Vector2(600, 0)
	center.add_child(card_box)


func show_card(title: String, text: String, photo := "", buttons: Array = ["Continuer"]) -> void:
	# Écran plein (noir) : titre, texte, photo éventuelle, boutons.
	for c in card_box.get_children():
		card_box.remove_child(c)
		c.queue_free()
	card_buttons.clear()
	card_title_text = title
	card_text = text
	card_photo = photo
	if title != "":
		var tl := Style.label(title, 34, Style.ACCENT)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_box.add_child(tl)
	if photo != "":
		var ph: Control = PhotoScript.new()
		ph.set_kind(photo)
		ph.custom_minimum_size = Vector2(460, 300)
		ph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card_box.add_child(ph)
	if text != "":
		var tx := Style.wrap_label(text, 19, Style.TEXT, 600)
		tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_box.add_child(tx)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for i in range(buttons.size()):
		var b := Button.new()
		b.text = str(buttons[i])
		b.custom_minimum_size = Vector2(220, 46)
		b.focus_mode = Control.FOCUS_NONE
		var idx := i
		b.pressed.connect(func(): card_choice.emit(idx))
		row.add_child(b)
		card_buttons.append(b)
	card_box.add_child(row)
	card_root.visible = true
	hud_root.visible = false
	phone.visible = false


func hide_card() -> void:
	card_root.visible = false
	_apply_visibility()


func show_dialog(speaker: String, text: String, labels: Array) -> void:
	for c in dialog_box.get_children():
		dialog_box.remove_child(c)
		c.queue_free()
	dialog_buttons.clear()
	dialog_text = text
	dialog_speaker = speaker
	dialog_box.add_child(Style.label(speaker, 24, Style.ACCENT))
	dialog_box.add_child(Style.wrap_label(text, 17, Style.TEXT, 520))
	for i in range(labels.size()):
		var b := Button.new()
		b.text = str(labels[i])
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var idx := i
		b.pressed.connect(func(): dialog_choice.emit(idx))
		dialog_box.add_child(b)
		dialog_buttons.append(b)
	dialog_panel.visible = true
	_phone_open = true
	_apply_visibility()


func hide_dialog() -> void:
	dialog_panel.visible = false
	_phone_open = false
	_apply_visibility()


func show_metro(station: String, options: Array, title := "") -> void:
	for c in metro_box.get_children():
		metro_box.remove_child(c)
		c.queue_free()
	metro_buttons.clear()
	metro_box.add_child(Style.label(title if title != "" else "Métro — %s" % Transit.station_name(station), 26, Style.ACCENT))
	if title == "":
		metro_box.add_child(Style.wrap_label("Ligne a : Gares · Charles-de-Gaulle · République · Sainte-Anne", 14, Style.DIM, 460))
		metro_box.add_child(Style.wrap_label("Ligne b : Gares · Saint-Germain · Sainte-Anne", 14, Style.DIM, 460))
		metro_box.add_child(Style.wrap_label("Correspondances à Gares et à Sainte-Anne.", 13, Style.FAINT, 460))
	metro_box.add_child(Style.label("Où vas-tu ?", 18, Style.TEXT))
	for i in range(options.size()):
		var o: Dictionary = options[i]
		var b := Button.new()
		b.text = ("%s   (direction %s)" % [Transit.ride_text(o), o["toward"]]) if o["mode"] != "car" else Transit.ride_text(o)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx := i
		b.pressed.connect(func(): metro_chosen.emit(idx))
		metro_box.add_child(b)
		metro_buttons.append(b)
	var close := Button.new()
	close.text = "Rester ici"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): metro_closed.emit())
	metro_box.add_child(close)
	metro_panel.visible = true
	_phone_open = true
	_apply_visibility()


func hide_metro() -> void:
	metro_panel.visible = false
	_phone_open = false
	_apply_visibility()


func show_tab(tab: String) -> void:
	_tab = tab
	if not _last_state.is_empty():
		_build_phone_content(_last_state)


func _portrait(id: String, px: int) -> Control:
	var o: Dictionary = offers[id]
	var tex: Texture2D = WorldScript.load_tex(o["portrait"])
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(px, px)
		return tr
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(px, px)
	p.add_theme_stylebox_override("panel", Style.box(o["color"], Color(0, 0, 0, 0), 10, 0, Vector2(0, 0)))
	var l := Style.label(o["letter"], int(px * 0.55), Color(0.08, 0.08, 0.12))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


func _tab_button(label: String, id: String, badge := 0) -> Button:
	var b := Button.new()
	b.text = ("● " if badge > 0 else "") + label
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = _tab == id
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(func(): show_tab(id))
	return b


func _build_phone_content(st: Dictionary) -> void:
	for c in phone_body.get_children():
		phone_body.remove_child(c)
		c.queue_free()
	var top := HBoxContainer.new()
	_phone_clock = Style.label(_clock_text, 16, Style.DIM)
	_phone_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_phone_clock)
	top.add_child(Style.label("Rennes 4G", 14, Style.DIM))
	phone_body.add_child(top)
	if st.get("crypto", false) and _tab == "demandes":
		_tab = "dash"
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	if st.get("crypto", false):
		tabs.add_child(_tab_button("Tableau", "dash"))
	tabs.add_child(_tab_button("Objectifs", "daily"))
	tabs.add_child(_tab_button("Demandes", "demandes"))
	tabs.add_child(_tab_button("Messages", "messages", int(st["unread"]) + int(st.get("pending", 0))))
	tabs.add_child(_tab_button("Clients", "clients"))
	tabs.add_child(_tab_button("Stock", "stock"))
	tabs.add_child(_tab_button("Banque", "bank"))
	phone_body.add_child(tabs)
	shown_message = ""
	match _tab:
		"messages":
			_messages_view(st)
		"bank":
			_bank_view(st)
		"daily":
			_daily_view(st)
		"dash":
			_dash_view(st)
		"clients":
			_clients_view(st)
		"stock":
			_stock_view(st)
		_:
			_offers_view(st)
	phone_body.add_child(Style.label("Solde : %s   ·   Weed : %d" % [Campaign.fmt(int(st["money"])), int(st["stock"])], 15, Style.DIM))
	phone_body.add_child(Style.label("[%s] pour fermer" % GameSettings.key_text("toggle_phone"), 13, Style.FAINT))


func _gauge(label: String, value: float, color: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := Style.label(label, 12, Style.DIM)
	l.custom_minimum_size = Vector2(88, 0)
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(120, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", sb)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.16, 0.17, 0.2)
	bg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	h.add_child(bar)
	h.add_child(Style.label("%d" % int(value), 12, Style.TEXT))
	return h


func _daily_view(st: Dictionary) -> void:
	var tasks: Array = st["daily"]
	var done := 0
	for t in tasks:
		if t["done"]:
			done += 1
	phone_body.add_child(Style.label("Objectifs du jour : %d/%d" % [done, tasks.size()], 24, Style.TEXT))
	for t in tasks:
		var row := Style.wrap_label(("✓  " if t["done"] else "○  ") + str(t["text"]), 15, Style.DIM if t["done"] else Style.TEXT, 300)
		phone_body.add_child(row)
	if st["daily_done"]:
		phone_body.add_child(Style.wrap_label("Plus rien à faire aujourd'hui : va te coucher dans ton studio (le lit est disponible).", 15, Style.ACCENT, 300))


func _dash_view(st: Dictionary) -> void:
	# Téléphone chiffré : commandes, conversations et alertes regroupées.
	phone_body.add_child(Style.label("Tableau chiffré", 24, Style.TEXT))
	phone_body.add_child(Style.label("Commandes", 16, Style.ACCENT))
	var any := false
	for id in st["demands"]:
		var dm: Dictionary = st["demands"][id]
		var o: Dictionary = offers[id]
		var state: String = {"new": "à accepter", "accepted": "acceptée", "done": "livrée", "interrupted": "interrompue"}.get(dm["state"], "")
		var dl := ""
		if float(dm["deadline"]) > 0.0:
			var m := int(float(dm["deadline"])) % 1440
			dl = " · avant %02d:%02d" % [m / 60, m % 60]
		phone_body.add_child(Style.wrap_label("%s · %d unités · %s%s" % [o["name"], int(dm["qty"]), state, dl], 13, Style.TEXT, 300))
		any = true
	if not any:
		phone_body.add_child(Style.label("Aucune commande.", 13, Style.DIM))
	phone_body.add_child(Style.label("Conversations", 16, Style.ACCENT))
	var groups := {}
	for n in st["notifs"]:
		var g: Dictionary = groups.get(n["from"], {"n": 0, "u": 0})
		g["n"] = int(g["n"]) + 1
		if not n["read"]:
			g["u"] = int(g["u"]) + 1
		groups[n["from"]] = g
	for who in groups:
		phone_body.add_child(Style.label("%s : %d message(s), %d non lu(s)" % [who, int(groups[who]["n"]), int(groups[who]["u"])], 13, Style.TEXT))
	phone_body.add_child(Style.label("Alertes", 16, Style.ACCENT))
	var alerts: Array = []
	alerts.append("Loyer : %s fin du jour %d" % [Campaign.fmt(int(st["rent_total"])), int(st["rent_due_day"])])
	if int(st["pending"]) > 0:
		alerts.append("%d réponse(s) attendue(s) dans les messages" % int(st["pending"]))
	for p in st["promises"]:
		if p["status"] == "open":
			alerts.append("Promesse : %s (jour %d)" % [p["text"], int(p["due_day"])])
	if int(st["police"]) >= 1:
		alerts.append("Police : palier %d sur 3" % int(st["police"]))
	if str(st["summon_status"]) == "pending":
		alerts.append("Convocation au commissariat : jour %d à partir de %d h" % [int(st["summon_day"]), Campaign.B.SUMMON_HOUR])
	var mm: Dictionary = st["malo"]
	if int(mm["conflict"]) > 0 and not mm["resolved"]:
		alerts.append("Malo : conflit %s (réparation avant le jour %d)" % ["grave" if int(mm["conflict"]) >= Campaign.B.MALO_CONFLICT_GRAVE else "ouvert", int(mm["repair_due"])])
	for a in alerts:
		phone_body.add_child(Style.wrap_label("• " + a, 13, Style.TEXT, 300))


func _clients_view(st: Dictionary) -> void:
	phone_body.add_child(Style.label("Clients", 24, Style.TEXT))
	for id in st["customers"]:
		var c: Dictionary = st["customers"][id]
		var cfg: Dictionary = Campaign.B.CUSTOMERS[id]
		var card := Style.panel(Style.BG_RAISED, Style.BORDER, 12, Vector2(10, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		v.add_child(Style.label(cfg["name"], 17, Style.TEXT))
		v.add_child(_gauge("Satisfaction", float(c["sat"]), Color(0.35, 0.75, 0.45)))
		v.add_child(_gauge("Confiance", float(c["trust"]), Color(0.35, 0.6, 0.9)))
		v.add_child(_gauge("Dépendance", float(c["dep"]), Color(0.9, 0.55, 0.25)))
		var likes: Array = []
		for i in cfg["likes"]:
			likes.append(Variants.INGREDIENTS[i]["short"])
		var dis: Array = []
		for i in cfg["dislikes"]:
			dis.append(Variants.INGREDIENTS[i]["short"])
		var pref := "Aime : %s" % (", ".join(likes) if not likes.is_empty() else "—")
		pref += "  ·  Évite : %s" % (", ".join(dis) if not dis.is_empty() else "—")
		pref += "  ·  Qualité ≥ %d" % int(cfg["quality_min"])
		v.add_child(Style.wrap_label(pref, 12, Style.DIM, 290))
		if not c["reviews"].is_empty():
			var r: Dictionary = c["reviews"][c["reviews"].size() - 1]
			v.add_child(Style.wrap_label("%s  %s" % ["★".repeat(int(r["stars"])) + "☆".repeat(5 - int(r["stars"])), r["text"]], 13, Style.TEXT, 290))
		match str(c["left"]):
			"respected":
				v.add_child(Style.label("A demandé qu'on le laisse tranquille : respecté.", 12, Style.ACCENT))
			"asked":
				v.add_child(Style.label("Demande qu'on le laisse tranquille.", 12, Style.ACCENT))
			"ignored":
				v.add_child(Style.label("Demande ignorée : il s'en souvient.", 12, Style.FAINT))
		if id == "malo":
			var m: Dictionary = st["malo"]
			var state := "Aucun conflit"
			if int(m["conflict"]) > 0:
				state = "Conflit réglé" if m["resolved"] else ("Conflit GRAVE" if int(m["conflict"]) >= Campaign.B.MALO_CONFLICT_GRAVE else "Conflit ouvert")
			v.add_child(Style.label(state, 13, Style.ACCENT))
		card.add_child(v)
		phone_body.add_child(card)


func _stock_view(st: Dictionary) -> void:
	phone_body.add_child(Style.label("Stock", 24, Style.TEXT))
	if st["lots"].is_empty():
		phone_body.add_child(Style.label("Aucun lot en poche.", 14, Style.DIM))
	for l in st["lots"]:
		var card := Style.panel(Style.BG_RAISED, Style.ACCENT if int(st["selected_lot"]) == int(l["id"]) else Style.BORDER, 12, Vector2(10, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		v.add_child(Style.label("%s ×%d" % [Variants.name_of(l["ings"]), int(l["qty"])], 16, Style.TEXT))
		v.add_child(Style.wrap_label("Qualité %d/100 · récolté jour %d. %s" % [int(l["quality"]), int(l["day"]), Variants.describe(l["ings"])], 12, Style.DIM, 290))
		var b := Button.new()
		b.text = "Livrer en priorité" if int(st["selected_lot"]) != int(l["id"]) else "Lot prioritaire ✓"
		b.focus_mode = Control.FOCUS_NONE
		var lid: int = int(l["id"])
		b.pressed.connect(func(): lot_selected.emit(lid))
		v.add_child(b)
		card.add_child(v)
		phone_body.add_child(card)
	phone_body.add_child(Style.label("Graines (variétés)", 16, Style.TEXT))
	for i in Variants.INGREDIENTS:
		var ing: Dictionary = Variants.INGREDIENTS[i]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		row.add_child(Style.label("%s (×%d)" % [ing["name"], int(st["ingredients"].get(i, 0))], 14, Style.TEXT))
		row.add_child(Style.wrap_label(ing["effect"], 12, Style.DIM, 290))
		var bb := Button.new()
		bb.text = "Commander (−%s)" % Campaign.fmt(int(ing["cost"]))
		bb.focus_mode = Control.FOCUS_NONE
		var iid: String = i
		bb.pressed.connect(func(): ingredient_bought.emit(iid))
		row.add_child(bb)
		phone_body.add_child(row)
	var any := false
	for site in st["nourrices"]:
		var n: Dictionary = st["nourrices"][site]
		if n["hired"]:
			any = true
			var cfg: Dictionary = Campaign.B.NOURRICES[site]
			var lots_n := 0
			for l in n["stock"]:
				lots_n += int(l["qty"])
			phone_body.add_child(Style.wrap_label("%s (%s) : %d/%d unités · confiance %d %%%s" % [cfg["name"], cfg["keeper"], lots_n, int(cfg["capacity"]), int(n["trust"]), " · suspendu" if n["suspended"] else ""], 13, Style.ACCENT, 300))
	if not any and int(st["act"]) >= 2:
		phone_body.add_child(Style.wrap_label("Nourrices possibles : Café des Quais (République) et Le Fumoir (Sainte-Anne).", 12, Style.DIM, 300))


func _offers_view(st: Dictionary) -> void:
	phone_body.add_child(Style.label("Demandes du jour", 24, Style.TEXT))
	for id in st["demands"]:
		phone_body.add_child(_offer_card(id, st))


func _offer_card(id: String, st: Dictionary) -> Control:
	var o: Dictionary = offers[id]
	var dm: Dictionary = st["demands"][id]
	var chosen: bool = dm["state"] == "accepted"
	var done: bool = dm["state"] == "done"
	var other: bool = st["accepted"] != "" and not chosen
	var card := Style.panel(Style.BG_RAISED if not (done or other) else Color(0.1, 0.105, 0.12), Style.ACCENT if chosen else Style.BORDER, 12, Vector2(10, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var pt := _portrait(id, 64)
	pt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pt)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(Style.label(o["name"], 18, Style.TEXT))
	v.add_child(Style.wrap_label(o["ask"], 14, Style.DIM, 190))
	v.add_child(Style.label("%d unités · %s" % [dm["qty"], Campaign.fmt(int(dm["qty"]) * int(dm["unit"]))], 17, Style.ACCENT))
	if chosen:
		v.add_child(Style.label("Acceptée : rejoins-le", 15, Style.ACCENT))
		var bc := Button.new()
		bc.text = "Annuler la demande"
		bc.focus_mode = Control.FOCUS_NONE
		bc.pressed.connect(func(): offer_cancelled.emit(id))
		v.add_child(bc)
	elif dm["state"] == "interrupted":
		v.add_child(Style.label("Interrompue par la police", 15, Style.ACCENT))
	elif done:
		v.add_child(Style.label("Réglée aujourd'hui", 15, Style.FAINT))
	elif other:
		v.add_child(Style.label("Une seule à la fois", 15, Style.FAINT))
	else:
		var b := Button.new()
		b.text = "Accepter"
		b.theme_type_variation = "AccentButton"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): offer_accepted.emit(id))
		v.add_child(b)
	h.add_child(v)
	card.add_child(h)
	return card


func _messages_view(st: Dictionary) -> void:
	phone_body.add_child(Style.label("Messages", 24, Style.TEXT))
	var notifs: Array = st["notifs"]
	var shown := 0
	for i in range(notifs.size() - 1, -1, -1):
		if shown >= 8:
			break
		shown += 1
		var n: Dictionary = notifs[i]
		var is_open: bool = bool(n["read"]) or _opened.has(n["id"])
		var waiting: bool = not n.get("choices", []).is_empty() and not n.get("answered", true)
		var card := Style.panel(Style.BG_RAISED, Style.BORDER if (n["read"] and not waiting) else Style.ACCENT, 12, Vector2(10, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		v.add_child(Style.label(("● " if not n["read"] else "") + str(n["from"]), 16, Style.ACCENT if not n["read"] else Style.TEXT))
		if is_open:
			v.add_child(Style.wrap_label(str(n["text"]), 14, Style.TEXT, 290))
			shown_message = str(n["text"])
			if waiting:
				var nid0: String = n["id"]
				for ci in range(n["choices"].size()):
					var cb := Button.new()
					cb.text = str(n["choices"][ci]["label"])
					cb.focus_mode = Control.FOCUS_NONE
					var idx := ci
					cb.pressed.connect(func(): notif_choice.emit(nid0, idx))
					v.add_child(cb)
		else:
			v.add_child(Style.label("Nouveau message", 13, Style.DIM))
			var b := Button.new()
			b.text = "Ouvrir"
			b.focus_mode = Control.FOCUS_NONE
			var nid: String = n["id"]
			b.pressed.connect(func():
				_opened[nid] = true
				notif_opened.emit(nid))
			v.add_child(b)
		card.add_child(v)
		phone_body.add_child(card)
	var call := Button.new()
	call.text = "Appeler Yanis, ton meilleur ami" if st["can_call"] else "Yanis : déjà appelé aujourd'hui"
	call.disabled = not st["can_call"]
	call.focus_mode = Control.FOCUS_NONE
	call.pressed.connect(func(): call_requested.emit())
	phone_body.add_child(call)


func _bank_view(st: Dictionary) -> void:
	phone_body.add_child(Style.label("Banque", 24, Style.TEXT))
	var card := Style.panel(Style.BG_RAISED, Style.BORDER, 12, Vector2(12, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(Style.label("Solde disponible", 13, Style.DIM))
	v.add_child(Style.label(Campaign.fmt(int(st["money"])), 30, Style.TEXT))
	v.add_child(Style.label("Loyer à prélever : %s" % Campaign.fmt(int(st["rent_total"])), 15, Style.TEXT))
	v.add_child(Style.label("Fin du jour %d (dans %d j)" % [st["rent_due_day"], int(st["days_left"]) + 1], 15, Style.DIM))
	var goal := int(st["goal"])
	v.add_child(Style.label("Il manque : %s" % Campaign.fmt(goal) if goal > 0 else "Loyer couvert", 17, Style.ACCENT))
	if str(st["rent_status"]) == "late":
		v.add_child(Style.label("En retard : frais de 40 € inclus", 14, Style.ACCENT))
	if int(st["yanis_debt"]) > 0:
		v.add_child(Style.label("Dette envers Yanis : %s" % Campaign.fmt(int(st["yanis_debt"])), 14, Style.DIM))
	card.add_child(v)
	phone_body.add_child(card)
	phone_body.add_child(Style.wrap_label("Objectif de fond : %s pour partir plein Sud." % Campaign.fmt(Campaign.B.GOAL_MONEY), 14, Style.DIM, 300))
	if int(st["act"]) >= 3:
		phone_body.add_child(Style.label("Achats", 16, Style.ACCENT))
		var bc := Button.new()
		bc.text = "Voiture achetée ✓" if st["car"] else "Acheter une voiture (%s)" % Campaign.fmt(int(st["car_price"]))
		bc.disabled = not st["can_buy_car"]
		bc.focus_mode = Control.FOCUS_NONE
		bc.pressed.connect(func(): purchase_requested.emit("car"))
		phone_body.add_child(bc)
		var bp := Button.new()
		bp.text = "Téléphone chiffré acheté ✓" if st["crypto"] else "Acheter un téléphone chiffré (%s)" % Campaign.fmt(int(st["phone_price"]))
		bp.disabled = not st["can_buy_phone"]
		bp.focus_mode = Control.FOCUS_NONE
		bp.pressed.connect(func(): purchase_requested.emit("phone"))
		phone_body.add_child(bp)


# ---------- Bilan ----------

func _build_bilan() -> void:
	bilan = ColorRect.new()
	bilan.color = Color(0.03, 0.035, 0.05, 0.93)
	bilan.theme = Style.theme()
	add_child(bilan)
	bilan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bilan.mouse_filter = Control.MOUSE_FILTER_STOP
	bilan.visible = false
	var center := CenterContainer.new()
	bilan.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.custom_minimum_size = Vector2(620, 0)
	center.add_child(box)
	var head := Style.label("Bilan de la soirée", 36, Style.ACCENT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	bilan_title = Style.label("", 26, Style.TEXT)
	bilan_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(bilan_title)
	bilan_text = Style.wrap_label("", 18, Style.DIM, 620)
	bilan_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(bilan_text)
	bilan_lines = Style.wrap_label("", 18, Style.TEXT, 620)
	bilan_lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(bilan_lines)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	var again := Button.new()
	again.text = "Rejouer"
	again.theme_type_variation = "AccentButton"
	again.custom_minimum_size = Vector2(220, 48)
	again.pressed.connect(func(): replay_requested.emit())
	btns.add_child(again)
	var menu := Button.new()
	menu.text = "Menu principal"
	menu.custom_minimum_size = Vector2(220, 48)
	menu.pressed.connect(func(): menu_requested.emit())
	btns.add_child(menu)
	box.add_child(btns)
	bilan.set_meta("again", again)


func show_bilan(data: Dictionary) -> void:
	bilan_title.text = data["title"]
	bilan_text.text = data["text"]
	bilan_lines.text = "\n".join(data["lines"])
	_ended = true
	hud_root.visible = false
	phone.visible = false
	bilan.visible = true
	(bilan.get_meta("again") as Button).grab_focus()
