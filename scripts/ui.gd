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
const MapViewScript := preload("res://scripts/map_view.gd")
const MinimapScript := preload("res://scripts/minimap.gd")
signal map_follow(id: String)
signal map_unfollow
signal map_full_closed
signal ingredient_bought(id: String)
signal map_requested(zone: String)
signal dialog_choice(idx: int)
signal purchase_requested(id: String)
signal card_choice(idx: int)
signal replay_requested
signal menu_requested
signal stash_moved(from_bag: bool, index: int, whole: bool)   # armoire du studio : déplacer une pile (ou une unité)
signal stash_closed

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
var _name_label: Label
var _pursuit_label: Label
var target_name := ""
var pursuit_state := "none"
var _prompt_key: Label
var _prompt_text: Label
var _item_label: Label
var _needs_label: Label
var hotbar_slots: Array = []
var _slots: Array = []
var _selected := 0
var _notice_panel: PanelContainer
var _notice_key: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _fps_panel: PanelContainer
var _save_panel: PanelContainer
var _game: Node
var _map_panel: PanelContainer
var _map_view: Control
var _map_zone_label: Label
var _map_hint_label: Label
var _map_keys: HBoxContainer
var _map_hint_t := 0.0
var map_full: Control
var _map_big: Control
var _map_net: Control
var _map_list: VBoxContainer
var _map_title: Label
var _map_detail: Label
var _map_guide: Label
var _map_follow_btn: Button
var _map_unfollow_btn: Button
var _map_data := {}
var _save_time := 0.0
var _hearts: Control
var _bar_panel: Control
var _stam_root: Control
var _stam_wrap: Control
var _stam_fill: ColorRect
var _stam_fade := 0.0
var _player: Node
var _clock_panel: PanelContainer
var _clock_label: Label
var _zone_label: Label
var _day_label: Label
var _obj_panel: PanelContainer
var _goal_cap: Label
var _goal_track: ColorRect
var _goal_fill: ColorRect
var _debt_row: HBoxContainer
var _debt_track: ColorRect
var _debt_fill: ColorRect
var _pursuit_panel: PanelContainer
var _pursuit_icon: Label
var _pursuit_hint: Label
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
var _goal_target := 1000000      # montant visé par la barre d'objectif (départ, puis million)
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
	_build_stash()
	_build_card()
	_build_fitting()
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
	Pad.device_changed.connect(func(_k): _on_bindings_changed(); pad_focus_pass())


func bind(game: Node) -> void:
	_player = game.player
	set_game(game)
	map_follow.connect(game.map_follow)
	map_unfollow.connect(game.map_unfollow)
	map_full_closed.connect(game.close_map_full)
	game.state_changed.connect(refresh)
	game.money_changed.connect(_on_money_changed)
	game.message_received.connect(notify_message)
	game.interaction_changed.connect(set_interaction)
	game.target_name_changed.connect(set_target_name)
	game.pursuit_changed.connect(set_pursuit)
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


func _cut_panel(tl: int, tr: int, br: int, bl: int, filet := "", filet_color := Style.ACCENT, pad := Vector2(12, 8)) -> PanelContainer:
	# panneau de HUD à coins coupés (tailles mises à l'échelle du HUD), filet de 3 px à gauche ou à droite
	var p := PanelContainer.new()
	var s := Style.cut_box(Style.BG_PANEL, _s(tl), _s(tr), _s(br), _s(bl), Vector2(_s(pad.x), _s(pad.y)))
	if filet == "left":
		s.border_width_left = Style.FILET
		s.border_color = filet_color
		s.content_margin_left += Style.FILET
	elif filet == "right":
		s.border_width_right = Style.FILET
		s.border_color = filet_color
		s.content_margin_right += Style.FILET
	p.add_theme_stylebox_override("panel", s)
	return p


func _set_filet_color(p: PanelContainer, c: Color) -> void:
	var s := p.get_theme_stylebox("panel") as StyleBoxFlat
	if s != null:
		s.border_color = c


func _hud_panel(_accent_left := false) -> PanelContainer:
	# niveaux 1 et 2 : panneau à 92 %, bordure 1 px, ombre
	return Style.panel(Style.BG_PANEL, Style.BORDER, Style.R_MD, Vector2(_s(Style.SP_24), _s(Style.SP_12)))


func _bare_panel() -> PanelContainer:
	# niveau 3 : sans panneau, texte détouré
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	return p


