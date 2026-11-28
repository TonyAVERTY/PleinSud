extends Node
# Manette : détection du type (Xbox, PlayStation, générique), actions de l'Input Map, réattribution,
# glyphes selon le périphérique réellement utilisé, branchement et débranchement à chaud.
# Les boutons sont ceux de l'API de manette de Godot (table SDL) : DualShock 4, DualSense, Xbox et la plupart
# des manettes génériques arrivent avec les mêmes indices ; l'onglet « Manette » corrige les autres.

signal device_changed(kind: int)               # clavier/souris ↔ manette, ou autre type de manette : glyphes à rafraîchir
signal pad_plugged(pad_name: String, connected: bool, was_active: bool)
signal pad_bindings_changed

const KEYBOARD := 0
const XBOX := 1
const PLAYSTATION := 2
const GENERIC := 3

const MOVE_AXES := {"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0]}
const LOOK_AXES := {"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0]}

# Actions réattribuables. « b » = bouton, « a » = axe (gâchette).
const ACTIONS := [
	{"id": "interact", "label": "Interagir", "default": {"k": "b", "i": JOY_BUTTON_X, "s": 1.0}},
	{"id": "jump", "label": "Sauter", "default": {"k": "b", "i": JOY_BUTTON_A, "s": 1.0}},
	{"id": "sprint", "label": "Sprinter", "default": {"k": "b", "i": JOY_BUTTON_LEFT_STICK, "s": 1.0}},
	{"id": "crouch", "label": "S'accroupir (maintenir)", "default": {"k": "b", "i": JOY_BUTTON_B, "s": 1.0}},
	{"id": "attack", "label": "Frapper", "default": {"k": "a", "i": JOY_AXIS_TRIGGER_RIGHT, "s": 1.0}},
	{"id": "toggle_phone", "label": "Téléphone", "default": {"k": "b", "i": JOY_BUTTON_Y, "s": 1.0}},
	{"id": "toggle_map", "label": "Carte (afficher / masquer)", "default": {"k": "b", "i": JOY_BUTTON_DPAD_UP, "s": 1.0}},
	{"id": "map_full", "label": "Carte agrandie", "default": {"k": "b", "i": JOY_BUTTON_DPAD_DOWN, "s": 1.0}},
	{"id": "view", "label": "Changer de vue", "default": {"k": "b", "i": JOY_BUTTON_BACK, "s": 1.0}},
	{"id": "slot_prev", "label": "Objet précédent", "default": {"k": "b", "i": JOY_BUTTON_LEFT_SHOULDER, "s": 1.0}},
	{"id": "slot_next", "label": "Objet suivant", "default": {"k": "b", "i": JOY_BUTTON_RIGHT_SHOULDER, "s": 1.0}},
]
# Haut et Bas de la croix servent aussi à la carte en jeu (Haut = afficher/masquer, Bas = carte agrandie) : réattribuables.
# Dans les menus ils naviguent toujours (ui_up / ui_down ajoutés à part).
const RESERVED_BUTTONS := [JOY_BUTTON_START, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_GUIDE]
const SWITCH_COOLDOWN := 0.35         # pas d'aller-retour de glyphes : au moins 0,35 s entre deux changements
const STICK_USE := 0.6                # un stick doit dépasser ce seuil pour compter comme « manette utilisée »
const RESET_HOLD := 3.0               # Retour + Menu maintenus : réinitialise la manette (secours après un mauvais remappage)

var bindings := {}                    # action -> {"k","i","s"}
var look_sens := 1.0                  # sensibilité horizontale (0,3 à 4)
var look_sens_y := 1.0                # sensibilité verticale (0,3 à 4)
var curve := 0                        # 0 progressive (précision au centre), 1 linéaire
const CURVE_NAMES := ["Progressive (précise au centre)", "Linéaire (directe)"]
const SENS_MIN := 0.3
const SENS_MAX := 4.0
var invert_y := false
var dz_left := 0.2
var dz_right := 0.15
var kind := KEYBOARD                  # périphérique réellement utilisé pour les glyphes
var test_pad_name := ""               # tests : nom de manette simulé
var vibration := true                 # retour de vibration (coups, tirs, mort)
var vibration_level := 1.0            # intensité 0 à 1
var last_rumble := {}                 # dernier retour demandé (tests et diagnostic)
var rumble_count := 0
var test_combo := false               # tests : Retour + Menu maintenus
var _added: Array = []                # événements ajoutés par ce module : [action, event]
var _cooldown := 0.0
var _reset_t := 0.0
var _pad_kind := GENERIC


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_defaults()
	_load()
	Input.joy_connection_changed.connect(_on_joy)
	GameSettings.bindings_changed.connect(apply)
	apply()
	_pad_kind = _classify(_first_pad_name())


func _defaults() -> void:
	for a in ACTIONS:
		bindings[a["id"]] = (a["default"] as Dictionary).duplicate()
	look_sens = 1.0
	look_sens_y = 1.0
	curve = 0
	invert_y = false
	dz_left = 0.2
	dz_right = 0.15
	vibration = true
	vibration_level = 1.0


# ---------- actions de l'Input Map ----------

func _event_for(b: Dictionary) -> InputEvent:
	if str(b["k"]) == "a":
		var m := InputEventJoypadMotion.new()
		m.device = -1
		m.axis = int(b["i"])
		m.axis_value = float(b.get("s", 1.0))
		return m
	var e := InputEventJoypadButton.new()
	e.device = -1
	e.button_index = int(b["i"])
	return e


func _add(action: String, ev: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_add_event(action, ev)
	_added.append([action, ev])


func apply() -> void:
	# Retire les événements manette posés auparavant (les touches et la souris ne sont jamais touchées), puis les repose.
	for pair in _added:
		if InputMap.has_action(pair[0]):
			InputMap.action_erase_event(pair[0], pair[1])
	_added.clear()
	for a in ACTIONS:
		_add(a["id"], _event_for(bindings[a["id"]]))
	for act in MOVE_AXES:
		var d: Array = MOVE_AXES[act]
		_add(act, _event_for({"k": "a", "i": d[0], "s": d[1]}))
	for act in LOOK_AXES:
		var d2: Array = LOOK_AXES[act]
		_add(act, _event_for({"k": "a", "i": d2[0], "s": d2[1]}))
	# navigation des menus : croix directionnelle et stick gauche, A = valider, B = retour
	for pair in [["ui_up", JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0],
			["ui_left", JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0]]:
		_add(pair[0], _event_for({"k": "b", "i": pair[1]}))
		_add(pair[0], _event_for({"k": "a", "i": pair[2], "s": pair[3]}))
	_add("ui_accept", _event_for({"k": "b", "i": JOY_BUTTON_A}))
	_add("ui_cancel", _event_for({"k": "b", "i": JOY_BUTTON_B}))
	var start := InputEventJoypadButton.new()
	start.device = -1
	start.button_index = JOY_BUTTON_START
	_add("pause", start)
	for a in ACTIONS:
		if str(bindings[a["id"]]["k"]) == "a":
			InputMap.action_set_deadzone(a["id"], 0.5)      # gâchette : moitié de course avant de compter
	for act in MOVE_AXES:
		InputMap.action_set_deadzone(act, dz_left)
	for act in LOOK_AXES:
		InputMap.action_set_deadzone(act, dz_right)
	pad_bindings_changed.emit()


func look_vector() -> Vector2:
	# Rotation demandée par le stick droit, avec courbe progressive (précision au centre, vitesse au bord).
	var v := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if v == Vector2.ZERO:
		return v
	var m := v.length()
	var shaped := v / m * (m * m if curve == 0 else m)
	return Vector2(shaped.x * look_sens, shaped.y * look_sens_y * (-1.0 if invert_y else 1.0))


# ---------- réattribution ----------

func binding_text(b: Dictionary) -> String:
	return _button_name(b, kind if kind != KEYBOARD else _pad_kind)


func glyph(action: String) -> String:
	# Texte du bouton de l'action pour le type de manette en cours (vide si l'action n'a pas de bouton).
	if action == "pause":
		return _button_name({"k": "b", "i": JOY_BUTTON_START}, _shown_kind())
	if action == "ui_accept":
		return _button_name({"k": "b", "i": JOY_BUTTON_A}, _shown_kind())
	if action == "ui_cancel":
		return _button_name({"k": "b", "i": JOY_BUTTON_B}, _shown_kind())
	if not bindings.has(action):
		return ""
	return _button_name(bindings[action], _shown_kind())


func joy_name(button_index: int) -> String:
	# nom du bouton physique pour le type de manette en cours (Y → Triangle sur PlayStation)
	return _button_name({"k": "b", "i": button_index}, _shown_kind())


func _shown_kind() -> int:
	return kind if kind != KEYBOARD else _pad_kind


func _button_name(b: Dictionary, k: int) -> String:
	var i := int(b["i"])
	if str(b["k"]) == "a":
		if i == JOY_AXIS_TRIGGER_LEFT:
			return {XBOX: "LT", PLAYSTATION: "L2"}.get(k, "Gâchette gauche")
		if i == JOY_AXIS_TRIGGER_RIGHT:
			return {XBOX: "RT", PLAYSTATION: "R2"}.get(k, "Gâchette droite")
		return "Axe %d" % i
	if k == XBOX:
		var nx := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
			JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_BACK: "Vue", JOY_BUTTON_START: "Menu", JOY_BUTTON_LEFT_STICK: "L3",
			JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_DPAD_UP: "Haut", JOY_BUTTON_DPAD_DOWN: "Bas", JOY_BUTTON_DPAD_LEFT: "Gauche", JOY_BUTTON_DPAD_RIGHT: "Droite"}
		return nx.get(i, "Bouton %d" % (i + 1))
	if k == PLAYSTATION:
		var np := {JOY_BUTTON_A: "Croix", JOY_BUTTON_B: "Rond", JOY_BUTTON_X: "Carré", JOY_BUTTON_Y: "Triangle", JOY_BUTTON_LEFT_SHOULDER: "L1",
			JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_LEFT_STICK: "L3",
			JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_DPAD_UP: "Haut", JOY_BUTTON_DPAD_DOWN: "Bas", JOY_BUTTON_DPAD_LEFT: "Gauche", JOY_BUTTON_DPAD_RIGHT: "Droite"}
		return np.get(i, "Bouton %d" % (i + 1))
	return "Bouton %d" % (i + 1)


func action_using(b: Dictionary, except := "") -> String:
	for a in ACTIONS:
		var o: Dictionary = bindings[a["id"]]
		if a["id"] != except and str(o["k"]) == str(b["k"]) and int(o["i"]) == int(b["i"]):
			return a["id"]
	return ""


func label_of(action: String) -> String:
	for a in ACTIONS:
		if a["id"] == action:
			return a["label"]
	return action


func assign(action: String, b: Dictionary) -> String:
	# Réattribue un bouton. Retourne "" si accepté, "reserved" si le bouton est réservé à la navigation,
	# sinon l'identifiant de l'action avec laquelle les boutons ont été échangés (aucune action ne reste sans bouton).
	if str(b["k"]) == "b" and RESERVED_BUTTONS.has(int(b["i"])):
		return "reserved"
	var other := action_using(b, action)
	if other != "":
		bindings[other] = (bindings[action] as Dictionary).duplicate()
	bindings[action] = {"k": str(b["k"]), "i": int(b["i"]), "s": float(b.get("s", 1.0))}
	apply()
	save_soon()
	return other


func reset_pad() -> void:
	_defaults()
	apply()
	save_soon()
	device_changed.emit(kind)


# ---------- persistance (même fichier que les réglages, section [gamepad]) ----------

func save_soon() -> void:
	GameSettings.save_soon()


func write_to(c: ConfigFile) -> void:
	for a in ACTIONS:
		var b: Dictionary = bindings[a["id"]]
		c.set_value("gamepad", a["id"], "%s:%d:%d" % [b["k"], int(b["i"]), int(signf(float(b.get("s", 1.0))))])
	c.set_value("gamepad", "look_sens", look_sens)
	c.set_value("gamepad", "look_sens_y", look_sens_y)
	c.set_value("gamepad", "curve", curve)
	c.set_value("gamepad", "invert_y", invert_y)
	c.set_value("gamepad", "dz_left", dz_left)
	c.set_value("gamepad", "dz_right", dz_right)
	c.set_value("gamepad", "vibration", vibration)
	c.set_value("gamepad", "vibration_level", vibration_level)


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(GameSettings.cfg_path) != OK:
		return
	for a in ACTIONS:
		var raw := str(c.get_value("gamepad", a["id"], ""))
		var parts := raw.split(":")
		if parts.size() == 3 and (parts[0] == "b" or parts[0] == "a"):
			bindings[a["id"]] = {"k": parts[0], "i": int(parts[1]), "s": float(parts[2])}
	# jamais deux actions sur le même bouton, jamais un bouton réservé : sinon retour aux défauts
	var seen := {}
	for a in ACTIONS:
		var b: Dictionary = bindings[a["id"]]
		var key := "%s%d" % [b["k"], int(b["i"])]
		if seen.has(key) or (str(b["k"]) == "b" and RESERVED_BUTTONS.has(int(b["i"]))):
			_defaults()
			break
		seen[key] = true
	look_sens = clampf(float(c.get_value("gamepad", "look_sens", 1.0)), SENS_MIN, SENS_MAX)
	look_sens_y = clampf(float(c.get_value("gamepad", "look_sens_y", look_sens)), SENS_MIN, SENS_MAX)     # ancien fichier : même valeur
	curve = clampi(int(c.get_value("gamepad", "curve", 0)), 0, 1)
	invert_y = bool(c.get_value("gamepad", "invert_y", false))
	dz_left = clampf(float(c.get_value("gamepad", "dz_left", 0.2)), 0.05, 0.5)
	dz_right = clampf(float(c.get_value("gamepad", "dz_right", 0.15)), 0.05, 0.5)
	vibration = bool(c.get_value("gamepad", "vibration", true))
	vibration_level = clampf(float(c.get_value("gamepad", "vibration_level", 1.0)), 0.0, 1.0)


func set_look_sens(v: float) -> void:
	# règle les deux axes d'un coup (la valeur horizontale sert de référence)
	look_sens = clampf(v, SENS_MIN, SENS_MAX)
	look_sens_y = look_sens
	save_soon()


func set_look_sens_x(v: float) -> void:
	look_sens = clampf(v, SENS_MIN, SENS_MAX)
	save_soon()


func set_look_sens_y(v: float) -> void:
	look_sens_y = clampf(v, SENS_MIN, SENS_MAX)
	save_soon()


func set_curve(i: int) -> void:
	curve = clampi(i, 0, 1)
	save_soon()


func set_invert_y(v: bool) -> void:
	invert_y = v
	save_soon()


func set_deadzone(left: bool, v: float) -> void:
	if left:
		dz_left = clampf(v, 0.05, 0.5)
	else:
		dz_right = clampf(v, 0.05, 0.5)
	apply()
	save_soon()


# ---------- vibration ----------

func set_vibration(on: bool) -> void:
	vibration = on
	if not on:
		stop_rumble()
	save_soon()


func set_vibration_level(v: float) -> void:
	vibration_level = clampf(v, 0.0, 1.0)
	save_soon()


func rumble(strong: float, weak: float, seconds: float) -> bool:
	# Fait vibrer la manette utilisée (moteur lourd « strong », léger « weak »). Sans effet au clavier ou si désactivé.
	if not vibration or vibration_level <= 0.0 or not pad_active():
		return false
	var s := clampf(strong * vibration_level, 0.0, 1.0)
	var w := clampf(weak * vibration_level, 0.0, 1.0)
	last_rumble = {"strong": s, "weak": w, "seconds": seconds}
	rumble_count += 1
	for d in pads():
		Input.start_joy_vibration(int(d), w, s, seconds)
	return true


func stop_rumble() -> void:
	for d in pads():
		Input.stop_joy_vibration(int(d))


func rumble_hit(amount: float, shot: bool) -> void:
	# Tir reçu : coup sec et lourd. Autre dégât : proportionnel (un demi-cœur léger, un couteau ou plus nettement plus fort).
	if shot:
		rumble(1.0, 0.7, 0.4)
	else:
		var k := clampf(amount / 2.0, 0.25, 1.0)
		rumble(0.9 * k, 0.5 * k, 0.15 + 0.2 * k)


# ---------- périphérique actif, type de manette, branchement à chaud ----------

func pads() -> Array:
	return Input.get_connected_joypads()


func pad_present() -> bool:
	return test_pad_name != "" or not pads().is_empty()


func pad_active() -> bool:
	return kind != KEYBOARD


func _first_pad_name() -> String:
	if test_pad_name != "":
		return test_pad_name
	var p := pads()
	return Input.get_joy_name(int(p[0])) if not p.is_empty() else ""


func _classify(pad_name: String) -> int:
	var n := pad_name.to_lower()
	if n == "":
		return GENERIC
	for w in ["xbox", "x-box", "xinput", "microsoft"]:
		if n.contains(w):
			return XBOX
	for w in ["dualsense", "dualshock", "ps5", "ps4", "ps3", "playstation", "sony", "wireless controller"]:
		if n.contains(w):
			return PLAYSTATION
	return GENERIC


func kind_name(k: int) -> String:
	return ["Clavier et souris", "Manette Xbox", "Manette PlayStation", "Manette générique"][k]


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	# secours : Retour + Menu maintenus remet la manette à zéro (utile après un mauvais remappage)
	if test_combo or (Input.is_joy_button_pressed(_dev(), JOY_BUTTON_BACK) and Input.is_joy_button_pressed(_dev(), JOY_BUTTON_START)):
		_reset_t += delta
		if _reset_t >= RESET_HOLD:
			_reset_t = -999.0
			reset_pad()
			pad_plugged.emit("Commandes de la manette réinitialisées.", true, false)
	else:
		_reset_t = 0.0


func _dev() -> int:
	var p := pads()
	return int(p[0]) if not p.is_empty() else 0


func _set_kind(k: int) -> void:
	if k == kind:
		return
	if _cooldown > 0.0:
		return
	kind = k
	_cooldown = SWITCH_COOLDOWN
	device_changed.emit(kind)


func _input(event: InputEvent) -> void:
	# Le périphérique « actif » ne change que sur une vraie action : un stick qui dérive ou un léger tremblement de souris ne comptent pas.
	if event is InputEventJoypadButton and event.pressed:
		_pad_kind = _classify(Input.get_joy_name(event.device) if test_pad_name == "" else test_pad_name)
		_set_kind(_pad_kind)
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= STICK_USE:
		_pad_kind = _classify(Input.get_joy_name(event.device) if test_pad_name == "" else test_pad_name)
		_set_kind(_pad_kind)
	elif (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		_set_kind(KEYBOARD)
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() >= 6.0:
		_set_kind(KEYBOARD)


func _on_joy(device: int, connected: bool) -> void:
	var nm := Input.get_joy_name(device)
	var was := kind != KEYBOARD
	if connected:
		_pad_kind = _classify(nm)
		pad_plugged.emit(nm if nm != "" else "manette", true, false)
	else:
		if pads().is_empty() and kind != KEYBOARD:
			_cooldown = 0.0
			_set_kind(KEYBOARD)
		pad_plugged.emit(nm if nm != "" else "manette", false, was)


func hint_key(action: String, kb_text: String) -> String:
	# Texte d'une touche d'aide : le glyphe de la manette si on joue à la manette, sinon la touche du clavier.
	if pad_active():
		var g := glyph(action)
		if g != "":
			return g
	return kb_text
