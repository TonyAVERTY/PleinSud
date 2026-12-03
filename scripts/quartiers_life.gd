class_name QuartiersLife
extends Node
# Vie des autres quartiers, chacun avec son rythme. Comme GaresLife, ce metteur en scène ne déplace personne :
# il donne des routines au pilote de la vie de rue (street_life.gd) selon l'heure, et la vie continue même
# quand le joueur est ailleurs (suivi simplifié du pilote).
#
#   Charles-de-Gaulle : le marché se replie étal par étal, Nino apporte le matériel, le public arrive pour le concert.
#   République : on attend sous l'abribus, on se lève quand le bus arrive ; les quais : flâneurs, accoudés au parapet.
#   Sainte-Anne : la terrasse se remplit par petits groupes, puis se vide table par table ; un serveur va et vient.

const Transit := preload("res://scripts/transit.gd")
const FACE_E := -PI / 2.0
const FACE_W := PI / 2.0
const FACE_N := PI          # vers +z
const FACE_S := 0.0         # vers -z

# --- Charles-de-Gaulle (origine x = 200)
const CDG_X := 200.0
const FOLD_START := 16.0 * 60.0 + 5.0      # premier étal replié à 16 h 05, puis un toutes les dix minutes
const FOLD_STEP := 10.0
const STAGE_FROM := 16.0 * 60.0            # scène montée, Nino au travail
const AUDIENCE_FROM := 16.0 * 60.0 + 40.0
const AUDIENCE_LEAVE := 22.0 * 60.0 + 30.0
const NINO_UNTIL := 23.0 * 60.0
const CDG_METRO_TOP := Vector3(182.7, 0.0, 12.0)
const CDG_METRO_LOW := Vector3(180.0, -1.75, 12.0)
const CRATES := Vector3(216.9, 0.0, -5.2)
const STAGE_FRONT := Vector3(212.0, 0.0, -6.0)
const STAGE_SIDE := Vector3(216.4, 0.0, -6.6)
# --- République (origine x = 400)
const STOP := Vector3(386.0, 0.0, -9.0)
const BUS_Z := -11.8
const BUS_STOP_X := 382.7                   # centre du bus à l'arrêt (porte avant face à l'abribus)
const BUS_DOOR := Vector3(386.0, 0.0, -10.25)
const REP_METRO_TOP := Vector3(417.6, 0.0, 14.0)
const REP_DOORS := [Vector3(385.6, 0.0, -15.45), Vector3(414.6, 0.0, -15.45)]
# --- Sainte-Anne (origine x = 600)
const SA_METRO_TOP := Vector3(600.0, 0.0, 12.9)
const SA_METRO_LOW := Vector3(600.0, -1.75, 15.5)
const CAFE_DOOR := Vector3(586.4, 0.0, -15.0)
const SA_EDGES := [Vector3(579.0, 0.0, 3.0), Vector3(621.0, 0.0, 3.0)]

var game: Node
var life: StreetLife
var paused := false
var stage_log: Array = []           # ce qui s'est passé (tests, journal du quartier)
var _merchants: Array = []          # clés, une par étal
var _nino_rolling := false
var _folded := [3, 3, 3, 3, 3]      # 0 ouvert, 1 marchandise rangée, 2 auvent replié, 3 étal parti
var _audience: Array = []
var _spots: Array = []              # places devant la scène, une par spectateur
var _spot_of := {}
var kind_of := {}                   # modèle de chaque passant du quartier (pour dire « une passante » ou « un passant »)
var _aud_next := 0.0
var _nino_at := ""                  # quartier où se trouve Nino ("" = sa place à Sainte-Anne)
var bus: Node3D
var bus_state := "away"             # away | arrive | stop | leave
var _bus_t := 30.0
var _bus_x := 365.0
var _bus_v := 0.0
var _waiters: Array = []
var _riders: Array = []
var _tables: Array = []             # [{centre, sièges: [pos], libre: bool}]
var _groups: Array = []             # [{membres, table, t, phase}]
var _guests: Array = []
var _group_t := 8.0
var _chat_t := 0.0
var _waiter_t := 5.0