func _keycap(text: String) -> PanelContainer:
	var k := Style.keycap(text, _s(Style.FS_SMALL))
	(k.get_child(0) as Label).custom_minimum_size = Vector2(_s(14), 0)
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

	# carte (haut gauche, au-dessus de l'objectif) : plan du quartier, position, repère suivi
	_map_panel = _cut_panel(0, 12, 0, 12, "left", Style.LINE_A, Vector2(10, 8))
	var mpv := VBoxContainer.new()
	mpv.add_theme_constant_override("separation", _s(4))
	var mph := HBoxContainer.new()
	mph.add_theme_constant_override("separation", _s(6))
	mph.add_child(Style.icon("map", _s(16), Style.LINE_A))
	_map_zone_label = Style.bold("", _s(Style.FS_SMALL), Style.TEXT)
	_map_zone_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mph.add_child(_map_zone_label)
	_map_keys = HBoxContainer.new()
	_map_keys.add_theme_constant_override("separation", _s(4))
	mph.add_child(_map_keys)
	mpv.add_child(mph)
	_map_view = MinimapScript.new()
	_map_view.game = _game
	_map_view.custom_minimum_size = Vector2(_s(300), _s(160))
	mpv.add_child(_map_view)
	_map_hint_label = Style.wrap_label("", _s(Style.FS_CAPTION), Style.TEXT_2, _s(300))
	mpv.add_child(_map_hint_label)
	_map_panel.add_child(mpv)
	hud_root.add_child(_map_panel)
	_anchor(_map_panel, 0, 0, m, m, end, end)
	_fill_map_keys()

	# objectif du jour (haut gauche) : filet sodium, coins coupés en haut à droite et en bas à gauche
	var obj := _cut_panel(0, 12, 0, 12, "left", Style.ACCENT, Vector2(16, 14))
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", _s(6))
	var oc := HBoxContainer.new()
	oc.add_theme_constant_override("separation", _s(6))
	oc.add_child(Style.icon("chevrons-right", _s(16), Style.ACCENT))
	oc.add_child(Style.caption("Objectif du jour"))
	ov.add_child(oc)
	_obj_label = Style.wrap_label("", _s(26), Style.TEXT, _s(330))
	_obj_label.add_theme_font_override("font", Style.signage_font())
	ov.add_child(_obj_label)
	var sep := ColorRect.new()
	sep.color = Style.BORDER
	sep.custom_minimum_size = Vector2(0, 1)
	ov.add_child(sep)
	var gr := HBoxContainer.new()
	_goal_cap = Style.caption("Départ")
	_goal_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gr.add_child(_goal_cap)
	_goal_label = Style.mono("", _s(Style.FS_CAPTION), Style.TEXT_2)
	gr.add_child(_goal_label)
	ov.add_child(gr)
	_goal_track = ColorRect.new()
	_goal_track.color = Style.BG_SUNKEN
	_goal_track.custom_minimum_size = Vector2(0, _s(4))
	_goal_fill = ColorRect.new()
	_goal_fill.color = Style.ACCENT
	_goal_track.add_child(_goal_fill)
	_goal_fill.anchor_bottom = 1.0
	ov.add_child(_goal_track)
	obj.add_child(ov)
	obj.custom_minimum_size = Vector2(_s(344), 0)
	hud_root.add_child(obj)
	_obj_panel = obj
	_anchor(obj, 0, 0, m, m, end, end)

	# solde (haut droite) : filet à droite (sodium, rouge sous zéro), coins coupés en haut à gauche et en bas à droite
	_money_panel = _cut_panel(12, 0, 12, 0, "right", Style.ACCENT, Vector2(16, 10))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", _s(2))
	var mt := HBoxContainer.new()
	mt.add_theme_constant_override("separation", _s(8))
	_gain_label = Style.mono("", _s(Style.FS_CAPTION), Style.ACCENT)
	_gain_label.modulate.a = 0.0
	mt.add_child(_gain_label)
	var msp := Control.new()
	msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mt.add_child(msp)
	mt.add_child(Style.caption("Solde"))
	mv.add_child(mt)
	_money_label = Style.title("", _s(44), Style.ACCENT)
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mv.add_child(_money_label)
	_debt_row = HBoxContainer.new()
	_debt_row.add_theme_constant_override("separation", _s(6))
	_debt_row.add_child(Style.icon("alert", _s(16), Style.ALERT))
	_debt_row.add_child(Style.label("Découvert", _s(Style.FS_CAPTION), Style.ALERT))
	_debt_track = ColorRect.new()
	_debt_track.color = Style.BG_SUNKEN
	_debt_track.custom_minimum_size = Vector2(_s(60), _s(4))
	_debt_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_debt_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_debt_fill = ColorRect.new()
	_debt_fill.color = Style.ALERT
	_debt_track.add_child(_debt_fill)
	_debt_fill.anchor_bottom = 1.0
	_debt_row.add_child(_debt_track)
	_debt_row.add_child(Style.mono("−200", _s(Style.FS_CAPTION), Style.TEXT_2))
	mv.add_child(_debt_row)
	_money_panel.add_child(mv)
	_money_panel.custom_minimum_size = Vector2(_s(260), 0)
	hud_root.add_child(_money_panel)
	_anchor(_money_panel, 1, 0, -m, m, begin, end)

	# message reçu (sous le solde)
	_notice_panel = _cut_panel(0, 0, 8, 0, "", Style.ACCENT, Vector2(12, 10))
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", _s(10))
	var av := Style.icon("message", _s(22), Style.ACCENT)
	nh.add_child(av)
	nh.add_child(Style.bold("Nouveau message", _s(Style.FS_BODY), Style.TEXT))
	var nk := _keycap("")
	_notice_key = nk.get_child(0)
	nh.add_child(nk)
	nh.add_child(Style.label("pour ouvrir le téléphone", _s(Style.FS_SMALL), Style.TEXT_2))
	_notice_panel.add_child(nh)
	hud_root.add_child(_notice_panel)
	_anchor(_notice_panel, 1, 0, -m, m + _s(112), begin, end)

	# viseur (centre) : point clair avec contour noir
	_crosshair = Panel.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Style.TEXT
	cs.border_color = Color(0, 0, 0, 0.65)
	cs.set_border_width_all(2)
	_crosshair.add_theme_stylebox_override("panel", cs)
	_crosshair.custom_minimum_size = Vector2(_s(6), _s(6))
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_crosshair)
	_anchor(_crosshair, 0.5, 0.5, -_s(3), -_s(3), end, end)
	_crosshair.size = Vector2(_s(6), _s(6))

	# prénom du personnage visé (au-dessus du viseur, même cible que l'invite d'interaction)
	_name_label = Style.title("", _s(Style.FS_BODY), Style.TEXT)
	_name_label.add_theme_font_override("font", Style.signage_font())
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_name_label.add_theme_constant_override("outline_size", _s(5))
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_name_label)
	_anchor(_name_label, 0.5, 0.5, 0, -_s(52), both, begin)
	_name_label.text = target_name.to_upper()

	# indication d'interaction (sous le viseur) : touche + action, coin coupé en bas à droite
	_prompt_panel = _cut_panel(0, 0, 6, 0, "", Style.ACCENT, Vector2(6, 5))
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", _s(8))
	var pk := _keycap("")
	_prompt_key = pk.get_child(0)
	ph.add_child(pk)
	_prompt_text = Style.label("", _s(Style.FS_LEAD - 4), Style.TEXT)
	ph.add_child(_prompt_text)
	_prompt_panel.add_child(ph)
	hud_root.add_child(_prompt_panel)
	_anchor(_prompt_panel, 0.5, 0.5, 0, _s(34), both, end)

	# horloge (haut centre) : quartier (pastille de ligne), jour, heure ; coin coupé en bas à droite
	_clock_panel = _cut_panel(0, 0, 8, 0, "", Style.ACCENT, Vector2(0, 0))
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 0)
	var zone_box := HBoxContainer.new()
	zone_box.add_theme_constant_override("separation", _s(8))
	var zm := MarginContainer.new()
	zm.add_theme_constant_override("margin_left", _s(8))
	zm.add_theme_constant_override("margin_right", _s(12))
	zm.add_theme_constant_override("margin_top", _s(6))
	zm.add_theme_constant_override("margin_bottom", _s(6))
	zone_box.add_child(Style.line_badge("a", Style.LINE_A, _s(24)))
	_zone_label = Style.title("", _s(22), Style.TEXT)
	zone_box.add_child(_zone_label)
	zm.add_child(zone_box)
	ch.add_child(zm)
	var zsep := ColorRect.new()
	zsep.color = Style.BORDER
	zsep.custom_minimum_size = Vector2(1, 0)
	ch.add_child(zsep)
	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", _s(12))
	dm.add_theme_constant_override("margin_right", _s(4))
	_day_label = Style.mono("", _s(Style.FS_CAPTION), Style.TEXT_2)
	_day_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dm.add_child(_day_label)
	ch.add_child(dm)
	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", _s(4))
	tm.add_theme_constant_override("margin_right", _s(14))
	_clock_label = Style.mono("", _s(22), Style.TEXT)
	_clock_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tm.add_child(_clock_label)
	ch.add_child(tm)
	_clock_panel.add_child(ch)
	hud_root.add_child(_clock_panel)
	_anchor(_clock_panel, 0.5, 0, 0, m, both, end)

	# état de poursuite policière (sous l'horloge) : « POURSUIVI » (rouge, parallélogramme) ou « RECHERCHÉ » (orange, hachuré, œil)
	_pursuit_panel = PanelContainer.new()
	_pursuit_panel.visible = false
	var phh := HBoxContainer.new()
	phh.add_theme_constant_override("separation", _s(10))
	_pursuit_icon = Style.icon("urgent", _s(22), Color("#1A0B09"))
	phh.add_child(_pursuit_icon)
	_pursuit_label = Style.title("", _s(22), Color("#1A0B09"))
	phh.add_child(_pursuit_label)
	_pursuit_hint = Style.mono("", _s(Style.FS_CAPTION), Color("#1A0B09"))
	phh.add_child(_pursuit_hint)
	_pursuit_panel.add_child(phh)
	hud_root.add_child(_pursuit_panel)
	_anchor(_pursuit_panel, 0.5, 0, 0, m + _s(46), both, end)
	set_pursuit(pursuit_state)

	# bas centre : cœurs à gauche, endurance à droite (visible seulement quand elle n'est pas pleine), puis les 9 cases d'objets
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", _s(6))
	bv.custom_minimum_size = Vector2(_s(498), 0)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", _s(8))
	_hearts = HeartsScript.new()
	_hearts.px = _s(20)
	_hearts.value = _health
	top.add_child(_hearts)
	_item_label = Style.outline(Style.label("", _s(Style.FS_SMALL), Style.TEXT_2))
	_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_item_label)
	_bar_panel = bar
	_stam_root = Control.new()
	_stam_root.modulate.a = 0.0
	_stam_root.custom_minimum_size = Vector2(_s(150), _s(6))
	_stam_root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st_track := ColorRect.new()
	st_track.color = Color(Style.BG_SUNKEN, 0.85)
	st_track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stam_root.add_child(st_track)
	_stam_fill = ColorRect.new()
	_stam_fill.color = Style.STAMINA
	_stam_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stam_fill.anchor_right = 1.0
	_stam_root.add_child(_stam_fill)
	var st_wrap := HBoxContainer.new()
	st_wrap.add_theme_constant_override("separation", _s(6))
	st_wrap.modulate.a = 0.0
	st_wrap.add_child(Style.icon("run", _s(18), Style.TEXT))
	st_wrap.add_child(_stam_root)
	_stam_wrap = st_wrap
	top.add_child(st_wrap)
	_needs_label = Style.outline(Style.label("", _s(Style.FS_SMALL), Style.TEXT_2))
	_needs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_needs_label)
	bv.add_child(top)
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
	_toast_panel = _bare_panel()
	# annonces et sous-titres : voile sombre léger derrière le texte, lisible sur un mur clair ou le ciel
	var veil := StyleBoxFlat.new()
	veil.bg_color = Color(0.04, 0.05, 0.07, 0.55)
	veil.set_corner_radius_all(6)
	veil.content_margin_left = _s(14)
	veil.content_margin_right = _s(14)
	veil.content_margin_top = _s(6)
	veil.content_margin_bottom = _s(6)
	_toast_panel.add_theme_stylebox_override("panel", veil)
	_toast_label = Style.outline(Style.wrap_label("", _s(Style.FS_BODY), Style.TEXT, _s(560)))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)
	hud_root.add_child(_toast_panel)
	_anchor(_toast_panel, 0.5, 1, 0, -(m + _s(150)), both, begin)

	# statistiques de rendu (bas gauche)
	_fps_panel = _bare_panel()
	_fps_label = Style.outline(Style.mono("", _s(Style.FS_CAPTION), Style.TEXT))
	_fps_panel.add_child(_fps_label)
	hud_root.add_child(_fps_panel)
	_anchor(_fps_panel, 0, 1, m, -m, end, begin)

	# « Partie sauvegardée » (bas droite, discret)
	_save_panel = _bare_panel()
	var sv := HBoxContainer.new()
	sv.add_theme_constant_override("separation", _s(6))
	sv.add_child(Style.outline(Style.icon("save", _s(Style.FS_SMALL), Style.TEXT_2)))
	sv.add_child(Style.outline(Style.label("Partie sauvegardée", _s(Style.FS_SMALL), Style.TEXT_2)))
	_save_panel.add_child(sv)
	hud_root.add_child(_save_panel)
	_anchor(_save_panel, 1, 1, -m, -m, begin, begin)
	_save_panel.visible = _save_time > 0.0

	_refresh_hud_values()


func _make_slot(i: int) -> Control:
	var sz := _s(50)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(sz, sz)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var num := Style.mono(str(i + 1), _s(Style.FS_CAPTION), Style.TEXT_3)
	num.position = Vector2(_s(5), _s(1))
	p.add_child(num)
	var icon := Style.label("", _s(26), Style.TEXT)
	icon.name = "Icon"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.size = Vector2(sz, sz)
	p.add_child(icon)
	var img := TextureRect.new()             # image de l'objet (rendue depuis son modèle 3D) ; la lettre reste en secours
	img.name = "Img"
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.position = Vector2(_s(8), _s(7))
	img.size = Vector2(sz - _s(13), sz - _s(13))      # en retrait : le numéro de la case reste lisible
	p.add_child(img)
	var qty := Style.outline(Style.mono("", _s(Style.FS_CAPTION), Style.TEXT), 3)
	qty.name = "Qty"
	qty.position = Vector2(sz - _s(26), sz - _s(24))
	qty.size = Vector2(_s(22), _s(20))
	qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(qty)
	return p


const ICON_DIR := "res://assets/ui/icones"
var _icons := {}


