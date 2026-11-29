extends VBoxContainer
# Écran Paramètres (4 onglets), partagé par le menu principal et le menu pause.

signal back_requested

const Style := preload("res://scripts/style.gd")
const AutoQualityScript := preload("res://scripts/auto_quality.gd")
const CONFIRM_SECONDS := 15.0

var tabs: TabContainer
var key_buttons := {}
var capturing := ""
var conflict := {}
var status_label: Label
var conflict_box: HBoxContainer
var conflict_label: Label
var confirm_box: PanelContainer
var confirm_label: Label
var confirm_time := 0.0
var snapshot := {}
var ctl := {}
var fps_auto_note := false


func _ready() -> void:
	theme = Style.theme()
	add_theme_constant_override("separation", Style.SP_12)
	var header := HBoxContainer.new()
	var title := Style.banner("Paramètres", "", 40)
	var tspace := Control.new()
	tspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(tspace)
	var back := Button.new()
	back.text = "Retour"
	back.custom_minimum_size = Vector2(160, 44)
	back.pressed.connect(func(): back_requested.emit())
	header.add_child(back)
	ctl["back"] = back
	add_child(header)

	confirm_box = Style.panel(Style.BG_RAISED, Style.BORDER_STRONG, Style.R_MD, Vector2(Style.SP_16, Style.SP_12))
	var cb := HBoxContainer.new()
	cb.add_theme_constant_override("separation", 14)
	confirm_label = Style.label("", Style.FS_BODY)
	confirm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.add_child(confirm_label)
	var keep := Button.new()
	keep.text = "Conserver"
	keep.theme_type_variation = "AccentButton"
	keep.pressed.connect(_keep_video)
	cb.add_child(keep)
	var undo := Button.new()
	undo.text = "Annuler"
	undo.pressed.connect(_revert_video)
	cb.add_child(undo)
	confirm_box.add_child(cb)
	confirm_box.visible = false
	add_child(confirm_box)
	ctl["confirm_keep"] = keep

	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(820, 470)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tabs)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_ALL
	_build_controls_tab()
	_build_pad_tab()
	_build_video_tab()
	_build_audio_tab()
	_build_ui_tab()
	for i in range(tabs.get_tab_count()):
		tabs.set_tab_title(i, tabs.get_tab_control(i).name.to_upper())      # titres d'onglet en capitales de signalétique

	_sync_all()


func focus_first() -> void:
	tabs.get_tab_bar().grab_focus()


func _process(delta: float) -> void:
	if pad_capturing != "":
		pad_capture_t -= delta
		if pad_capture_t <= 0.0:
			cancel_pad_capture()
	if confirm_box.visible:
		confirm_time -= delta
		confirm_label.text = "Conserver ces réglages d'affichage ? Retour automatique dans %d s." % maxi(0, ceili(confirm_time))
		if confirm_time <= 0.0:
			_revert_video()


# ---------- helpers de construction ----------

func _tab() -> VBoxContainer:
	# Chaque onglet défile : rien n'est hors d'atteinte en 1280 × 720 ni à la manette (le focus fait défiler).
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	tabs.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.renamed.connect(func(): sc.name = v.name)       # le titre d'onglet est le nom du conteneur défilant
	return v


func _row(parent: Control, text: String, control: Control, label_width := 300) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 16)
	var l := Style.label(text, Style.FS_BODY, Style.TEXT_2)
	l.custom_minimum_size = Vector2(label_width, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # un libellé long passe à la ligne au lieu de pousser sa touche hors de la colonne
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	r.add_child(control)
	parent.add_child(r)
	return r


func _slider(parent: Control, text: String, id: String, lo: float, hi: float, step: float, fmt: Callable, on_change: Callable) -> void:
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", Style.SP_12)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(280, 28)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := Style.mono("", Style.FS_SMALL, Style.TEXT)
	val.custom_minimum_size = Vector2(80, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float):
		val.text = fmt.call(v)
		on_change.call(v))
	box.add_child(s)
	box.add_child(val)
	_row(parent, text, box)
	ctl[id] = s
	ctl[id + "_label"] = val
	ctl[id + "_fmt"] = fmt