func setup(g: Node) -> void:
	game = g
	life = g.life
	_setup_cdg()
	_setup_republique()
	_setup_sainte_anne()


func _hide_static(n: Node3D) -> void:
	n.visible = false
	for c in n.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 0


func _strollers(zone: String, routine_for: Callable) -> void:
	# Les passants immobiles du quartier deviennent des flâneurs pilotés.
	var r = game.world.rennes
	for k in r.extras.keys():
		var key := str(k)
		if not key.begins_with("foule_") or r.crowd_eve.has(r.extras[k]):
			continue
		var n: Node3D = r.extras[k]
		if Transit.zone_at(n.global_position) != zone:
			continue
		life.adopt(key, n, "flaneur", routine_for.call(n.global_position), {"zone": zone, "vmax": randf_range(0.85, 1.15)})


# ---------------------------------------------------------------- Charles-de-Gaulle

func _setup_cdg() -> void:
	var r = game.world.rennes
	for n in r.crowd_eve:
		_hide_static(n)              # le public statique est remplacé par des spectateurs qui arrivent
	var kinds := ["crowd_0", "crowd_3", "crowd_6", "crowd_5", "crowd_2"]
	for i in range(5):
		var k := "pieton_cdg_m%d" % i
		var sx := CDG_X - 16.0 + i * 4.2
		game.spawn_pedestrian(k, kinds[i], Vector3(sx, 0, -9.3), FACE_N, "flaneur", [{"park": true}], {"zone": "cdg"})
		_merchants.append(k)
		kind_of[k] = kinds[i]
	var ak := ["crowd_1", "crowd_2", "crowd_7", "crowd_4", "crowd_5", "crowd_0", "crowd_3", "crowd_6", "crowd_1", "crowd_4", "crowd_7", "crowd_2"]
	for row in range(3):
		for col in range(7):
			_spots.append(Vector3(CDG_X + 5.5 + col * 1.5 + (0.75 if row % 2 == 1 else 0.0), 0, -4.6 + row * 1.25))
	for i in range(12):
		var k2 := "pieton_cdg_s%d" % i
		game.spawn_pedestrian(k2, ak[i], CDG_METRO_TOP, FACE_E, "flaneur", [{"park": true}], {"zone": "cdg"})
		_audience.append(k2)
		kind_of[k2] = ak[i]
	_strollers("cdg", func(p: Vector3) -> Array:
		var r2: Array = []
		for j in range(4):
			var sx2 := CDG_X - 16.0 + float(randi() % 5) * 4.2 + randf_range(-0.8, 0.8)
			r2.append({"to": Vector3(sx2, 0, -6.7), "act": "look", "face": FACE_S, "dur": Vector2(3, 8), "label": "regarde un étal"})
		r2.append({"to": Vector3(CDG_X + randf_range(-14, 14), 0, randf_range(2, 9)), "act": "idle", "dur": Vector2(4, 10), "label": "flâne sur l'esplanade"})
		return r2)


func _merchant_routine(i: int) -> Array:
	var sx := CDG_X - 16.0 + i * 4.2
	return [
		{"to": Vector3(sx - 0.6, 0, -9.3), "act": "gesture:g_hand_out", "face": FACE_N, "dur": Vector2(4, 8), "label": "sert un client"},
		{"to": Vector3(sx + 0.7, 0, -9.3), "act": "gesture:g_count_money", "face": FACE_N, "dur": Vector2(3, 6), "label": "rend la monnaie"},
		{"to": Vector3(sx, 0, -9.3), "act": "gesture:ual_interact", "face": FACE_N, "dur": Vector2(4, 7), "label": "arrange son étal"},
	]