func item_icon(id: String) -> Texture2D:
	# Icône de l'objet (générée par --autotest=icones depuis le modèle 3D), ou null si elle manque.
	if not _icons.has(id):
		var path := "%s/%s.png" % [ICON_DIR, id]
		_icons[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _icons[id]


func _update_hotbar() -> void:
	if hotbar_slots.is_empty():
		return
	var defs: Dictionary = Inventory.defs()
	for i in range(hotbar_slots.size()):
		var p: Panel = hotbar_slots[i]
		var sel: bool = i == _selected
		var e: Dictionary = _slots[i] if i < _slots.size() else {}
		var cell := Style.cut_box(Style.BG_PANEL, 0, _s(8), 0, _s(8), Vector2(0, 0))
		cell.border_color = Style.ACCENT if sel else Style.BORDER
		cell.set_border_width_all(3 if sel else 1)
		p.add_theme_stylebox_override("panel", cell)
		var icon: Label = p.get_node("Icon")
		var img: TextureRect = p.get_node("Img")
		var qty: Label = p.get_node("Qty")
		if e.is_empty():
			icon.text = ""
			img.texture = null
			qty.text = ""
		else:
			var d: Dictionary = defs[e["id"]]
			img.texture = item_icon(str(e["id"]))
			icon.text = "" if img.texture != null else d["letter"]
			icon.add_theme_color_override("font_color", d["color"])
			qty.text = "×%d" % e["qty"] if int(e["qty"]) > 1 else ""
	var cur: Dictionary = _slots[_selected] if _selected < _slots.size() else {}
	_item_label.text = "" if cur.is_empty() else str(defs[cur["id"]]["name"])


func set_needs(faim: float, fatigue: float) -> void:
	# Deux jauges de cinq pastilles sous les cœurs ; elles rougissent quand elles sont presque vides.
	if _needs_label == null:
		return
	var f := clampi(int(ceil(faim / 20.0)), 0, 5)
	var r := clampi(int(ceil(fatigue / 20.0)), 0, 5)
	_needs_label.text = "Faim %s%s    Fatigue %s%s" % ["●".repeat(f), "○".repeat(5 - f), "●".repeat(r), "○".repeat(5 - r)]
	_needs_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4) if minf(faim, fatigue) < 20.0 else Style.TEXT_2)


func _on_health(v: float) -> void:
	_health = v
	if _hearts != null:
		_hearts.set_value(v)


func set_clock(day: int, minutes: float) -> void:
	var m := int(minutes) % 1440
	_clock_text = "%02d:%02d" % [m / 60, m % 60]
	_day_text = "Jour %d" % day
	if _clock_label != null:
		_clock_label.text = _clock_text
		_day_label.text = _day_text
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
	_clock_label.text = _clock_text
	_day_label.text = _day_text
	_zone_label.text = _zone_name.to_upper()
	_hearts.set_value(_health)
	_obj_label.text = _objective.to_upper() if _objective.length() <= 56 else _objective
	var gp := _goal_text.split(" : ")
	_goal_cap.text = gp[0].to_upper() if gp.size() > 1 else "DÉPART"
	_goal_label.text = gp[1] if gp.size() > 1 else _goal_text
	_paint_money()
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
	hud_root.visible = not _pause_open and not _ended and not _cine and not (fitting_panel != null and fitting_panel.visible) 		and not (stash_panel != null and stash_panel.visible)      # armoire : le sac est dans le panneau, le HUD s'efface
	_money_panel.visible = not _phone_open
	_notice_panel.visible = _notice_time > 0.0 and not _phone_open
	_toast_panel.visible = _toast_text != "" and not _phone_open
	_prompt_panel.visible = _prompt_action_text != "" and not _phone_open
	_crosshair.visible = GameSettings.crosshair and not _phone_open
	if _name_label != null:
		_name_label.visible = target_name != "" and not _phone_open
	_fps_panel.visible = GameSettings.show_fps
	if _save_panel != null:
		_save_panel.visible = _save_time > 0.0 and not _phone_open
	if _map_panel != null:
		_map_panel.visible = GameSettings.map_on and _game != null and _game.minimap_ready() and not _map_blocked()
		_place_objective()
	if _bar_panel != null:
		_bar_panel.visible = not ((dialog_panel != null and dialog_panel.visible) or (phone != null and phone.visible) or (fitting_panel != null and fitting_panel.visible))


func _on_ui_changed() -> void:
	_build_hud()


func _on_bindings_changed() -> void:
	if hud_root == null:
		return
	_notice_key.text = GameSettings.key_text("toggle_phone")
	_fill_map_keys()
	_update_prompt_labels()
	if not _last_state.is_empty():
		refresh(_last_state)


func _update_fps() -> void:
	var fps := Engine.get_frames_per_second()
	var ms := 1000.0 / maxf(1.0, float(fps))
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_fps_label.text = "%d FPS  ·  %.1f ms
%d appels de rendu" % [fps, ms, calls]


func fps_text() -> String:
	return _fps_label.text


func _update_stamina(delta: float) -> void:
	if _player == null or _stam_root == null or not is_instance_valid(_stam_root):
		return
	var v: float = _player.stamina
	var show: bool = v < 0.995 or _player.sprinting
	_stam_fade = move_toward(_stam_fade, 1.0 if show else 0.0, delta * (6.0 if show else 2.5))
	_stam_root.modulate.a = _stam_fade
	_stam_wrap.modulate.a = _stam_fade
	_stam_fill.anchor_right = clampf(v, 0.0, 1.0)
	_stam_fill.offset_right = 0.0
	_stam_fill.color = Style.STAMINA_OUT if _player.exhausted else Style.STAMINA


func _process(delta: float) -> void:
	_update_stamina(delta)
	_update_map_hud(delta)
	_fps_timer -= delta
	if _fps_timer <= 0.0 and _fps_label != null:
		_fps_timer = 0.25
		_update_fps()
	if _save_time > 0.0:
		_save_time -= delta
		if _save_time <= 0.0:
			_apply_visibility()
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


func _fill_map_keys() -> void:
	if _map_keys == null:
		return
	for c in _map_keys.get_children():
		_map_keys.remove_child(c)
		c.queue_free()
	_map_keys.add_child(_keycap(GameSettings.key_text("toggle_map")))
	_map_keys.add_child(_keycap(GameSettings.key_text("map_full")))
	_map_keys.add_child(Style.label("agrandir", _s(Style.FS_CAPTION), Style.TEXT_3))


func minimap_visible() -> bool:
	return _map_panel != null and _map_panel.is_visible_in_tree()


func _map_blocked() -> bool:
	# la minicarte s'efface derrière le téléphone, le métro, la carte agrandie et la cabine ; elle reste pendant un dialogue
	return (phone != null and phone.visible) or (metro_panel != null and metro_panel.visible) or (map_full != null and map_full.visible) \
		or (fitting_panel != null and fitting_panel.visible) or (card_root != null and card_root.visible)


func _update_map_hud(delta: float) -> void:
	if _map_panel == null or _game == null:
		return
	_map_hint_t -= delta
	if _map_hint_t > 0.0:
		return
	_map_hint_t = 0.25
	_map_zone_label.text = _zone_name.to_upper() if _zone_name != "" else ""
	var g: String = _game.map_guidance()
	if g != _map_hint_label.text or _map_hint_label.visible != (g != ""):
		_map_hint_label.text = g
		_map_hint_label.visible = g != ""
		_map_panel.reset_size()
		_place_objective.call_deferred()


func _place_objective() -> void:
	# l'objectif du jour se range sous la carte quand elle est affichée
	if _obj_panel == null:
		return
	var y := Style.MARGIN
	if _map_panel != null and _map_panel.visible:
		y += int(_map_panel.get_combined_minimum_size().y) + _s(8)
	_obj_panel.offset_top = y
	_obj_panel.offset_bottom = y


func set_game(game: Node) -> void:
	_game = game
	if _map_view != null:
		_map_view.game = game


func show_map_full(d: Dictionary) -> void:
	# Carte agrandie : plan du quartier (noms des lieux), réseau (quartiers grisés), lieux découverts, suivi, itinéraire.
	_map_data = d
	if map_full == null:
		_build_map_full()
	_map_big.game = _game
	_map_title.text = "Carte · %s" % str(d.get("zone_name", ""))
	_map_net.here = str(d.get("here", ""))
	_map_net.discovered = d.get("discovered", [])
	_map_net.route = d.get("route", [])
	_map_net.highlight = str(d.get("highlight", ""))
	_map_net.marks = d.get("marks", {})
	_map_net.heat = d.get("heat", {})
	_map_net.queue_redraw()
	for c in _map_list.get_children():
		_map_list.remove_child(c)
		c.queue_free()
	var target := str(d.get("target", ""))
	var focus_b: Button = null
	for p in d.get("pois", []):
		var b := Button.new()
		var tag := "  · suivi" if p["id"] == target else ""
		b.text = "%s — %s%s" % [p["zone_name"], p["name"], tag]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		var pid: String = p["id"]
		b.pressed.connect(func(): _select_map_poi(pid))
		b.focus_entered.connect(func(): _select_map_poi(pid, false))
		_map_list.add_child(b)
		if pid == str(d.get("selected", "")):
			focus_b = b
	_select_map_poi(str(d.get("selected", "")), false)
	_map_guide.text = str(d.get("guidance", ""))
	_map_unfollow_btn.visible = target != ""
	map_full.visible = true
	_phone_open = true
	_apply_visibility()
	if focus_b != null and Pad.pad_active():
		_set_focusable(map_full, true)
		focus_b.grab_focus.call_deferred()


func _select_map_poi(id: String, _from_click := true) -> void:
	if _map_big == null:
		return
	_map_big.selected = id
	var info: Dictionary = {}
	for p in _map_data.get("pois", []):
		if p["id"] == id:
			info = p
	if info.is_empty():
		_map_detail.text = "Choisis un lieu dans la liste ou sur le plan."
		_map_follow_btn.disabled = true
		_map_follow_btn.text = "Suivre ce lieu"
		return
	_map_detail.text = "%s\n%s\nQuartier : %s" % [info["name"], info["activity"], info["zone_name"]]
	_map_follow_btn.disabled = false
	_map_follow_btn.text = "Suivi en cours" if id == str(_map_data.get("target", "")) else "Suivre : %s" % info["name"]


func hide_map_full() -> void:
	if map_full != null:
		map_full.visible = false
	_phone_open = false
	_apply_visibility()


func map_full_visible() -> bool:
	return map_full != null and map_full.visible