func _option(items: Array, on_select: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(260, 40)
	for it in items:
		o.add_item(it)
	o.item_selected.connect(on_select)
	return o


func _defaults_button(parent: Control, on_press: Callable) -> void:
	var b := Button.new()
	b.text = "Valeurs par défaut"
	b.custom_minimum_size = Vector2(240, 42)
	b.pressed.connect(on_press)
	parent.add_child(b)


func _check(text: String, on_toggle: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.toggled.connect(on_toggle)
	return c


# ---------- onglet Commandes ----------

func _build_controls_tab() -> void:
	var t := _tab()
	t.name = "Commandes"
	t.add_child(Style.wrap_label("Clique sur une commande, puis appuie sur la nouvelle touche. Échap annule la saisie.", Style.FS_SMALL, Style.TEXT_2, 760))
	var kgrid := GridContainer.new()
	kgrid.columns = 2
	kgrid.add_theme_constant_override("h_separation", 24)
	kgrid.add_theme_constant_override("v_separation", 6)
	t.add_child(kgrid)
	for a in GameSettings.ACTIONS:
		var id: String = a["id"]
		var b := Button.new()
		b.custom_minimum_size = Vector2(140, 38)
		b.add_theme_font_override("font", Style.mono_font())
		b.pressed.connect(func(): _on_key_button(id))
		_row(kgrid, a["label"], b, 230)
		key_buttons[id] = b
	var fixed := Style.label("Non modifiables : Échap = pause · clic gauche = frapper · touches 1 à 9 ou molette = inventaire", Style.FS_SMALL, Style.TEXT_3)
	t.add_child(fixed)
	conflict_box = HBoxContainer.new()
	conflict_box.add_theme_constant_override("separation", Style.SP_12)
	conflict_label = Style.bold("", Style.FS_BODY, Style.TEXT)
	conflict_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conflict_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conflict_box.add_child(conflict_label)
	var swap := Button.new()
	swap.text = "Échanger"
	swap.theme_type_variation = "AccentButton"
	swap.pressed.connect(func(): resolve_conflict(true))
	conflict_box.add_child(swap)
	var cancel := Button.new()
	cancel.text = "Annuler"
	cancel.pressed.connect(func(): resolve_conflict(false))
	conflict_box.add_child(cancel)
	conflict_box.visible = false
	t.add_child(conflict_box)
	t.move_child(conflict_box, 1)              # juste sous la consigne : visible sans faire défiler
	ctl["conflict_swap"] = swap
	status_label = Style.label("", Style.FS_SMALL, Style.TEXT_2)
	t.add_child(status_label)
	_defaults_button(t, func():
		cancel_capture()
		GameSettings.reset_controls()
		status_label.text = "Commandes rétablies par défaut."
		_sync_controls())


func _on_key_button(action: String) -> void:
	if capturing == action:
		cancel_capture()
		return
	begin_capture(action)


func begin_capture(action: String) -> void:
	conflict = {}
	conflict_box.visible = false
	capturing = action
	_sync_controls()
	status_label.text = "Appuie sur la nouvelle touche pour « %s » (Échap : annuler)." % GameSettings.action_label(action)


func cancel_capture() -> void:
	capturing = ""
	conflict = {}
	conflict_box.visible = false
	_sync_controls()
	status_label.text = "Saisie annulée."


func _input(event: InputEvent) -> void:
	if pad_capturing != "":
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			cancel_pad_capture()
			return
		var pb := _pad_event_binding(event)
		if not pb.is_empty():
			get_viewport().set_input_as_handled()
			try_assign_pad(pad_capturing, pb)
			return
	# LB / RB : onglet précédent / suivant
	if event is InputEventJoypadButton and event.pressed and is_visible_in_tree() and pad_capturing == "":
		var d := 0
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			d = -1
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			d = 1
		if d != 0:
			tabs.current_tab = posmod(tabs.current_tab + d, tabs.get_tab_count())
			get_viewport().set_input_as_handled()
			return
	if capturing == "" or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: int = event.keycode
	if code == 0:
		code = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
	if code == KEY_ESCAPE or code == 0:
		return
	get_viewport().set_input_as_handled()
	try_assign(capturing, code)


func try_assign(action: String, code: int) -> String:
	var other := GameSettings.action_using(code, action)
	if int(GameSettings.bindings[action]) == code:
		capturing = ""
		status_label.text = "Touche inchangée."
		_sync_controls()
		return "same"
	if other == "":
		GameSettings.set_binding(action, code)
		capturing = ""
		status_label.text = "« %s » : %s." % [GameSettings.action_label(action), GameSettings.keycode_text(code)]
		GameSettings.play_sfx("click")
		_sync_controls()
		return "assigned"
	capturing = ""
	conflict = {"action": action, "code": code, "other": other}
	conflict_label.text = "La touche %s est déjà utilisée par « %s ». L'échanger avec « %s » ?" % [
		GameSettings.keycode_text(code), GameSettings.action_label(other), GameSettings.action_label(action)]
	conflict_box.visible = true
	status_label.text = ""
	_sync_controls()
	ctl["conflict_swap"].grab_focus()
	return "conflict"


func resolve_conflict(swap: bool) -> void:
	if conflict.is_empty():
		return
	var action: String = conflict["action"]
	var other: String = conflict["other"]
	if swap:
		var old: int = GameSettings.bindings[action]
		GameSettings.swap_bindings(action, other)
		status_label.text = "Échangé : « %s » = %s, « %s » = %s." % [
			GameSettings.action_label(action), GameSettings.keycode_text(conflict["code"]),
			GameSettings.action_label(other), GameSettings.keycode_text(old)]
		GameSettings.play_sfx("click")
	else:
		status_label.text = "Changement annulé."
	conflict = {}
	conflict_box.visible = false
	_sync_controls()
	if key_buttons.has(action):
		key_buttons[action].grab_focus()


func consume_escape() -> bool:
	# Appelé par le menu parent : retourne true si Échap a été utilisé ici.
	if confirm_box.visible:
		_revert_video()
		return true
	if not conflict.is_empty():
		resolve_conflict(false)
		return true
	if capturing != "":
		cancel_capture()
		return true
	if pad_capturing != "":
		cancel_pad_capture()
		return true
	return false


func is_busy() -> bool:
	return confirm_box.visible or capturing != "" or pad_capturing != "" or not conflict.is_empty()


# ---------- onglet Manette ----------

var pad_buttons := {}
var pad_capturing := ""
var pad_capture_t := 0.0
var pad_status: Label
var _pad_syncing := false
var pad_info: Label
const PAD_CAPTURE_SECONDS := 8.0


func _build_pad_tab() -> void:
	# Onglet défilant (tout reste atteignable à la manette) : réglages du stick en premier, puis les boutons sur deux colonnes.
	var t := _tab()
	t.name = "Manette"
	pad_info = Style.wrap_label("", Style.FS_SMALL, Style.TEXT_2, 760)
	t.add_child(pad_info)
	t.add_child(Style.bold("Stick droit : regard", Style.FS_BODY, Style.TEXT))
	_slider(t, "Sensibilité horizontale", "pad_sens", Pad.SENS_MIN, Pad.SENS_MAX, 0.05, func(v: float) -> String: return "×%.2f" % v, func(v: float): Pad.set_look_sens_x(v))
	_slider(t, "Sensibilité verticale", "pad_sensy", Pad.SENS_MIN, Pad.SENS_MAX, 0.05, func(v: float) -> String: return "×%.2f" % v, func(v: float): Pad.set_look_sens_y(v))
	var curve := _option(Pad.CURVE_NAMES, func(i: int): Pad.set_curve(i))
	ctl["pad_curve"] = curve
	_row(t, "Courbe de réponse", curve)
	var inv := _check("Inverser l'axe vertical", func(v: bool): Pad.set_invert_y(v))
	ctl["pad_invert"] = inv
	_row(t, "Axe vertical", inv)
	_slider(t, "Zone morte du stick gauche", "pad_dzl", 0.05, 0.5, 0.01, func(v: float) -> String: return "%d %%" % roundi(v * 100.0), func(v: float): Pad.set_deadzone(true, v))
	_slider(t, "Zone morte du stick droit", "pad_dzr", 0.05, 0.5, 0.01, func(v: float) -> String: return "%d %%" % roundi(v * 100.0), func(v: float): Pad.set_deadzone(false, v))
	var vib := _check("Vibration (tirs reçus, coups, mort)", func(v: bool): Pad.set_vibration(v))
	ctl["pad_vib"] = vib
	_row(t, "Vibration", vib)
	_slider(t, "Intensité de la vibration", "pad_vibl", 0.0, 1.0, 0.05, func(v: float) -> String: return "%d %%" % roundi(v * 100.0), func(v: float):
		Pad.set_vibration_level(v)
		if v > 0.0 and not _pad_syncing:
			Pad.rumble(0.6, 0.4, 0.2))
	t.add_child(Style.bold("Boutons", Style.FS_BODY, Style.TEXT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	t.add_child(grid)
	for a in Pad.ACTIONS:
		var id: String = a["id"]
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 38)
		b.add_theme_font_override("font", Style.mono_font())
		b.pressed.connect(func(): begin_pad_capture(id))
		_row(grid, a["label"], b, 200)
		pad_buttons[id] = b
	t.add_child(Style.label("Fixes : sticks = déplacement et regard · croix directionnelle = navigation · Menu = pause", Style.FS_SMALL, Style.TEXT_3))
	pad_status = Style.label("", Style.FS_SMALL, Style.TEXT_2)
	t.add_child(pad_status)
	var reset := Button.new()
	reset.text = "Rétablir la manette par défaut"
	reset.custom_minimum_size = Vector2(320, 42)
	reset.pressed.connect(func():
		cancel_pad_capture(false)
		Pad.reset_pad()
		pad_status.text = "Commandes de la manette rétablies par défaut."
		_sync_pad())
	t.add_child(reset)
	ctl["pad_reset"] = reset
	Pad.pad_plugged.connect(func(_n: String, _c: bool, _w: bool): _sync_pad())
	Pad.device_changed.connect(func(_k: int): _sync_pad())


func begin_pad_capture(action: String) -> void:
	cancel_pad_capture(false)
	pad_capturing = action
	pad_capture_t = PAD_CAPTURE_SECONDS
	_sync_pad()
	pad_status.text = "Appuie sur le nouveau bouton pour « %s » (Échap ou %d s : annuler)." % [Pad.label_of(action), int(PAD_CAPTURE_SECONDS)]


func cancel_pad_capture(say := true) -> void:
	if pad_capturing == "":
		return
	pad_capturing = ""
	if say and pad_status != null:
		pad_status.text = "Saisie annulée."
	_sync_pad()


func try_assign_pad(action: String, b: Dictionary) -> String:
	# Retourne "reserved", "same", "assigned" ou "swapped:<action>" (jamais deux actions sur le même bouton).
	if int(Pad.bindings[action]["i"]) == int(b["i"]) and str(Pad.bindings[action]["k"]) == str(b["k"]):
		pad_capturing = ""
		pad_status.text = "Bouton inchangé."
		_sync_pad()
		return "same"
	var other: String = Pad.assign(action, b)
	pad_capturing = ""
	if other == "reserved":
		pad_status.text = "Ce bouton sert à la navigation (croix directionnelle, Menu) : choisis-en un autre."
		_sync_pad()
		return "reserved"
	if other == "":
		pad_status.text = "« %s » : %s." % [Pad.label_of(action), Pad.binding_text(b)]
	else:
		pad_status.text = "Échangé : « %s » = %s, « %s » = %s." % [Pad.label_of(action), Pad.binding_text(b), Pad.label_of(other), Pad.binding_text(Pad.bindings[other])]
	GameSettings.play_sfx("click")
	_sync_pad()
	return "assigned" if other == "" else "swapped:" + other


func _pad_event_binding(event: InputEvent) -> Dictionary:
	if event is InputEventJoypadButton and event.pressed:
		return {"k": "b", "i": event.button_index, "s": 1.0}
	if event is InputEventJoypadMotion and absf(event.axis_value) >= 0.7 and (event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT):
		return {"k": "a", "i": event.axis, "s": 1.0}
	return {}


func _sync_pad() -> void:
	if pad_info == null:
		return
	var names: Array = []
	for d in Pad.pads():
		names.append(Input.get_joy_name(int(d)))
	if Pad.test_pad_name != "":
		names = [Pad.test_pad_name]
	pad_info.text = ("Manette détectée : %s (%s). Les boutons ci-dessous s'affichent comme sur ta manette." % [", ".join(names), Pad.kind_name(Pad._pad_kind)]) if not names.is_empty() \
		else "Aucune manette détectée. Branche-la (USB ou Bluetooth) : le jeu la reconnaît tout de suite, sans redémarrer."
	for id in pad_buttons:
		var b: Button = pad_buttons[id]
		b.text = "Appuie sur un bouton…" if pad_capturing == id else Pad.binding_text(Pad.bindings[id])
	if ctl.has("pad_sens"):
		_pad_syncing = true
		_set_slider("pad_vibl", Pad.vibration_level)
		(ctl["pad_vib"] as CheckBox).set_pressed_no_signal(Pad.vibration)
		_pad_syncing = false
		_set_slider("pad_sens", Pad.look_sens)
		_set_slider("pad_sensy", Pad.look_sens_y)
		(ctl["pad_curve"] as OptionButton).select(Pad.curve)
		(ctl["pad_invert"] as CheckBox).set_pressed_no_signal(Pad.invert_y)
		_set_slider("pad_dzl", Pad.dz_left)
		_set_slider("pad_dzr", Pad.dz_right)


# ---------- réglage graphique automatique ----------

var auto_row: HBoxContainer
var auto_btn: Button
var auto_label: Label
var auto_choice: HBoxContainer
var auto_q: Node
var auto_target := 0


func _auto_clear_choice() -> void:
	for c in auto_choice.get_children():
		auto_choice.remove_child(c)
		c.queue_free()
	auto_choice.visible = false


func _auto_add_choice(text: String, cb: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = text
	if accent:
		b.theme_type_variation = "AccentButton"
	b.custom_minimum_size = Vector2(150, 40)
	b.pressed.connect(cb)
	auto_choice.add_child(b)
	auto_choice.visible = true
	return b


func _auto_pressed() -> void:
	if auto_q != null and auto_q.running:
		auto_q.cancel()
		return
	_auto_clear_choice()
	var lim: int = GameSettings.fps_limit
	if lim == 30 or lim == 60:
		auto_start(lim)
		return
	# « Illimitée » (ou 120/144) : il faut une cible pour savoir quoi viser
	auto_label.text = "Limite de FPS « %s » : quelle cible veux-tu tenir ?" % ("Illimitée" if lim == 0 else "%d FPS" % lim)
	var abort := func():
		_auto_clear_choice()
		auto_label.text = "Calibration annulée."
	var b30 := _auto_add_choice("Viser 30 FPS", func(): auto_start(30))
	var b60 := _auto_add_choice("Viser 60 FPS", func(): auto_start(60), true)
	_auto_add_choice("Annuler", abort)
	ctl["auto_30"] = b30
	ctl["auto_60"] = b60


func auto_start(tgt: int) -> bool:
	_auto_clear_choice()
	if auto_q == null:
		auto_q = AutoQualityScript.new()
		add_child(auto_q)
		auto_q.progress.connect(func(t: String): auto_label.text = t)
		auto_q.finished.connect(_auto_finished)
	auto_target = tgt
	var started: bool = auto_q.start(tgt)
	if started:
		auto_btn.text = "Annuler"
	return started


func _auto_finished(r: Dictionary) -> void:
	auto_btn.text = "Auto"
	auto_label.text = AutoQualityScript.describe(r)
	_sync_video()
	_auto_clear_choice()
	if r.get("cancelled", false) or r.has("reason"):
		return
	var keep := func():
		_auto_clear_choice()
		auto_label.text = "Réglage conservé : %s." % GameSettings.QUALITY[GameSettings.quality]["name"]
	var back := func():
		auto_q.revert()
		_sync_video()
		_auto_clear_choice()
		auto_label.text = "Retour au préréglage d'avant : %s." % GameSettings.QUALITY[GameSettings.quality]["name"]
	_auto_add_choice("Conserver", keep, true)
	_auto_add_choice("Revenir en arrière", back)


# ---------- onglet Vidéo ----------

func _build_video_tab() -> void:
	var t := _tab()
	t.name = "Vidéo"
	if Engine.has_method("is_embedded_in_editor") and bool(Engine.call("is_embedded_in_editor")):
		var warn := Style.wrap_label("Le jeu est lancé dans la vue « Game » de l'éditeur : le plein écran et la taille de la fenêtre sont ignorés ici. Désactive « Embed Game on Next Play » dans la barre de cette vue, puis relance : ces réglages s'appliqueront. La qualité graphique, la limite de FPS et le FOV fonctionnent déjà.", Style.FS_SMALL, Style.TEXT_2, 760)
		t.add_child(warn)
	var mode := _option(["Fenêtré", "Plein écran"], func(i: int): _video_change(func(): GameSettings.set_display_mode(i)))
	ctl["mode"] = mode
	_row(t, "Mode d'affichage", mode)
	var res := OptionButton.new()
	res.custom_minimum_size = Vector2(260, 40)
	res.item_selected.connect(func(i: int):
		var r: Vector2i = GameSettings.available_resolutions()[i]
		_video_change(func(): GameSettings.set_resolution(r)))
	ctl["res"] = res
	_row(t, "Résolution (fenêtre ou rendu 3D en plein écran)", res)
	var vs := _check("Activée", func(v: bool):
		GameSettings.set_vsync(v)
		_sync_fps_note())
	ctl["vsync"] = vs
	_row(t, "Synchronisation verticale", vs)
	var fps_items := []
	for f in GameSettings.FPS_OPTIONS:
		fps_items.append("Illimitée" if f == 0 else "%d FPS" % f)
	var fps := _option(fps_items, func(i: int):
		GameSettings.set_fps_limit(GameSettings.FPS_OPTIONS[i])
		if GameSettings.fps_limit == 0 and GameSettings.vsync:
			# la VSync plafonne aux Hz de l'écran : sans la couper, « Illimitée » ne changerait rien
			GameSettings.set_vsync(false)
			(ctl["vsync"] as CheckBox).set_pressed_no_signal(false)
			fps_auto_note = true
		_sync_fps_note())
	ctl["fps"] = fps
	_row(t, "Limite de FPS", fps)
	var note := Style.wrap_label("", Style.FS_SMALL, Style.TEXT_2, 760)
	ctl["fps_note"] = note
	t.add_child(note)
	var names := []
	for q in GameSettings.QUALITY:
		names.append(q["name"])
	var qual := _option(names, func(i: int):
		GameSettings.set_quality(i)
		_sync_video())
	ctl["quality"] = qual
	_row(t, "Préréglage graphique", qual)
	var desc := Style.wrap_label("", Style.FS_SMALL, Style.TEXT_2, 760)
	ctl["quality_desc"] = desc
	t.add_child(desc)
	# ---- réglage automatique (Auto)
	auto_row = HBoxContainer.new()
	auto_row.add_theme_constant_override("separation", Style.SP_12)
	auto_btn = Button.new()
	auto_btn.text = "Auto"
	auto_btn.theme_type_variation = "AccentButton"
	auto_btn.custom_minimum_size = Vector2(120, 42)
	auto_btn.pressed.connect(_auto_pressed)
	auto_row.add_child(auto_btn)
	auto_label = Style.wrap_label("Mesure ta machine et choisit le plus beau préréglage qui tient 30 ou 60 FPS.", Style.FS_SMALL, Style.TEXT_2, 560)
	auto_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_row.add_child(auto_label)
	t.add_child(auto_row)
	auto_choice = HBoxContainer.new()
	auto_choice.add_theme_constant_override("separation", Style.SP_12)
	auto_choice.visible = false
	t.add_child(auto_choice)
	ctl["auto"] = auto_btn
	_defaults_button(t, func():
		if not confirm_box.visible:
			snapshot = GameSettings.video_snapshot()
		var before: Dictionary = snapshot
		GameSettings.reset_video()
		_sync_video()
		if before != GameSettings.video_snapshot():
			_show_confirm())


func _video_change(change: Callable) -> void:
	if not confirm_box.visible:
		snapshot = GameSettings.video_snapshot()
	change.call()
	_sync_video()
	if snapshot != GameSettings.video_snapshot():
		_show_confirm()


func _show_confirm() -> void:
	confirm_time = CONFIRM_SECONDS
	confirm_box.visible = true
	ctl["confirm_keep"].grab_focus()


func _keep_video() -> void:
	confirm_box.visible = false
	snapshot = {}


func _revert_video() -> void:
	if not confirm_box.visible:
		return
	confirm_box.visible = false
	if not snapshot.is_empty():
		GameSettings.restore_video(snapshot)
	snapshot = {}
	_sync_video()


# ---------- onglet Audio ----------

func _build_audio_tab() -> void:
	var t := _tab()
	t.name = "Audio"
	var pct := func(v: float) -> String: return "%d %%" % roundi(v * 100.0)
	_slider(t, "Volume général", "vol_master", 0.0, 1.0, 0.01, pct, func(v: float): GameSettings.set_volume("master", v))
	_slider(t, "Musique", "vol_music", 0.0, 1.0, 0.01, pct, func(v: float): GameSettings.set_volume("music", v))
	_slider(t, "Effets sonores", "vol_sfx", 0.0, 1.0, 0.01, pct, func(v: float): GameSettings.set_volume("sfx", v))
	t.add_child(Style.wrap_label("La musique d'ambiance joue en continu : tu entends le changement tout de suite. Un petit bip confirme les réglages général et effets.", Style.FS_SMALL, Style.TEXT_2, 760))
	_defaults_button(t, func():
		GameSettings.reset_audio()
		_sync_audio())


# ---------- onglet Interface et souris ----------

func _build_ui_tab() -> void:
	var t := _tab()
	t.name = "Interface et souris"
	_slider(t, "Sensibilité de la souris", "sens", 0.2, 3.0, 0.05, func(v: float) -> String: return "×%.2f" % v, func(v: float): GameSettings.set_mouse_sens(v))
	var inv := _check("Inverser l'axe vertical", func(v: bool): GameSettings.set_invert_y(v))
	ctl["invert"] = inv
	_row(t, "Axe vertical", inv)
	_slider(t, "Taille du HUD", "hud", 0.8, 1.5, 0.05, func(v: float) -> String: return "%d %%" % roundi(v * 100.0), func(v: float): GameSettings.set_hud_scale(v))
	_slider(t, "Champ de vision (FOV)", "fov", 60.0, 110.0, 1.0, func(v: float) -> String: return "%d°" % roundi(v), func(v: float): GameSettings.set_fov(v))
	var cross := _check("Afficher le viseur", func(v: bool): GameSettings.set_crosshair(v))
	ctl["cross"] = cross
	_row(t, "Viseur", cross)
	var fpsb := _check("Afficher les FPS et les stats de rendu", func(v: bool): GameSettings.set_show_fps(v))
	ctl["fps_show"] = fpsb
	_row(t, "Statistiques", fpsb)
	var rm := _check("Mouvement réduit (sans glissement ni fondu)", func(v: bool): GameSettings.set_reduce_motion(v))
	ctl["reduce_motion"] = rm
	_row(t, "Animations", rm)
	var bob := _check("Léger balancement de la caméra en marchant", func(v: bool): GameSettings.set_camera_bob(v))
	ctl["camera_bob"] = bob
	_row(t, "Caméra", bob)
	_defaults_button(t, func():
		GameSettings.reset_ui()
		_sync_ui())


# ---------- synchronisation contrôles <- réglages ----------

func _sync_all() -> void:
	_sync_controls()
	_sync_pad()
	_sync_video()
	_sync_audio()
	_sync_ui()


func _sync_controls() -> void:
	for id in key_buttons:
		var b: Button = key_buttons[id]
		if capturing == id:
			b.text = "Appuie sur une touche…"
		else:
			b.text = GameSettings.keycode_text(int(GameSettings.bindings[id]))


func _sync_video() -> void:
	var mode: OptionButton = ctl["mode"]
	mode.select(GameSettings.display_mode)
	var res: OptionButton = ctl["res"]
	res.clear()
	var list := GameSettings.available_resolutions()
	for i in range(list.size()):
		res.add_item("%d × %d" % [list[i].x, list[i].y])
		if list[i] == GameSettings.resolution:
			res.select(i)
	res.disabled = false
	(ctl["vsync"] as CheckBox).set_pressed_no_signal(GameSettings.vsync)
	(ctl["fps"] as OptionButton).select(maxi(0, GameSettings.FPS_OPTIONS.find(GameSettings.fps_limit)))
	(ctl["quality"] as OptionButton).select(GameSettings.quality)
	_sync_fps_note()
	(ctl["quality_desc"] as Label).text = GameSettings.quality_description(GameSettings.quality)


func _sync_fps_note() -> void:
	var note: Label = ctl["fps_note"]
	var hz := DisplayServer.screen_get_refresh_rate() if DisplayServer.get_name() != "headless" else 60.0
	if GameSettings.vsync:
		note.text = "VSync active : les FPS sont plafonnés à la fréquence de ton écran (%d Hz), quelle que soit la limite choisie." % roundi(hz)
	elif GameSettings.fps_limit == 0:
		note.text = ("VSync désactivée automatiquement pour permettre des FPS illimités. " if fps_auto_note else "") + "FPS non limités (des déchirures d'image sont possibles)."
	else:
		note.text = "Limite appliquée : %d FPS." % GameSettings.fps_limit


func _set_slider(id: String, v: float) -> void:
	var s: HSlider = ctl[id]
	s.set_value_no_signal(v)
	(ctl[id + "_label"] as Label).text = (ctl[id + "_fmt"] as Callable).call(v)


func _sync_audio() -> void:
	_set_slider("vol_master", GameSettings.vol_master)
	_set_slider("vol_music", GameSettings.vol_music)
	_set_slider("vol_sfx", GameSettings.vol_sfx)


func _sync_ui() -> void:
	if ctl.has("reduce_motion"):
		(ctl["reduce_motion"] as CheckBox).set_pressed_no_signal(GameSettings.reduce_motion)
	_set_slider("sens", GameSettings.mouse_sens)
	_set_slider("hud", GameSettings.hud_scale)
	_set_slider("fov", GameSettings.fov)
	(ctl["invert"] as CheckBox).set_pressed_no_signal(GameSettings.invert_y)
	(ctl["cross"] as CheckBox).set_pressed_no_signal(GameSettings.crosshair)
	(ctl["fps_show"] as CheckBox).set_pressed_no_signal(GameSettings.show_fps)
	(ctl["camera_bob"] as CheckBox).set_pressed_no_signal(GameSettings.camera_bob)