func _update_cdg() -> void:
	var r = game.world.rennes
	var m := fposmod(game.minutes, 1440.0)
	var market := m >= 12.0 * 60.0 and m < FOLD_START + FOLD_STEP * 4.0 + 6.0
	r.directed = true                  # rennes ne bascule plus marché et concert d'un coup : c'est la transition qui le fait
	r.event_day.visible = market
	r.event_eve.visible = m >= STAGE_FROM or m < 60.0
	for i in range(5):
		var st: Node3D = r.stalls[i]
		var k: String = _merchants[i]
		var fold: float = FOLD_START + FOLD_STEP * i
		var want := 3
		if market:
			if m < fold - 4.0:
				want = 0
			elif m < fold:
				want = 1
			elif m < fold + 3.0:
				want = 2
		if want != _folded[i]:
			_fold(i, st, k, want)


func _fold(i: int, st: Node3D, k: String, want: int) -> void:
	var step: bool = want == _folded[i] + 1 and game.zone == "cdg"      # une étape vue en direct (pas un rattrapage d'heure)
	_folded[i] = want
	st.visible = want < 3
	st.get_node("Marchandise").visible = want == 0
	for c in st.get_children():
		if c.name.begins_with("Auvent") or c.name.begins_with("Montant"):
			c.visible = want < 2
	var sx := CDG_X - 16.0 + i * 4.2
	match want:
		0:
			life.set_routine(k, [{"from": Vector3(sx, 0, -9.3), "yaw": FACE_N, "from_label": "tient son étal", "to": Vector3(sx, 0, -9.3), "act": "idle", "dur": 1.0}] + _merchant_routine(i))
		1:
			life.push_task(k, {"to": Vector3(sx, 0, -9.2), "act": "gesture:ual_pickup", "face": FACE_N, "dur": 3.5, "label": "range ses cagettes"})
			if step:
				game.sounds.play_at("cagette", Vector3(sx, 0.4, -9.6), -3.0, 1.4)
				game.sounds.play_at("cagette", Vector3(sx + 0.4, 0.4, -9.6), -5.0, 2.7)
			stage_log.append("étal %d : marchandise rangée" % i)
		2:
			life.push_task(k, {"to": Vector3(sx - 1.3, 0, -9.3), "act": "gesture:g_take", "face": FACE_E, "dur": 3.0, "label": "replie l'auvent"})
			if step:
				game.sounds.play_at("rideau", Vector3(sx, 2.1, -9.9), 0.0, 1.0, 5.0)
			stage_log.append("étal %d : auvent replié" % i)
		3:
			life.set_routine(k, [{"to": CDG_METRO_TOP, "act": "descend", "dir": Vector3(-1, 0, 0), "len": 2.6, "drop": 1.75, "dur": 2.0, "face": FACE_W, "label": "s'en va, son étal replié"}, {"park": true}])
			if step and life.has(k):
				# il part en tirant son diable : les roulettes le suivent jusqu'au métro
				var ag = life.get_agent(k)
				game.sounds.attach("roulettes", ag.node, -9.0, func(): return not life.has(k) or ag.phase != "go", 40.0, 0.6)
			stage_log.append("étal %d : parti" % i)