func _build_map_full() -> void:
	map_full = Control.new()
	map_full.theme = Style.theme()
	add_child(map_full)
	map_full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_full.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	map_full.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Style.panel(Style.BG_PANEL, Style.BORDER, Style.R_MD, Vector2(0, 0))
	map_full.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, Style.SP_16)
	panel.add_child(mc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", Style.SP_8)
	mc.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", Style.SP_8)
	top.add_child(Style.icon("map", Style.FS_TITLE, Style.LINE_A))
	_map_title = Style.title("Carte", Style.FS_TITLE, Style.TEXT)
	_map_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_map_title)
	v.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", Style.SP_16)
	v.add_child(row)
	_map_big = MinimapScript.new()
	_map_big.big = true
	_map_big.game = _game
	_map_big.custom_minimum_size = Vector2(640, 440)
	_map_big.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_big.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var id: String = _map_big.poi_at(ev.position)
			if id != "":
				_select_map_poi(id))
	row.add_child(_map_big)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", Style.SP_8)
	side.custom_minimum_size = Vector2(380, 0)
	row.add_child(side)
	_map_net = MapViewScript.new()
	_map_net.min_size = Vector2(380, 170)
	_map_net.legend = false
	side.add_child(_map_net)
	side.add_child(Style.caption("Lieux découverts"))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(380, 104)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	side.add_child(sc)
	_map_list = VBoxContainer.new()
	_map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_list.add_theme_constant_override("separation", 2)
	sc.add_child(_map_list)
	_map_detail = Style.wrap_label("", Style.FS_SMALL, Style.TEXT, 380)
	side.add_child(_map_detail)
	_map_follow_btn = Button.new()
	_map_follow_btn.focus_mode = Control.FOCUS_NONE
	_map_follow_btn.pressed.connect(func():
		if _map_big.selected != "":
			map_follow.emit(_map_big.selected))
	side.add_child(_map_follow_btn)
	_map_unfollow_btn = Button.new()
	_map_unfollow_btn.text = "Ne plus suivre"
	_map_unfollow_btn.focus_mode = Control.FOCUS_NONE
	_map_unfollow_btn.pressed.connect(func(): map_unfollow.emit())
	side.add_child(_map_unfollow_btn)
	_map_guide = Style.wrap_label("", Style.FS_SMALL, Style.ACCENT, 1040)
	v.add_child(_map_guide)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", Style.SP_16)
	foot.add_child(Style.hint(GameSettings.key_text("map_full"), "fermer"))
	foot.add_child(Style.label("Clic ou sélection : choisir un lieu", Style.FS_SMALL, Style.TEXT_3))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	var close := Button.new()
	close.text = "Fermer la carte"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): map_full_closed.emit())
	foot.add_child(close)
	v.add_child(foot)


func show_saved(seconds := 2.5) -> void:
	_save_time = seconds
	_apply_visibility()


func save_indicator_visible() -> bool:
	return _save_panel != null and _save_panel.visible


# ---------- prénom et accords : « {prenom} », « {masculin|féminin} » ----------

var _fmt_re: RegEx


func fmt(t: String) -> String:
	if not "{" in t:
		return t
	var k := "h"
	var n := "Alex"
	if _game != null:
		k = str(_game.hero_kind)
		n = str(_game.hero_name)
	t = t.replace("{prenom}", n)
	if _fmt_re == null:
		_fmt_re = RegEx.new()
		_fmt_re.compile("[{]([^{}|]*)[|]([^{}|]*)[}]")
	var out := ""
	var last := 0
	for m in _fmt_re.search_all(t):
		out += t.substr(last, m.get_start() - last) + (m.get_string(2) if k == "f" else m.get_string(1))
		last = m.get_end()
	return out + t.substr(last)


func _fmt_tree(n: Node) -> void:
	if n is Label:
		(n as Label).text = fmt((n as Label).text)
	elif n is Button:
		(n as Button).text = fmt((n as Button).text)
	elif n is RichTextLabel:
		(n as RichTextLabel).text = fmt((n as RichTextLabel).text)
	for c in n.get_children():
		_fmt_tree(c)


func toast(text: String, seconds := 6.0) -> void:
	if _game != null and _game.has_method("say_line"):
		_game.say_line(text)            # « Nom : « … » » : la réplique est dite (avant la mise en forme : prénom, accords)
	text = fmt(text)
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


func set_pursuit(state: String) -> void:
	pursuit_state = state
	if _pursuit_label == null:
		return
	_pursuit_panel.visible = state != "none"
	if state == "chase":
		# POURSUIVI : parallélogramme rouge plein, picto « urgent », consigne
		_pursuit_panel.add_theme_stylebox_override("panel", Style.PolyBox.new(Style.ALERT, 10.0, true, Vector2(_s(14), _s(6))))
		_pursuit_label.text = "POURSUIVI"
		_pursuit_hint.text = "· sème-les"
		_pursuit_icon.text = Style.icon_char("urgent")
		for c in [_pursuit_label, _pursuit_icon, _pursuit_hint]:
			c.add_theme_color_override("font_color", Color("#1A0B09"))
	elif state == "search":
		# RECHERCHÉ : contour orange, fond hachuré, œil ; jamais la couleur seule
		var hb := Style.HatchBox.new(Style.BG_PANEL, 0, Vector2(_s(12), _s(5)), Color(Style.WARN, 0.2), Style.WARN)
		_pursuit_panel.add_theme_stylebox_override("panel", hb)
		_pursuit_label.text = "RECHERCHÉ"
		_pursuit_hint.text = ""
		_pursuit_icon.text = Style.icon_char("eye")
		for c in [_pursuit_label, _pursuit_icon]:
			c.add_theme_color_override("font_color", Style.WARN)


func set_target_name(n: String) -> void:
	target_name = n
	if _name_label != null:
		_name_label.text = n.to_upper()
		_name_label.visible = n != "" and not _phone_open


func _paint_money() -> void:
	# solde : sodium au positif, rouge sous zéro (avec la jauge de découvert) ; barre d'objectif proportionnelle (départ, puis million)
	var neg := _money < 0
	var col: Color = Style.ALERT if neg else Style.ACCENT
	_money_label.text = Campaign.fmt(_money)
	_money_label.add_theme_color_override("font_color", col)
	_set_filet_color(_money_panel, col)
	_debt_row.visible = neg
	_debt_fill.anchor_right = clampf(float(-_money) / 200.0, 0.0, 1.0)
	_goal_fill.color = col
	_goal_fill.anchor_right = maxf(clampf(float(_money) / float(maxi(_goal_target, 1)), 0.0, 1.0), 0.004)
	_goal_label.add_theme_color_override("font_color", Style.TEXT_2)


func _on_money_changed(total: int, delta: int) -> void:
	_money = total
	_paint_money()
	if delta == 0:
		return
	_gain_label.text = ("+%d €" % delta) if delta > 0 else ("−%d €" % -delta)
	_gain_label.add_theme_color_override("font_color", Style.ACCENT if delta > 0 else Style.ALERT)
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
	# coque de téléphone : bords arrondis, cadre #1E2229 de 9 px, écran sombre (maquette « 5a Quai »)
	phone = PanelContainer.new()
	var shell := StyleBoxFlat.new()
	shell.bg_color = Style.BG_SOLID
	shell.border_color = Color("#1E2229")
	shell.set_border_width_all(9)
	shell.set_corner_radius_all(44)
	shell.anti_aliasing = true
	shell.content_margin_left = 0
	shell.content_margin_right = 0
	shell.content_margin_top = 0
	shell.content_margin_bottom = 0
	phone.add_theme_stylebox_override("panel", shell)
	phone.theme = Style.theme()
	phone.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(phone)
	phone.anchor_left = 1
	phone.anchor_right = 1
	phone.anchor_top = 0.5
	phone.anchor_bottom = 0.5
	phone.offset_left = -420
	phone.offset_right = -Style.MARGIN
	phone.offset_top = -350
	phone.offset_bottom = 350
	phone_body = VBoxContainer.new()
	phone_body.add_theme_constant_override("separation", Style.SP_12)
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 16)
	mc.add_theme_constant_override("margin_right", 16)
	mc.add_theme_constant_override("margin_top", 12)
	mc.add_theme_constant_override("margin_bottom", 12)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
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
	_goal_target = int(st.get("goal_target", 1000000))
	_money = int(st["money"])
	_stock = int(st["stock"])
	if _obj_label != null:
		_refresh_hud_values()
	_build_phone_content(st)


func set_zone(zone_name: String) -> void:
	_zone_name = zone_name
	if _zone_label != null:
		_zone_label.text = _zone_name.to_upper()


func _build_metro() -> void:
	metro_panel = Style.panel(Style.BG_PANEL, Style.BORDER, Style.R_MD, Vector2(0, 0))
	metro_panel.theme = Style.theme()
	add_child(metro_panel)
	metro_panel.visible = false
	metro_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	metro_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	metro_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, Style.SP_24)
	metro_panel.add_child(mc)
	metro_box = VBoxContainer.new()
	metro_box.add_theme_constant_override("separation", 8)
	metro_box.custom_minimum_size = Vector2(460, 0)
	mc.add_child(metro_box)


# ---------- armoire du studio ----------

const STASH_CELL := 56
var stash_panel: PanelContainer
var stash_grid: GridContainer
var bag_grid: GridContainer
var stash_count: Label
var stash_note: Label


func _build_stash() -> void:
	# Armoire : 3 lignes de 9 cases, le sac (9 cases) en dessous.
	stash_panel = Style.panel(Style.BG_PANEL, Style.BORDER, Style.R_MD, Vector2(0, 0))
	stash_panel.theme = Style.theme()
	stash_panel.name = "Armoire"
	add_child(stash_panel)
	stash_panel.visible = false
	stash_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stash_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stash_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, Style.SP_24)
	stash_panel.add_child(mc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	mc.add_child(v)
	var head := HBoxContainer.new()
	head.add_child(Style.title("Armoire", Style.FS_TITLE, Style.TEXT))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	stash_count = Style.caption("", Style.TEXT_3)
	stash_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(stash_count)
	v.add_child(head)
	stash_note = Style.bold("", Style.FS_CAPTION, Style.ACCENT)       # « L'armoire est pleine. »… (le HUD est masqué)
	stash_note.visible = false
	v.add_child(stash_note)
	stash_grid = _stash_grid(false, 27)
	v.add_child(stash_grid)
	v.add_child(Style.bold("Sac", Style.FS_BODY, Style.TEXT))
	bag_grid = _stash_grid(true, Inventory.SIZE)
	v.add_child(bag_grid)
	v.add_child(Style.wrap_label("Clic, A ou Entrée : déplacer la pile · Clic droit ou X : une seule unité · Échap, B ou E : fermer", Style.FS_CAPTION, Style.TEXT_3, 9 * STASH_CELL + 8 * 6))
	var close := Button.new()
	close.text = "Fermer l'armoire"
	close.focus_mode = Control.FOCUS_ALL
	close.pressed.connect(func(): stash_closed.emit())
	v.add_child(close)


func _stash_grid(bag: bool, n: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 9
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for i in range(n):
		var b := Button.new()
		b.custom_minimum_size = Vector2(STASH_CELL, STASH_CELL)
		b.focus_mode = Control.FOCUS_ALL
		b.clip_contents = true
		var img := TextureRect.new()
		img.name = "Img"
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		img.offset_left = 6
		img.offset_top = 6
		img.offset_right = -6
		img.offset_bottom = -6
		b.add_child(img)
		var q := Style.outline(Style.mono("", Style.FS_CAPTION, Style.TEXT), 3)
		q.name = "Qty"
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		q.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		q.offset_left = -40
		q.offset_top = -22
		q.offset_right = -4
		q.offset_bottom = -2
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(q)
		var idx := i
		b.pressed.connect(func(): stash_moved.emit(bag, idx, true))
		b.gui_input.connect(func(ev: InputEvent):
			var one: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT) \
				or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_X) \
				or (ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_X)
			if one:
				stash_moved.emit(bag, idx, false)
				b.accept_event())
		g.add_child(b)
	return g


func _fill_stash_grid(g: GridContainer, slots: Array) -> void:
	var defs: Dictionary = Inventory.defs()
	for i in range(g.get_child_count()):
		var b := g.get_child(i) as Button
		var e: Dictionary = slots[i] if i < slots.size() else {}
		var img := b.get_node("Img") as TextureRect
		var q := b.get_node("Qty") as Label
		if e.is_empty():
			img.texture = null
			q.text = ""
			b.text = ""
			b.tooltip_text = ""
		else:
			var id := str(e["id"])
			img.texture = item_icon(id)
			b.text = "" if img.texture != null else str(defs[id]["letter"])
			q.text = "×%d" % int(e["qty"]) if int(e["qty"]) > 1 else ""
			b.tooltip_text = str(defs[id]["name"])


func show_stash(stash_slots: Array, bag_slots: Array) -> void:
	stash_notice("")
	refresh_stash(stash_slots, bag_slots)
	stash_panel.visible = true
	_phone_open = true
	_apply_visibility()
	var fo := get_viewport().gui_get_focus_owner()
	if fo == null or not stash_panel.is_ancestor_of(fo):
		(bag_grid.get_child(0) as Control).grab_focus()       # à la manette : une case est sélectionnée d'office


func refresh_stash(stash_slots: Array, bag_slots: Array) -> void:
	_fill_stash_grid(stash_grid, stash_slots)
	_fill_stash_grid(bag_grid, bag_slots)
	var used := 0
	for e in stash_slots:
		if not (e as Dictionary).is_empty():
			used += 1
	stash_count.text = "%d / %d cases" % [used, stash_slots.size()]


func stash_notice(text: String) -> void:
	stash_note.text = text
	stash_note.visible = text != ""


func hide_stash() -> void:
	stash_panel.visible = false
	_phone_open = false
	_apply_visibility()


func _build_dialog() -> void:
	_build_letterbox()
	dialog_panel = Style.panel(Style.BG_PANEL, Style.BORDER, Style.R_MD, Vector2(0, 0))
	dialog_panel.theme = Style.theme()
	add_child(dialog_panel)
	dialog_panel.visible = false
	# En bas de l'écran : le visage du personnage qui parle reste visible au centre.
	dialog_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 36)
	dialog_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, Style.SP_24)
	dialog_panel.add_child(mc)
	dialog_box = VBoxContainer.new()
	dialog_box.add_theme_constant_override("separation", Style.SP_8)
	dialog_box.custom_minimum_size = Vector2(640, 0)
	mc.add_child(dialog_box)


func _build_card() -> void:
	card_root = ColorRect.new()
	card_root.color = Style.BG_SOLID
	card_root.theme = Style.theme()
	add_child(card_root)
	card_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_root.mouse_filter = Control.MOUSE_FILTER_STOP
	card_root.visible = false
	var center := CenterContainer.new()
	card_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_box = VBoxContainer.new()
	card_box.add_theme_constant_override("separation", Style.SP_24)
	card_box.custom_minimum_size = Vector2(640, 0)
	center.add_child(card_box)


func show_card(title: String, text: String, photo := "", buttons: Array = ["Continuer"], photo_tex: Texture2D = null) -> void:
	title = fmt(title)
	text = fmt(text)
	buttons = buttons.map(func(b): return fmt(str(b)))
	# Écran plein (noir) : titre, texte, photo éventuelle, boutons.
	for c in card_box.get_children():
		card_box.remove_child(c)
		c.queue_free()
	card_buttons.clear()
	card_title_text = title
	card_text = text
	card_photo = photo
	if title != "":
		var tl := Style.banner(title, "", Style.FS_DISPLAY + 8)
		var trow := HBoxContainer.new()
		trow.alignment = BoxContainer.ALIGNMENT_CENTER
		trow.add_child(tl)
		card_box.add_child(trow)
	if photo != "" and photo_tex != null:
		# la vraie photo, prise par le téléphone posé sur le trépied
		var tr := TextureRect.new()
		tr.texture = photo_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(_s(520), _s(341))
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card_box.add_child(tr)
	elif photo != "":
		var ph: Control = PhotoScript.new()
		ph.set_kind(photo)
		ph.custom_minimum_size = Vector2(460, 300)
		ph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card_box.add_child(ph)
	if text != "":
		var tx := Style.wrap_label(text, Style.FS_LEAD, Style.TEXT, 640)
		tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_box.add_child(tx)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for i in range(buttons.size()):
		var b := Button.new()
		b.text = str(buttons[i])
		b.custom_minimum_size = Vector2(240, Style.TARGET_H)
		b.focus_mode = Control.FOCUS_NONE
		if i == 0:
			b.theme_type_variation = "AccentButton"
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
	speaker = fmt(speaker)
	text = fmt(text)
	labels = labels.map(func(l): return fmt(str(l)))
	for c in dialog_box.get_children():
		dialog_box.remove_child(c)
		c.queue_free()
	dialog_buttons.clear()
	dialog_text = text
	dialog_speaker = speaker
	dialog_box.add_child(Style.title(speaker, Style.FS_TITLE, Style.TEXT))
	dialog_box.add_child(Style.wrap_label(text, Style.FS_BODY, Style.TEXT, 640))
	for i in range(labels.size()):
		var b := Button.new()
		b.text = str(labels[i])
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, Style.TARGET_H)
		var idx := i
		b.pressed.connect(func(): dialog_choice.emit(idx))
		dialog_box.add_child(b)
		dialog_buttons.append(b)
	dialog_panel.visible = true
	_phone_open = true
	_apply_visibility()


# ---------- cabine d'essayage ----------

signal fitting_action(kind: String, arg: String)
const WardrobeScript := preload("res://scripts/wardrobe.gd")
var fitting_panel: PanelContainer
var fitting_box: VBoxContainer
var fitting_buttons: Array = []


func _build_fitting() -> void:
	fitting_panel = Style.panel(Style.BG_PANEL, Style.BORDER, Style.R_MD, Vector2(0, 0))
	fitting_panel.theme = Style.theme()
	add_child(fitting_panel)
	fitting_panel.visible = false
	fitting_panel.anchor_left = 0.0
	fitting_panel.anchor_right = 0.0
	fitting_panel.anchor_top = 0.5
	fitting_panel.anchor_bottom = 0.5
	fitting_panel.offset_left = Style.MARGIN
	fitting_panel.offset_right = Style.MARGIN + 440
	fitting_panel.offset_top = -330
	fitting_panel.offset_bottom = 330
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, Style.SP_16)
	fitting_panel.add_child(mc)
	fitting_box = VBoxContainer.new()
	fitting_box.add_theme_constant_override("separation", Style.SP_8)
	mc.add_child(fitting_box)


func show_fitting(d: Dictionary) -> void:
	# d : slot, items [{id, name, price, owned, worn, selected}], selected, money_c, after_c, sel_owned, sel_price, hint
	for c in fitting_box.get_children():
		fitting_box.remove_child(c)
		c.queue_free()
	fitting_buttons.clear()
	fitting_box.add_child(Style.title("Cabine d'essayage", Style.FS_TITLE, Style.TEXT))
	fitting_box.add_child(Style.label("Fil & Aiguille · Sainte-Anne", Style.FS_CAPTION, Style.TEXT_3))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	for sl in WardrobeScript.SLOTS:
		var tb := Button.new()
		tb.text = WardrobeScript.SLOT_NAMES[sl]
		tb.toggle_mode = true
		tb.button_pressed = sl == d["slot"]
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var slv: String = sl
		tb.pressed.connect(func(): fitting_action.emit("slot", slv))
		tabs.add_child(tb)
		fitting_buttons.append(tb)
	fitting_box.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 200)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for it in d["items"]:
		var b := Button.new()
		var state: String
		if it["selected"]:
			state = "porté" if it["owned"] else "à l'essai · %s" % Campaign.fmt(int(it["price"]))
		else:
			state = "possédé" if it["owned"] else Campaign.fmt(int(it["price"]))
		b.text = "%s  ·  %s" % [it["name"], state]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = it["selected"]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, Style.TARGET_H)
		b.clip_text = true
		var idv: String = it["id"]
		b.pressed.connect(func(): fitting_action.emit("select", idv))
		list.add_child(b)
		fitting_buttons.append(b)
	fitting_box.add_child(scroll)
	var info := Style.wrap_label(str(d["info"]), Style.FS_SMALL, Style.TEXT, 390)
	fitting_box.add_child(info)
	var buy := Button.new()
	buy.text = str(d["buy_text"])
	buy.theme_type_variation = "AccentButton"
	buy.visible = not bool(d["sel_owned"])
	buy.focus_mode = Control.FOCUS_NONE
	buy.pressed.connect(func(): fitting_action.emit("buy", ""))
	fitting_box.add_child(buy)
	fitting_buttons.append(buy)
	var ok := Button.new()
	ok.text = "Valider la tenue"
	ok.focus_mode = Control.FOCUS_NONE
	ok.pressed.connect(func(): fitting_action.emit("validate", ""))
	fitting_box.add_child(ok)
	fitting_buttons.append(ok)
	var cancel := Button.new()
	cancel.text = "Annuler et sortir"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(func(): fitting_action.emit("cancel", ""))
	fitting_box.add_child(cancel)
	fitting_buttons.append(cancel)
	fitting_box.add_child(Style.label(str(d["hint"]), Style.FS_CAPTION, Style.TEXT_3))
	fitting_panel.visible = true
	_phone_open = true
	_apply_visibility()