func _update_audience() -> void:
	var m := fposmod(game.minutes, 1440.0)
	var concert = game.concert
	var on: bool = m >= AUDIENCE_FROM and m < AUDIENCE_LEAVE and not (concert != null and concert.over_today())
	if on and m >= _aud_next:
		_aud_next = m + randf_range(1.5, 3.5)
		for k in _audience:
			if life.is_parked(k):
				var free: Array = _spots.filter(func(sp): return not _spot_of.values().has(sp))
				if free.is_empty():
					break
				var spot: Vector3 = free[randi() % mini(free.size(), 7)]      # les premiers arrivés prennent les places de devant
				_spot_of[k] = spot
				var from_metro := randf() < 0.6
				var start: Dictionary = {"from": CDG_METRO_LOW, "rise_to": CDG_METRO_TOP, "yaw": FACE_E, "from_label": "arrive en métro"} if from_metro else {"from": Vector3(CDG_X + 21.5, 0, randf_range(-2, 8)), "yaw": FACE_W, "from_label": "arrive à pied"}
				start["to"] = spot
				start["act"] = "look"
				start["face"] = FACE_S + randf_range(-0.25, 0.25)
				start["dur"] = 1.0e6
				start["label"] = "attend le concert" if m < 17.0 * 60.0 else "regarde le concert"
				life.set_routine(k, [start])
				stage_log.append("un spectateur arrive")
				break
	if (m >= AUDIENCE_LEAVE or m < 12.0 * 60.0 or (concert != null and concert.over_today())) and not (concert != null and concert.busy()):
		for k in _audience:
			if not life.is_parked(k) and not str(life.get_agent(k).task().get("label", "")).begins_with("repart"):
				if randf() < 0.02:
					_spot_of.erase(k)
					life.set_routine(k, [{"to": CDG_METRO_TOP, "act": "descend", "dir": Vector3(-1, 0, 0), "len": 2.6, "drop": 1.75, "dur": 2.0, "face": FACE_W, "label": "repart après le concert"}, {"park": true}])


func _update_nino() -> void:
	# De 16 h à 23 h, Nino est à Charles-de-Gaulle : il apporte le matériel, puis tient le bord de scène.
	var m := fposmod(game.minutes, 1440.0)
	var want := "cdg" if m >= STAGE_FROM and m < NINO_UNTIL else ""
	var r = game.world.rennes
	if not r.extras.has("nino"):
		return
	var n: Node3D = r.extras["nino"]
	if want != _nino_at:
		_nino_at = want
		if want == "cdg":
			n.reparent(r.roots["cdg"])
			n.global_position = CDG_METRO_TOP + Vector3(0.6, 0, 0.0)
			life.adopt("nino", n, "presse", [], {"zone": "cdg"})
			life.set_routine("nino", _nino_carry())
			stage_log.append("Nino arrive avec le matériel")
		else:
			life.release("nino")
			n.reparent(r.roots["sainte_anne"])
			n.global_position = Vector3(592.0, 0.0, 9.0)
			n.rotation.y = 0.0
			stage_log.append("Nino rentre à Sainte-Anne")
	var held: bool = game.concert != null and game.concert.holds_nino()      # le concert lui donne son rôle
	if _nino_at == "cdg" and not held and m >= 17.0 * 60.0 and life.has("nino") and str(life.get_agent("nino").task().get("label", "")) != "tient le bord de scène":
		life.set_routine("nino", [{"to": STAGE_SIDE, "act": "gesture:g_wave", "face": FACE_N, "dur": 1.0e6, "label": "tient le bord de scène"}])


func _nino_wheels() -> void:
	# Nino apporte le matériel sur un diable : roulettes pendant le trajet des caisses à la scène
	if game.zone != "cdg" or not life.has("nino"):
		return
	var ag = life.get_agent("nino")
	if ag.phase != "go" or str(ag.task().get("label", "")) != "pose le matériel sur scène" or _nino_rolling:
		return
	_nino_rolling = true
	game.sounds.attach("roulettes", ag.node, -8.0, func():
		var done: bool = not life.has("nino") or ag.phase != "go"
		if done:
			_nino_rolling = false
		return done, 30.0, 0.5)


func _nino_carry() -> Array:
	return [
		{"to": CRATES, "act": "gesture:ual_pickup", "face": FACE_E, "dur": 2.4, "label": "prend une caisse"},
		{"to": STAGE_FRONT, "act": "gesture:g_take", "face": FACE_S, "dur": 2.6, "label": "pose le matériel sur scène"},
		{"to": CRATES + Vector3(0, 0, 0.6), "act": "gesture:ual_pickup", "face": FACE_E, "dur": 2.4, "label": "prend un câble"},
		{"to": STAGE_FRONT + Vector3(-2.5, 0, 0), "act": "gesture:ual_interact", "face": FACE_S, "dur": 3.0, "label": "branche une enceinte"},
	]


func nino_zone() -> String:
	return _nino_at if _nino_at != "" else "sainte_anne"


# ---------------------------------------------------------------- République

func _setup_republique() -> void:
	var root: Node3D = game.world.rennes.roots["republique"]
	var w = game.world
	bus = Node3D.new()
	bus.name = "Bus"
	root.add_child(bus)
	w.box(bus, Vector3(0, 1.55, 0), Vector3(9.0, 2.7, 2.5), Color(0.86, 0.12, 0.2), false)
	w.box(bus, Vector3(0, 2.05, 0), Vector3(8.4, 0.9, 2.52), Color(0.12, 0.16, 0.22), false, 0.2)       # vitres
	w.box(bus, Vector3(3.3, 1.35, 1.27), Vector3(1.1, 2.1, 0.02), Color(0.1, 0.12, 0.16), false, 0.2)  # porte avant
	w.box(bus, Vector3(4.52, 2.95, 0), Vector3(0.04, 0.35, 1.8), Color(1.0, 0.75, 0.1), false, 0.8)    # girouette
	w.text3d(bus, "C4 · RÉPUBLIQUE", Vector3(4.56, 2.95, 0), 0.0035, Color(0.1, 0.05, 0.0), false, 0).rotation.y = PI / 2.0
	for wx in [-3.0, 3.0]:
		for wz in [-1.15, 1.15]:
			w.cyl(bus, Vector3(wx, 0.45, wz), 0.45, 0.3, Color(0.08, 0.08, 0.09), 0.0, Vector3(PI / 2.0, 0, 0))
	bus.position = Vector3(365.0, 0, BUS_Z)
	bus.visible = false
	for i in range(3):
		var k := "pieton_rep_w%d" % i
		game.spawn_pedestrian(k, ["crowd_7", "crowd_0", "crowd_5"][i], REP_DOORS[0], FACE_N, "flaneur", [{"park": true}], {"zone": "republique"})
		_waiters.append(k)
	for i in range(2):
		var k2 := "pieton_rep_r%d" % i
		game.spawn_pedestrian(k2, ["crowd_2", "crowd_1"][i], BUS_DOOR, FACE_N, "presse", [{"park": true}], {"zone": "republique"})
		_riders.append(k2)
	_strollers("republique", func(p: Vector3) -> Array:
		var bank := -1.0 if p.z < 0.0 else 1.0
		var r2: Array = []
		for j in range(3):
			var px := 400.0 + randf_range(-24.0, 24.0)
			if absf(px - 400.0) < 3.5:
				px += 6.0
			if randi() % 2 == 0:
				r2.append({"to": Vector3(px, 0, bank * 3.75), "act": "look", "face": FACE_N if bank < 0.0 else FACE_S, "dur": Vector2(6, 14), "label": "accoudé au parapet, regarde la Vilaine"})
			else:
				r2.append({"to": Vector3(px, 0, bank * randf_range(6.0, 12.0)), "act": "idle", "dur": Vector2(2, 6), "label": "flâne sur le quai"})
		return r2)