func hide_fitting() -> void:
	if fitting_panel != null:
		fitting_panel.visible = false
	_phone_open = false
	_apply_visibility()


# ---------- mode cinématique : bandes noires, HUD effacé (dialogues qui font avancer l'histoire) ----------

const CINE_BAR := 0.11           # hauteur de chaque bande, en part de l'écran
var _cine := false
var _bars: Array = []
var _cine_tw: Tween


func _build_letterbox() -> void:
	for i in range(2):
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		r.offset_top = 0.0
		r.offset_bottom = 0.0
		r.visible = false
		add_child(r)
		_bars.append(r)


func cinematic() -> bool:
	return _cine


func set_cinematic(on: bool) -> void:
	if on == _cine or _bars.is_empty():
		return
	_cine = on
	_apply_visibility()
	var h: float = get_viewport().get_visible_rect().size.y * CINE_BAR
	if _cine_tw != null and _cine_tw.is_valid():
		_cine_tw.kill()
	for r in _bars:
		r.visible = true
	_cine_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cine_tw.tween_property(_bars[0], "offset_bottom", h if on else 0.0, 0.45)
	_cine_tw.tween_property(_bars[1], "offset_top", -h if on else 0.0, 0.45)
	if not on:
		_cine_tw.chain().tween_callback(func():
			if not _cine:
				for r in _bars:
					r.visible = false)


func hide_dialog() -> void:
	dialog_panel.visible = false
	_phone_open = fitting_panel != null and fitting_panel.visible
	_apply_visibility()


func show_metro(station: String, options: Array, title := "", recommend := -1) -> void:
	for c in metro_box.get_children():
		metro_box.remove_child(c)
		c.queue_free()
	metro_buttons.clear()
	metro_box.add_child(Style.title(title if title != "" else "Métro · %s" % Transit.station_name(station), Style.FS_TITLE, Style.TEXT))
	if title == "":
		metro_box.add_child(Style.wrap_label("Ligne a : Gares · Charles-de-Gaulle · République · Sainte-Anne", Style.FS_CAPTION, Style.TEXT_2, 460))
		metro_box.add_child(Style.wrap_label("Ligne b : Gares · Saint-Germain · Sainte-Anne", Style.FS_CAPTION, Style.TEXT_2, 460))
		metro_box.add_child(Style.wrap_label("Correspondances à Gares et à Sainte-Anne.", Style.FS_CAPTION, Style.TEXT_3, 460))
	metro_box.add_child(Style.bold("Où vas-tu ?", Style.FS_BODY, Style.TEXT))
	for i in range(options.size()):
		var o: Dictionary = options[i]
		var b := Button.new()
		b.text = ("%s   (direction %s)" % [Transit.ride_text(o), o["toward"]]) if o["mode"] != "car" else Transit.ride_text(o)
		if i == recommend:
			b.text += "   · conseillé pour ton repère"
			b.add_theme_color_override("font_color", Style.ACCENT)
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


func show_map(here: String, marks: Dictionary, highlight: String) -> void:
	# Écran « Carte » : quartiers, lignes de métro, boutiques et position du joueur (réutilise le panneau du métro).
	for c in metro_box.get_children():
		metro_box.remove_child(c)
		c.queue_free()
	metro_buttons.clear()
	metro_box.add_child(Style.title("Carte", Style.FS_TITLE, Style.TEXT))
	var mv := MapViewScript.new()
	mv.here = here
	mv.marks = marks
	mv.highlight = highlight
	metro_box.add_child(mv)
	var close := Button.new()
	close.text = "Fermer la carte"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): metro_closed.emit())
	metro_box.add_child(close)
	metro_buttons.append(close)
	metro_panel.visible = true
	_phone_open = true
	_apply_visibility()


func hide_metro() -> void:
	metro_panel.visible = false
	_phone_open = false
	_apply_visibility()


# ---------- manette : sélection au focus dans les panneaux (les boutons n'ont pas de focus à la souris) ----------

var _pad_focus_text := ""
var _pad_focus_t := 0.0


func _pad_root() -> Control:
	if dialog_panel != null and dialog_panel.visible:
		return dialog_panel
	if map_full != null and map_full.visible:
		return map_full
	if fitting_panel != null and fitting_panel.visible:
		return fitting_panel
	if metro_panel != null and metro_panel.visible:
		return metro_panel
	if card_root != null and card_root.visible:
		return card_root
	if bilan != null and bilan.visible:
		return bilan
	if phone != null and phone.visible:
		return phone
	return null


func _set_focusable(n: Node, on: bool) -> void:
	if n is Button and not (n as Button).disabled:
		(n as Button).focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	elif n is ScrollContainer:
		(n as ScrollContainer).follow_focus = true
	for c in n.get_children():
		_set_focusable(c, on)


func _focusables(n: Node, out: Array) -> void:
	if n is Button and (n as Button).is_visible_in_tree() and (n as Button).focus_mode == Control.FOCUS_ALL and not (n as Button).disabled:
		out.append(n)
	for c in n.get_children():
		_focusables(c, out)


func pad_focus_pass() -> void:
	# Manette active : chaque bouton du panneau ouvert devient sélectionnable, un bouton a toujours le focus (le même après une
	# reconstruction du téléphone). Clavier et souris : on retire le focus pour ne pas afficher d'anneau après un clic.
	var root := _pad_root()
	if root == null:
		return
	var on: bool = Pad.pad_active()
	_set_focusable(root, on)
	var fo := get_viewport().gui_get_focus_owner()
	if not on:
		if fo != null and root.is_ancestor_of(fo):
			fo.release_focus()
		return
	if fo != null and root.is_ancestor_of(fo) and fo.is_visible_in_tree():
		_pad_focus_text = (fo as Button).text if fo is Button else ""
		return
	var list: Array = []
	_focusables(root, list)
	if list.is_empty():
		return
	var target: Button = list[0]
	for b in list:
		if _pad_focus_text != "" and (b as Button).text == _pad_focus_text:
			target = b
			break
	target.grab_focus()


func process_pad_focus(delta: float) -> void:
	_pad_focus_t -= delta
	if _pad_focus_t <= 0.0:
		_pad_focus_t = 0.2
		pad_focus_pass()


func _phone_tab_ids() -> Array:
	var ids: Array = ["daily", "demandes", "messages", "clients", "stock", "moi", "bank"]
	if _last_state.get("crypto", false):
		ids = ["dash", "daily", "demandes", "messages", "clients", "stock", "moi", "bank"]
	return ids


func _input(event: InputEvent) -> void:
	# clavier : touches « aller à gauche » / « interagir » (Q / E par défaut) = onglet précédent / suivant quand le téléphone est ouvert
	if phone != null and phone.visible and event is InputEventKey and event.pressed and not event.echo and not (dialog_panel != null and dialog_panel.visible):
		var kd := 0
		if event.is_action_pressed("move_left"):
			kd = -1
		elif event.is_action_pressed("interact"):
			kd = 1
		if kd != 0:
			var kids := _phone_tab_ids()
			var ki := kids.find(_tab)
			show_tab(kids[posmod((ki if ki >= 0 else 0) + kd, kids.size())])
			get_viewport().set_input_as_handled()
			return
	# LB / RB : onglet précédent / suivant du téléphone
	if phone != null and phone.visible and event is InputEventJoypadButton and event.pressed:
		var d := 0
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			d = -1
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			d = 1
		if d != 0:
			var ids := _phone_tab_ids()
			var i := ids.find(_tab)
			show_tab(ids[posmod((i if i >= 0 else 0) + d, ids.size())])
			get_viewport().set_input_as_handled()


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


const TAB_ICONS := {"dash": "layout-dashboard", "daily": "target", "demandes": "inbox", "messages": "message", "clients": "users", "stock": "package", "moi": "users", "bank": "building-bank"}
const TAB_TITLES := {"dash": "Tableau", "daily": "Objectifs", "demandes": "Demandes", "messages": "Messages", "clients": "Clients", "stock": "Stock", "moi": "Moi", "bank": "Banque"}


func _tab_button(label: String, id: String, badge := 0) -> Button:
	# onglet du téléphone : pictogramme, sodium + soulignement quand il est actif, pastille s'il y a du nouveau
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = label
	b.custom_minimum_size = Vector2(38, 36)
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.set_meta("tab_id", id)
	var ic := Style.icon(TAB_ICONS[id], 22, Style.ACCENT if _tab == id else Style.TEXT_3)
	b.add_child(ic)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _tab == id:
		var bar := ColorRect.new()
		bar.color = Style.ACCENT
		b.add_child(bar)
		bar.anchor_left = 0.2
		bar.anchor_right = 0.8
		bar.anchor_top = 1.0
		bar.anchor_bottom = 1.0
		bar.offset_top = -3
	if badge > 0:
		var dot := ColorRect.new()
		dot.color = Style.ALERT
		dot.custom_minimum_size = Vector2(8, 8)
		b.add_child(dot)
		dot.anchor_left = 1.0
		dot.anchor_right = 1.0
		dot.offset_left = -14
		dot.offset_right = -6
		dot.offset_top = 3
		dot.offset_bottom = 11
	b.pressed.connect(func(): show_tab(id))
	return b


func _phone_status_bar() -> Control:
	# barre d'état : heure, caméra, réseau et batterie
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	_phone_clock = Style.mono(_clock_text, 14, Style.TEXT)
	_phone_clock.add_theme_font_override("font", Style.mono_font())
	_phone_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_phone_clock)
	var who := Style.label(fmt("{prenom}"), 13, Style.TEXT_2)       # profil du téléphone : le prénom du joueur
	who.name = "Profil"
	top.add_child(who)
	var cam := Panel.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color.BLACK
	cs.set_corner_radius_all(6)
	cs.anti_aliasing = true
	cam.add_theme_stylebox_override("panel", cs)
	cam.custom_minimum_size = Vector2(11, 11)
	cam.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(cam)
	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 4)
	right.add_child(Style.icon("antenna-bars-3", 16, Style.TEXT))
	right.add_child(Style.icon("battery-2", 18, Style.TEXT))
	right.add_child(Style.mono("23 %", 14, Style.TEXT))
	top.add_child(right)
	return top


func _tab_title_text(id: String, st: Dictionary) -> String:
	match id:
		"demandes":
			var n := 0
			for k in st["demands"]:
				if str(st["demands"][k]["state"]) == "new":
					n += 1
			return "%d en attente" % n
		"messages":
			var u := int(st["unread"]) + int(st.get("pending", 0))
			return "%d à lire" % u if u > 0 else ""
		"stock":
			return "%d u." % int(st["stock"])
		"moi":
			return str(st.get("profile", {}).get("status", ""))
		"bank":
			return Campaign.fmt(int(st["money"]))
	return ""


func _build_phone_content(st: Dictionary) -> void:
	for c in phone_body.get_children():
		phone_body.remove_child(c)
		c.queue_free()
	phone_body.add_child(_phone_status_bar())
	if st.get("crypto", false) and _tab == "demandes":
		_tab = "dash"
	var ids := _phone_tab_ids()
	if not ids.has(_tab):
		_tab = ids[0]
	# rangée de navigation : touche précédent, pictogrammes, touche suivant
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 4)
	nav.add_child(Style.keycap(Pad.glyph("slot_prev") if Pad.pad_active() else GameSettings.key_text("move_left"), 15))
	var strip := HBoxContainer.new()
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 2)
	for id in ids:
		var badge := (int(st["unread"]) + int(st.get("pending", 0))) if id == "messages" else 0
		strip.add_child(_tab_button(TAB_TITLES[id], id, badge))
	nav.add_child(strip)
	nav.add_child(Style.keycap(Pad.glyph("slot_next") if Pad.pad_active() else GameSettings.key_text("interact"), 15))
	phone_body.add_child(nav)
	phone_body.add_child(Style.banner(TAB_TITLES[_tab], _tab_title_text(_tab, st), 28))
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
		"moi":
			_profile_view(st)
		_:
			_offers_view(st)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", Style.SP_12)
	foot.add_child(Style.hint(GameSettings.key_text("toggle_phone"), "fermer", Style.TEXT_3))
	phone_body.add_child(foot)
	_fmt_tree(phone_body)        # prénom et accords, aussi quand on change d'onglet



func _gauge(label: String, value: float, color: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := Style.label(label, Style.FS_CAPTION, Style.TEXT_2)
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
	bg.bg_color = Style.BG_SUNKEN
	bg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	h.add_child(bar)
	h.add_child(Style.label("%d" % int(value), Style.FS_CAPTION, Style.TEXT))
	return h


func _daily_view(st: Dictionary) -> void:
	# mission de découverte en cours : même étape que le repère de la carte
	for m in st.get("missions", []):
		if m["done"]:
			continue
		var card := Style.panel(Style.BG_RAISED, Style.ACCENT, Style.R_MD, Vector2(Style.SP_12, Style.SP_8))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 6)
		ch.add_child(Style.icon("map-pin", Style.FS_SMALL, Style.ACCENT))
		ch.add_child(Style.caption(str(m.get("caption", "Mission · étape %d/%d" % [int(m["step"]) + 1, int(m["steps"])])), Style.ACCENT))
		cv.add_child(ch)
		cv.add_child(Style.bold(str(m["title"]), Style.FS_BODY, Style.TEXT))
		cv.add_child(Style.wrap_label(str(m["text"]), Style.FS_CAPTION, Style.TEXT, 280))
		var fb := Button.new()
		fb.text = "Repère suivi sur la carte" if m["followed"] else "Suivre sur la carte"
		fb.disabled = bool(m["followed"])
		fb.focus_mode = Control.FOCUS_NONE
		var poi: String = m["poi"]
		fb.pressed.connect(func(): map_follow.emit(poi))
		cv.add_child(fb)
		card.add_child(cv)
		phone_body.add_child(card)
	for m in st.get("missions", []):
		if m["done"]:
			phone_body.add_child(Style.wrap_label("✓  Mission terminée : %s" % m["title"], Style.FS_CAPTION, Style.TEXT_2, 300))
	var tasks: Array = st["daily"]
	var done := 0
	for t in tasks:
		if t["done"]:
			done += 1
	phone_body.add_child(Style.mono("Objectifs du jour : %d/%d" % [done, tasks.size()], Style.FS_CAPTION, Style.TEXT_3))
	for t in tasks:
		var row := Style.wrap_label(("✓  " if t["done"] else "○  ") + str(t["text"]), Style.FS_CAPTION, Style.TEXT_2 if t["done"] else Style.TEXT, 300)
		phone_body.add_child(row)
	if st["daily_done"]:
		phone_body.add_child(Style.wrap_label("Plus rien à faire aujourd'hui : va te coucher dans ton studio (le lit est disponible).", Style.FS_CAPTION, Style.ACCENT, 300))


func _profile_view(st: Dictionary) -> void:
	# Fiche du joueur : tout ce qui progresse sans être de l'argent.
	var p: Dictionary = st.get("profile", {})
	if p.is_empty():
		return
	phone_body.add_child(Style.caption("Réputation"))
	for r in p["rep"]:
		phone_body.add_child(Style.wrap_label("%s : %s" % [r["zone"], r["label"]], Style.FS_CAPTION, Style.TEXT, 300))
	phone_body.add_child(Style.caption("Compétences"))
	for s in p["skills"]:
		var pips := "●".repeat(int(s["level"])) + "○".repeat(5 - int(s["level"]))
		phone_body.add_child(Style.wrap_label("%s  %s" % [s["name"], pips], Style.FS_CAPTION, Style.TEXT, 300))
		phone_body.add_child(Style.wrap_label(str(s["text"]), Style.FS_SMALL, Style.TEXT_3, 300))
	phone_body.add_child(Style.caption("Logement"))
	var home: Array = p["home"]
	phone_body.add_child(Style.wrap_label("Studio, Gares : %s" % (", ".join(home) if not home.is_empty() else "aucun aménagement (ordinateur → boutique)"), Style.FS_CAPTION, Style.TEXT, 300))
	if bool(p["appart"]):
		phone_body.add_child(Style.wrap_label("Appartement de République : loué.", Style.FS_CAPTION, Style.TEXT, 300))
	phone_body.add_child(Style.caption("Tenue"))
	var outfit: Array = p["outfit"]
	phone_body.add_child(Style.wrap_label(("Ta tenue te rend : %s." % ", ".join(outfit)) if not outfit.is_empty() else "Tenue neutre : personne ne s'y arrête.", Style.FS_CAPTION, Style.TEXT, 300))
	phone_body.add_child(Style.caption("Souvenirs (%d/%d)" % [(p["collection"] as Array).size(), int(p["collection_total"])]))
	for n in p["collection"]:
		phone_body.add_child(Style.wrap_label("• %s" % n, Style.FS_CAPTION, Style.TEXT, 300))


func _dash_view(st: Dictionary) -> void:
	# Téléphone chiffré : commandes, conversations et alertes regroupées.
	phone_body.add_child(Style.caption("Commandes"))
	var any := false
	for id in st["demands"]:
		var dm: Dictionary = st["demands"][id]
		var o: Dictionary = offers[id]
		var state: String = {"new": "à accepter", "accepted": "acceptée", "done": "livrée", "interrupted": "interrompue"}.get(dm["state"], "")
		var dl := ""
		if float(dm["deadline"]) > 0.0:
			var m := int(float(dm["deadline"])) % 1440
			dl = " · avant %02d:%02d" % [m / 60, m % 60]
		phone_body.add_child(Style.wrap_label("%s · %d unités · %s%s" % [o["name"], int(dm["qty"]), state, dl], Style.FS_CAPTION, Style.TEXT, 300))
		any = true
	if not any:
		phone_body.add_child(Style.label("Aucune commande.", Style.FS_CAPTION, Style.TEXT_2))
	phone_body.add_child(Style.caption("Conversations"))
	var groups := {}
	for n in st["notifs"]:
		var g: Dictionary = groups.get(n["from"], {"n": 0, "u": 0})
		g["n"] = int(g["n"]) + 1
		if not n["read"]:
			g["u"] = int(g["u"]) + 1
		groups[n["from"]] = g
	for who in groups:
		phone_body.add_child(Style.label("%s : %d message(s), %d non lu(s)" % [who, int(groups[who]["n"]), int(groups[who]["u"])], Style.FS_CAPTION, Style.TEXT))
	phone_body.add_child(Style.caption("Alertes"))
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
		phone_body.add_child(Style.wrap_label("• " + a, Style.FS_CAPTION, Style.TEXT, 300))