func _update_bus(delta: float) -> void:
	_bus_t -= delta
	match bus_state:
		"away":
			# des gens arrivent sous l'abribus avant le bus
			if _bus_t < 40.0:
				for k in _waiters:
					if life.is_parked(k) and randf() < 0.004:
						var seats := [Vector3(385.4, 0, -8.8), Vector3(386.6, 0, -8.8), Vector3(383.7, 0, -9.6)]
						var i := _waiters.find(k)
						var act := "sit" if i < 2 else "gesture:g_phone"
						life.set_routine(k, [{"from": REP_DOORS[i % 2], "yaw": FACE_N, "from_label": "sort de chez soi", "to": seats[i], "act": act, "face": FACE_S, "dur": 1.0e6, "label": "attend le bus" + (" assis" if act == "sit" else "")}])
			if _bus_t <= 0.0:
				bus_state = "arrive"
				_bus_x = 365.0
				_bus_v = 7.0
				bus.visible = true
				stage_log.append("le bus arrive")
		"arrive":
			var d := BUS_STOP_X - _bus_x
			_bus_v = minf(7.0, sqrt(2.0 * 1.6 * maxf(d, 0.0)))
			if _player_in_lane(_bus_x):
				_bus_v = 0.0
			_bus_x += _bus_v * delta
			if d < 0.05:
				bus_state = "stop"
				_bus_t = 9.0
				_board_and_alight()
		"stop":
			# il ne repart pas sous le nez de quelqu'un qui marche vers sa porte (au plus 20 s de plus)
			var boarding := _waiters.any(func(k): return not life.is_parked(k) and str(life.get_agent(k).task().get("label", "")) == "monte dans le bus")
			if _bus_t <= 0.0 and (not boarding or _bus_t < -20.0):
				bus_state = "leave"
				_bus_v = 0.0
				stage_log.append("le bus repart")
		"leave":
			_bus_v = minf(9.0, _bus_v + 1.5 * delta)
			if _player_in_lane(_bus_x):
				_bus_v = 0.0
			_bus_x += _bus_v * delta
			if _bus_x > 436.0:
				bus_state = "away"
				bus.visible = false
				_bus_t = randf_range(70.0, 110.0)
	bus.position = Vector3(_bus_x, 0, BUS_Z)


func _player_in_lane(x: float) -> bool:
	var p: Vector3 = game.player.global_position
	return Transit.zone_at(p) == "republique" and absf(p.z - BUS_Z) < 1.8 and p.x > x + 3.5 and p.x < x + 9.0


func _board_and_alight() -> void:
	# ceux qui attendaient se lèvent et montent ; un ou deux voyageurs descendent et s'en vont
	var n := 0
	for k in _waiters:
		if not life.is_parked(k):
			life.set_routine(k, [{"to": BUS_DOOR + Vector3(-0.35 + randf_range(-0.2, 0.2), 0, 0), "act": "vanish", "face": FACE_S, "dur": 1.0, "label": "monte dans le bus"}, {"park": true}])
			n += 1
	for k in _riders:
		if life.is_parked(k) and randf() < 0.75:
			var dest: Array = [[REP_METRO_TOP, "descend"], [REP_DOORS[1], "vanish"], [REP_DOORS[0], "vanish"]][randi() % 3]
			var t: Dictionary = {"from": BUS_DOOR + Vector3(0.7, 0, -0.15), "yaw": FACE_N, "from_label": "descend du bus", "to": dest[0], "act": dest[1], "dur": 2.0, "label": "rentre chez soi"}
			if dest[1] == "descend":
				t["dir"] = Vector3(1, 0, 0)
				t["len"] = 2.6
				t["drop"] = 1.75
				t["face"] = FACE_E
				t["label"] = "file au métro"
			else:
				t["face"] = FACE_S
			life.set_routine(k, [t, {"park": true}])
	stage_log.append("le bus s'arrête : %d montent" % n)


# ---------------------------------------------------------------- Sainte-Anne

func _setup_sainte_anne() -> void:
	var xs: Array = []
	for k in range(6):
		xs.append([-18.0 + k * 3.4, 11.0 if k % 2 == 0 else 7.5])
	for k in range(3):
		xs.append([8.0 + k * 3.6, 9.5])
	for e in xs:
		var lx: float = e[0]
		var yaw_t := float(int(lx * 7.0) % 4) * 0.4
		var c := Vector3(600.0 + lx, 0.0, float(e[1]))
		var seats: Array = []
		for a in [0.0, PI / 2.0, PI, 3.0 * PI / 2.0]:
			seats.append(c + Basis(Vector3.UP, yaw_t) * Vector3(cos(a) * 0.68, 0.0, sin(a) * 0.68))
		_tables.append({"c": c, "seats": seats, "free": true})
	var kinds := ["crowd_1", "crowd_6", "crowd_3", "crowd_0", "crowd_7", "crowd_2", "crowd_5", "crowd_4", "crowd_1"]
	for i in range(9):
		var k := "pieton_sa_%d" % i
		game.spawn_pedestrian(k, kinds[i], SA_EDGES[0], FACE_E, "flaneur", [{"park": true}], {"zone": "sainte_anne"})
		_guests.append(k)
	game.spawn_pedestrian("pieton_sa_serveur", "crowd_4", CAFE_DOOR, FACE_N, "presse", [{"park": true}], {"zone": "sainte_anne"})
	# les habitués plantés près des tables : on les fait marcher sur la place
	_strollers("sainte_anne", func(p: Vector3) -> Array:
		return [{"to": Vector3(600.0 + randf_range(-5, 5), 0, -6.5), "act": "look", "face": FACE_S, "dur": Vector2(4, 9), "label": "regarde l'église"},
			{"to": Vector3(600.0 + randf_range(-16, 16), 0, randf_range(-1, 4)), "act": "idle", "dur": Vector2(3, 8), "label": "traverse la place"},
			{"to": Vector3(600.0 + randf_range(-3.5, 3.5), 0, randf_range(1.6, 2.4)), "act": "look", "face": FACE_S, "dur": Vector2(5, 10), "label": "se pose sous l'arbre"}])


func _update_terrace(delta: float) -> void:
	var m := fposmod(game.minutes, 1440.0)
	var busy_hours := m >= 11.5 * 60.0 and m < 23.5 * 60.0
	_group_t -= delta
	if busy_hours and _group_t <= 0.0:
		var evening := m >= 18.0 * 60.0
		_group_t = randf_range(25.0, 45.0) if evening else randf_range(45.0, 80.0)
		_seat_group()
	# conversation assise : chacun parle à son tour
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(2.5, 4.5)
		for g in _groups:
			if g["phase"] == "assis":
				var who: String = g["members"][randi() % g["members"].size()]
				for k in g["members"]:
					life.set_seated_chat(k, k == who)
	for g in _groups.duplicate():
		if g["phase"] == "assis":
			g["t"] = float(g["t"]) - delta                    # le temps passé à table ne compte qu'une fois assis
		elif g["phase"] == "arrive":
			g["wait"] = float(g.get("wait", 0.0)) + delta
			if float(g["wait"]) > 120.0:
				g["t"] = 0.0                                  # quelqu'un n'arrive pas à sa chaise : le groupe renonce
		if g["phase"] == "arrive" and g["members"].all(func(k): return life.is_seated(k)):
			g["phase"] = "assis"
			stage_log.append("une table se remplit (%d)" % g["members"].size())
		elif g["phase"] in ["assis", "arrive"] and float(g["t"]) <= 0.0:
			g["phase"] = "part"
			var exit: Array = [[SA_METRO_TOP, "descend"], [SA_EDGES[0], "vanish"], [SA_EDGES[1], "vanish"]][randi() % 3]
			var nth := 0
			for k in g["members"]:
				var spread := Vector3(randf_range(-0.4, 0.4), 0, 0) if exit[1] == "descend" else Vector3(0, 0, -2.0 + nth * 1.6)
				nth += 1
				var t: Dictionary = {"to": exit[0] + spread, "act": exit[1], "dur": 2.0, "label": "quitte la terrasse"}
				if exit[1] == "descend":
					t["dir"] = Vector3(0, 0, 1)
					t["len"] = 2.6
					t["drop"] = 1.75
					t["face"] = FACE_N
				life.set_routine(k, [t, {"park": true}])
			_tables[g["table"]]["free"] = true
			stage_log.append("une table se vide")
		elif g["phase"] == "part" and (g["members"].is_empty() or g["members"].all(func(k): return life.is_parked(k))):
			_groups.erase(g)
	# le serveur passe aux tables occupées
	_waiter_t -= delta
	if busy_hours and _waiter_t <= 0.0 and life.is_parked("pieton_sa_serveur"):
		_waiter_t = randf_range(18.0, 30.0)
		var occupied := _groups.filter(func(g): return g["phase"] == "assis")
		if not occupied.is_empty():
			var tb: Dictionary = _tables[occupied[randi() % occupied.size()]["table"]]
			var c: Vector3 = tb["c"]
			# une place libre autour de la table, du côté du café de préférence (pas sur une chaise ni sur un client)
			var stand: Vector3 = c + (CAFE_DOOR - c).normalized() * 1.25
			var base_a := atan2(CAFE_DOOR.z - c.z, CAFE_DOOR.x - c.x)
			var pl = game.map_plan("sainte_anne")
			for step in [0, 1, -1, 2, -2, 3, -3, 4]:
				var a: float = base_a + float(step) * PI / 4.0
				var cand: Vector3 = c + Vector3(cos(a), 0.0, sin(a)) * 1.25
				var taken := false
				for k in _guests:
					if not life.is_parked(k) and Vector2(life.get_agent(k).node.global_position.x - cand.x, life.get_agent(k).node.global_position.z - cand.z).length() < 0.6:
						taken = true
				if not taken and (pl == null or pl.walkable(pl.world_to_cell(cand))):
					stand = cand
					break
			stand.y = 0.0
			life.set_routine("pieton_sa_serveur", [
				{"from": CAFE_DOOR, "yaw": FACE_N, "from_label": "sort du café", "to": stand, "act": "gesture:g_hand_out", "face": atan2(-(c.x - stand.x), -(c.z - stand.z)), "dur": 3.0, "label": "sert une table"},
				{"to": CAFE_DOOR, "act": "vanish", "face": FACE_S, "dur": 1.0, "label": "rentre au café"},
				{"park": true}])