func _clients_view(st: Dictionary) -> void:
	for id in st["customers"]:
		var c: Dictionary = st["customers"][id]
		var cfg: Dictionary = Campaign.B.CUSTOMERS[id]
		var card := Style.panel(Style.BG_RAISED, Style.BORDER, 12, Vector2(10, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		v.add_child(Style.label(cfg["name"], Style.FS_SMALL, Style.TEXT))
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
		v.add_child(Style.wrap_label(pref, Style.FS_CAPTION, Style.TEXT_2, 290))
		if not c["reviews"].is_empty():
			var r: Dictionary = c["reviews"][c["reviews"].size() - 1]
			v.add_child(Style.wrap_label("%s  %s" % ["★".repeat(int(r["stars"])) + "☆".repeat(5 - int(r["stars"])), r["text"]], Style.FS_CAPTION, Style.TEXT, 290))
		match str(c["left"]):
			"respected":
				v.add_child(Style.label("A demandé qu'on le laisse tranquille : respecté.", Style.FS_CAPTION, Style.ACCENT))
			"asked":
				v.add_child(Style.label("Demande qu'on le laisse tranquille.", Style.FS_CAPTION, Style.ACCENT))
			"ignored":
				v.add_child(Style.label("Demande ignorée : il s'en souvient.", Style.FS_CAPTION, Style.TEXT_3))
		if id == "malo":
			var m: Dictionary = st["malo"]
			var state := "Aucun conflit"
			if int(m["conflict"]) > 0:
				state = "Conflit réglé" if m["resolved"] else ("Conflit GRAVE" if int(m["conflict"]) >= Campaign.B.MALO_CONFLICT_GRAVE else "Conflit ouvert")
			v.add_child(Style.label(state, Style.FS_CAPTION, Style.ACCENT))
		card.add_child(v)
		phone_body.add_child(card)


func _stock_view(st: Dictionary) -> void:
	if st["lots"].is_empty():
		phone_body.add_child(Style.label("Aucun lot en poche.", Style.FS_CAPTION, Style.TEXT_2))
	for l in st["lots"]:
		var card := Style.panel(Style.BG_RAISED, Style.ACCENT if int(st["selected_lot"]) == int(l["id"]) else Style.BORDER, 12, Vector2(10, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		v.add_child(Style.label("%s ×%d · %s l'unité" % [Variants.name_of(l["ings"]), int(l["qty"]), Campaign.fmt(Variants.unit_price(l["ings"]))], Style.FS_SMALL, Style.TEXT))
		v.add_child(Style.wrap_label("Qualité %d/100 · récolté jour %d. %s" % [int(l["quality"]), int(l["day"]), Variants.describe(l["ings"])], Style.FS_CAPTION, Style.TEXT_2, 290))
		var b := Button.new()
		b.text = "Livrer en priorité" if int(st["selected_lot"]) != int(l["id"]) else "Lot prioritaire ✓"
		b.focus_mode = Control.FOCUS_NONE
		var lid: int = int(l["id"])
		b.pressed.connect(func(): lot_selected.emit(lid))
		v.add_child(b)
		card.add_child(v)
		phone_body.add_child(card)
	phone_body.add_child(Style.label("Graines", Style.FS_SMALL, Style.TEXT))
	var crow := VBoxContainer.new()
	crow.add_theme_constant_override("separation", 2)
	crow.add_child(Style.label("Weed classique (×%d)" % int(st.get("classic_seeds", 0)), Style.FS_CAPTION, Style.TEXT))
	crow.add_child(Style.wrap_label("Graine %s · la récolte se vend %s l'unité." % [Campaign.fmt(Variants.SEED_CLASSIC), Campaign.fmt(Variants.PRICE_CLASSIC)], Style.FS_CAPTION, Style.TEXT_2, 290))
	phone_body.add_child(crow)
	for i in Variants.INGREDIENTS:
		var ing: Dictionary = Variants.INGREDIENTS[i]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		row.add_child(Style.label("%s (×%d)" % [ing["name"], int(st["ingredients"].get(i, 0))], Style.FS_CAPTION, Style.TEXT))
		row.add_child(Style.wrap_label("Graine %s · vente %s l'unité. %s" % [Campaign.fmt(int(ing["cost"])), Campaign.fmt(Variants.sale_price_of(i)), ing["effect"]], Style.FS_CAPTION, Style.TEXT_2, 290))
		phone_body.add_child(row)
	var shop_zone: String = st.get("seed_shop_zone", "republique")
	phone_body.add_child(Style.wrap_label("Les graines s'achètent à la boutique de %s." % Transit.station_name(shop_zone), Style.FS_CAPTION, Style.ACCENT, 300))
	var mb := Button.new()
	mb.text = "Voir sur la carte"
	mb.focus_mode = Control.FOCUS_NONE
	mb.pressed.connect(func(): map_requested.emit(shop_zone))
	phone_body.add_child(mb)
	var any := false
	for site in st["nourrices"]:
		var n: Dictionary = st["nourrices"][site]
		if n["hired"]:
			any = true
			var cfg: Dictionary = Campaign.B.NOURRICES[site]
			var lots_n := 0
			for l in n["stock"]:
				lots_n += int(l["qty"])
			phone_body.add_child(Style.wrap_label("%s (%s) : %d/%d unités · confiance %d %%%s" % [cfg["name"], cfg["keeper"], lots_n, int(cfg["capacity"]), int(n["trust"]), " · suspendu" if n["suspended"] else ""], Style.FS_CAPTION, Style.ACCENT, 300))
	if not any and int(st["act"]) >= 2:
		phone_body.add_child(Style.wrap_label("Nourrices possibles : Café des Quais (République) et Le Fumoir (Sainte-Anne).", Style.FS_CAPTION, Style.TEXT_2, 300))


func _offers_view(st: Dictionary) -> void:
	for id in st["demands"]:
		phone_body.add_child(_offer_card(id, st))


func _offer_card(id: String, st: Dictionary) -> Control:
	var o: Dictionary = offers[id]
	var dm: Dictionary = st["demands"][id]
	var chosen: bool = dm["state"] == "accepted"
	var done: bool = dm["state"] == "done"
	var other: bool = st["accepted"] != "" and not chosen
	var card := Style.panel(Style.BG_RAISED if not (done or other) else Style.BG_SUNKEN, Style.ACCENT if chosen else Style.BORDER, Style.R_MD, Vector2(Style.SP_12, Style.SP_12))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var pt := _portrait(id, 64)
	pt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pt)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(Style.label(o["name"], Style.FS_BODY, Style.TEXT))
	v.add_child(Style.wrap_label(o["ask"], Style.FS_CAPTION, Style.TEXT_2, 190))
	v.add_child(Style.label("%d unités · %s" % [dm["qty"], Campaign.fmt(int(dm["qty"]) * int(dm["unit"]))], Style.FS_SMALL, Style.ACCENT))
	if chosen:
		v.add_child(Style.label("Acceptée : rejoins-le", Style.FS_CAPTION, Style.ACCENT))
		var bc := Button.new()
		bc.text = "Annuler la demande"
		bc.focus_mode = Control.FOCUS_NONE
		bc.pressed.connect(func(): offer_cancelled.emit(id))
		v.add_child(bc)
	elif dm["state"] == "interrupted":
		v.add_child(Style.label("Interrompue par la police", Style.FS_CAPTION, Style.ALERT))
	elif done:
		v.add_child(Style.label("Réglée aujourd'hui", Style.FS_CAPTION, Style.TEXT_3))
	elif other:
		v.add_child(Style.label("Une seule à la fois", Style.FS_CAPTION, Style.TEXT_3))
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
		v.add_child(Style.label(("● " if not n["read"] else "") + str(n["from"]), Style.FS_SMALL, Style.ACCENT if not n["read"] else Style.TEXT))
		if is_open:
			v.add_child(Style.wrap_label(str(n["text"]), Style.FS_CAPTION, Style.TEXT, 290))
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
			v.add_child(Style.label("Nouveau message", Style.FS_CAPTION, Style.TEXT_2))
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
	var card := Style.panel(Style.BG_RAISED, Style.BORDER, 12, Vector2(12, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(Style.label("Solde disponible", Style.FS_CAPTION, Style.TEXT_2))
	v.add_child(Style.label(Campaign.fmt(int(st["money"])), Style.FS_TITLE, Style.TEXT))
	v.add_child(Style.label("Loyer à prélever : %s" % Campaign.fmt(int(st["rent_total"])), Style.FS_CAPTION, Style.TEXT))
	v.add_child(Style.label("Fin du jour %d (dans %d j)" % [st["rent_due_day"], int(st["days_left"]) + 1], Style.FS_CAPTION, Style.TEXT_2))
	var goal := int(st["goal"])
	v.add_child(Style.mono("Il manque : %s" % Campaign.fmt(goal) if goal > 0 else "Loyer couvert", Style.FS_SMALL, Style.ALERT if goal > 0 else Style.ACCENT))
	if str(st["rent_status"]) == "late":
		v.add_child(Style.label("En retard : frais de 40 € inclus", Style.FS_CAPTION, Style.ALERT))
	if int(st["yanis_debt"]) > 0:
		v.add_child(Style.label("Dette envers Yanis : %s" % Campaign.fmt(int(st["yanis_debt"])), Style.FS_CAPTION, Style.TEXT_2))
	card.add_child(v)
	phone_body.add_child(card)
	phone_body.add_child(Style.wrap_label("Pour partir plein Sud : %s de côté, loyer à jour, et Yanis te propose une date (à partir de l'acte 3). Pas besoin de plus : le but, c'est de partir, pas de s'enrichir." % Campaign.fmt(Campaign.B.DEPARTURE_GOAL), Style.FS_CAPTION, Style.TEXT_2, 300))
	if int(st["act"]) >= 3:
		phone_body.add_child(Style.caption("Achats"))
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
	bilan.color = Color(Style.BG_SOLID, 0.96)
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
	var head := Style.title("Bilan de la soirée", Style.FS_DISPLAY, Style.TEXT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	bilan_title = Style.title("", Style.FS_TITLE, Style.TEXT)
	bilan_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(bilan_title)
	bilan_text = Style.wrap_label("", Style.FS_BODY, Style.TEXT_2, 620)
	bilan_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(bilan_text)
	bilan_lines = Style.wrap_label("", Style.FS_BODY, Style.TEXT, 620)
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