func _seat_group() -> void:
	var free_t: Array = []
	for i in range(_tables.size()):
		if _tables[i]["free"]:
			free_t.append(i)
	var free_g: Array = _guests.filter(func(k): return life.is_parked(k))
	if free_t.is_empty() or free_g.size() < 2:
		return
	var ti: int = free_t[randi() % free_t.size()]
	var tb: Dictionary = _tables[ti]
	tb["free"] = false
	var n := mini(free_g.size(), 2 + randi() % 2)
	var from_metro := randf() < 0.5
	var edge: Vector3 = SA_EDGES[randi() % 2] + Vector3(0, 0, randf_range(-1.5, 3.0))
	var members: Array = []
	for j in range(n):
		var k: String = free_g[j]
		for g in _groups:
			if g["phase"] == "part":
				g["members"].erase(k)            # déjà reparti d'une table : il n'appartient plus à son ancien groupe
		var seat: Vector3 = tb["seats"][j * 2 % 4 if n == 2 else j]
		var c: Vector3 = tb["c"]
		var start: Dictionary = {"from": SA_METRO_LOW + Vector3((j - 1) * 0.45, 0, j * 0.9), "rise_to": SA_METRO_TOP + Vector3((j - 1) * 0.45, 0, -j * 0.9), "yaw": FACE_S, "from_label": "arrive en métro"} if from_metro else {"from": edge + Vector3(-j * 0.9 if edge.x < 600.0 else j * 0.9, 0, j * 0.7), "yaw": FACE_E if edge.x < 600.0 else FACE_W, "from_label": "arrive à plusieurs"}
		start["to"] = seat
		start["act"] = "sit"
		start["face"] = atan2(-(c.x - seat.x), -(c.z - seat.z))
		start["dur"] = 1.0e6
		start["label"] = "s'attable entre amis"
		life.set_routine(k, [start])
		members.append(k)
	_groups.append({"members": members, "table": ti, "t": randf_range(60.0, 140.0), "phase": "arrive"})
	stage_log.append("un groupe arrive à la terrasse")


# ---------------------------------------------------------------- boucle

func update(delta: float) -> void:
	if paused or game == null or game.epilogue:
		return
	_update_cdg()
	_update_nino()
	_nino_wheels()
	_update_audience()
	_update_bus(delta)
	_update_terrace(delta)
