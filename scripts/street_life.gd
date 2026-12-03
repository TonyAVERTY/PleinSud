class_name StreetLife
extends Node
# Pilote unique des personnages qui vivent dans la rue (passants, patrouilles).
#
# Pour chaque personnage qu'il gère, lui seul décide de la destination et écrit la position du corps.
# L'animation reste celle de NpcMotion, qui la déduit du déplacement réel (cadence calée sur la vitesse au sol).
# Quand un autre système prend la main (colère ou poursuite dans main._update_npcs, coup reçu, scène de récit),
# le pilote se retire sans rien écrire, puis reprend la routine depuis l'endroit où le personnage se trouve.
#
# Une routine est une liste de tâches : aller à une place (porte, comptoir, banc, quai, arrêt, étal…),
# puis y faire quelque chose de visible pendant un temps. Exemple :
#   {"to": Vector3(-8, 0, 1.3), "act": "look", "dur": Vector2(2, 4), "face": PI / 2, "speed": 1.0}

const Transit := preload("res://scripts/transit.gd")
const NEAR := 30.0          # en deçà : déplacement image par image, évitement, gestes
const MID := 70.0           # au-delà (ou quartier caché) : suivi simplifié deux fois par seconde
const PASS_RIGHT := 0.7     # écart latéral pour croiser quelqu'un (on tient sa droite)
const BODY := 0.62          # distance latérale sous laquelle deux corps se gênent


class Agent:
	extends RefCounted
	var key := ""
	var node: Node3D
	var zone := ""
	var profile := "flaneur"
	var vmax := 1.25            # m/s (passant pressé : 1,7 ; flâneur : 1,0 ; patrouille : 1,05)
	var accel := 1.3            # m/s² : un démarrage prend environ une seconde
	var decel := 1.6            # m/s² : il ralentit avant de s'arrêter
	var turn := 3.4             # rad/s en marchant (virage en courbe)
	var pivot := 2.4            # rad/s à l'arrêt (pivot sur place, jamais de demi-tour instantané)
	var v := 0.0
	var yaw := 0.0
	var owner := "life"         # life | talk | scene | combat
	var routine: Array = []
	var task_i := -1
	var phase := "start"        # start | go | act
	var act_t := 0.0
	var path := PackedVector3Array()
	var idx := 1
	var blocked_t := 0.0
	var side := 0.0             # écart choisi pour croiser (-1 gauche, +1 droite), tenu un moment
	var side_t := 0.0
	var yield_to: Agent = null  # cède le passage à ce personnage (s'est écarté et attend)
	var yield_t := 0.0
	var hold_t := 0.0
	var order := 0
	var lod_acc := 0.0
	var frame := 0
	var replans := 0
	var log: Array = []         # ce qu'il a fait (observation, tests)
	var parked := false         # rangé hors de la vue : le pilote ne s'en occupe plus du tout
	var max_acc := 0.0          # mesures (tests) : plus forte accélération, plus fort freinage, rotation la plus rapide
	var max_dec := 0.0
	var max_turn := 0.0
	var av_cap := 1.0e9         # évitement calculé une image sur deux : on garde le résultat entre-temps
	var av_off := 0.0
	var gave_way := ""          # à qui il vient de céder le passage : l'autre garde la priorité un moment
	var desc_left := 0.0        # escalier du métro : longueur qui reste à descendre
	var talk_with := ""         # en conversation avec ce personnage (il se tourne vers lui)
	var gave_way_at := -100.0

	func task() -> Dictionary:
		return routine[task_i] if task_i >= 0 and task_i < routine.size() else {}

	func fwd() -> Vector3:
		return Vector3(-sin(yaw), 0.0, -cos(yaw))

	func right() -> Vector3:
		return Vector3(cos(yaw), 0.0, -sin(yaw))


var game: Node
var agents := {}            # clé -> Agent
var _order := 0
var paused := false
var plans := 0             # itinéraires calculés (mesure du coût)
var plan_fail := 0
var plan_us := 0
var prof := {}              # mesure : microsecondes par quartier et niveau de détail
var _near := {}             # zone -> [[position, agent ou null]] (calculé une fois par image)


func setup(g: Node) -> void:
	game = g


func has(key: String) -> bool:
	return agents.has(key)


func get_agent(key: String) -> Agent:
	return agents.get(key)


func adopt(key: String, node: Node3D, profile: String, routine: Array, opts := {}) -> Agent:
	var a := Agent.new()
	a.key = key
	a.node = node
	a.profile = profile
	a.routine = routine
	a.yaw = node.global_rotation.y
	a.zone = str(opts.get("zone", Transit.zone_at(node.global_position)))
	match profile:
		"presse":
			a.vmax = 1.7
			a.accel = 1.6
		"flaneur":
			a.vmax = 0.95
			a.accel = 1.0
		"patrouille":
			a.vmax = 1.05
			a.turn = 2.6
	a.vmax = float(opts.get("vmax", a.vmax))
	a.task_i = int(opts.get("start", 0)) - 1
	_order += 1
	a.order = _order
	agents[key] = a
	return a


func hold(key: String, seconds: float) -> void:
	# On lui parle : il finit son pas, s'arrête, et reprend ensuite son activité.
	var a: Agent = agents.get(key)
	if a == null:
		return
	a.owner = "talk"
	a.hold_t = maxf(a.hold_t, seconds)
	a.log.append("parle")


func push_task(key: String, task: Dictionary) -> void:
	# Tâche ponctuelle qui passe tout de suite avant la routine (s'arrêter pour saluer quelqu'un, attendre son tour…).
	var a: Agent = agents.get(key)
	if a == null:
		return
	task["once"] = true
	a.routine.insert(a.task_i + 1, task)
	a.yield_to = null
	_end_action(a)
	_next_task(a)


func set_routine(key: String, routine: Array) -> void:
	# Nouvelle routine, prise tout de suite (le metteur en scène du quartier relance une scène).
	var a: Agent = agents.get(key)
	if a == null:
		return
	_end_action(a)
	a.parked = false
	a.routine = routine
	a.task_i = -1
	a.phase = "start"
	a.path = PackedVector3Array()
	a.yield_to = null
	a.v = 0.0


func is_parked(key: String) -> bool:
	var a: Agent = agents.get(key)
	return a == null or (bool(a.task().get("park", false)) and a.phase == "act")


func release(key: String) -> void:
	# Le personnage quitte le pilote (retour à sa place fixe, scène d'histoire durable…).
	var a: Agent = agents.get(key)
	if a == null:
		return
	_end_action(a)
	_show(a, true)
	agents.erase(key)


func set_zone(key: String, zone: String) -> void:
	var a: Agent = agents.get(key)
	if a != null:
		a.zone = zone
		a.path = PackedVector3Array()


func set_seated_chat(key: String, on: bool) -> void:
	# Assis : alterner écoute et parole (terrasse).
	var mot: NpcMotion = game.world.motion_of.get(key)
	var a: Agent = agents.get(key)
	if mot != null and a != null and a.phase == "act" and str(a.task().get("act", "")) == "sit":
		mot.force_state = "sittalk" if on else "sit"


func is_seated(key: String) -> bool:
	var a: Agent = agents.get(key)
	return a != null and a.phase == "act" and str(a.task().get("act", "")) == "sit"


func is_talking(key: String) -> bool:
	var a: Agent = agents.get(key)
	return a != null and a.talk_with != ""


func social_target(key: String) -> Node3D:
	# Celui vers qui il se tourne (son interlocuteur), ou null.
	var a: Agent = agents.get(key)
	if a == null or a.talk_with == "" or not agents.has(a.talk_with):
		return null
	return agents[a.talk_with].node


func is_hidden(key: String) -> bool:
	var a: Agent = agents.get(key)
	return a != null and not a.node.visible


func _show(a: Agent, on: bool) -> void:
	# Caché (entré dans un immeuble, descendu dans le métro) : invisible, et son corps ne bloque plus personne.
	a.node.visible = on
	for c in a.node.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 2 if on else 0


func take(key: String) -> void:
	# Une scène de récit prend la main : le pilote n'écrit plus rien jusqu'à give_back().
	var a: Agent = agents.get(key)
	if a != null:
		a.owner = "scene"
		a.v = 0.0


func give_back(key: String) -> void:
	var a: Agent = agents.get(key)
	if a != null:
		a.owner = "life"
		a.path = PackedVector3Array()
		a.yaw = a.node.global_rotation.y


# ---------- boucle ----------

func update(delta: float) -> void:
	if paused or delta <= 0.0 or game == null:
		return
	var pp: Vector3 = game.player.global_position
	_near.clear()
	var pz := Transit.zone_at(pp)
	_near[pz] = [[pp, null]]
	for b in agents.values():
		if b.parked or b.node == null or not is_instance_valid(b.node) or not b.node.is_visible_in_tree():
			continue
		if not _near.has(b.zone):
			_near[b.zone] = []
		_near[b.zone].append([b.node.global_position, b])
	for a in agents.values():
		if a.parked or a.node == null or not is_instance_valid(a.node):
			continue                     # rangé (rentré chez lui, parti en métro) : rien à calculer
		var ext := _external(a)
		if ext != "":
			if a.owner != ext:
				a.owner = ext
				a.v = 0.0
			continue
		if a.owner in ["combat", "stagger", "ko"]:
			# la colère est retombée : il repart de là où il est, sans glisser
			a.owner = "life"
			a.path = PackedVector3Array()
			a.yaw = a.node.global_rotation.y
			a.phase = "go" if a.task_i >= 0 else "start"
		if a.owner == "scene":
			continue
		var d := Vector2(a.node.global_position.x - pp.x, a.node.global_position.z - pp.z).length()
		var shown: bool = a.node.is_visible_in_tree()
		a.frame += 1
		if not shown or d > MID:
			a.lod_acc += delta
			if a.lod_acc < 0.5:
				continue
			var st: float = a.lod_acc
			a.lod_acc = 0.0
			var t0 := Time.get_ticks_usec()
			_tick(a, st, false)
			prof[a.zone + "/loin"] = int(prof.get(a.zone + "/loin", 0)) + Time.get_ticks_usec() - t0
		elif d > NEAR:
			a.lod_acc += delta
			if a.frame % 2 != 0:
				continue
			var st2: float = a.lod_acc
			a.lod_acc = 0.0
			var t1 := Time.get_ticks_usec()
			_tick(a, st2, false)
			prof[a.zone + "/moyen"] = int(prof.get(a.zone + "/moyen", 0)) + Time.get_ticks_usec() - t1
		else:
			a.lod_acc = 0.0
			var t2 := Time.get_ticks_usec()
			var v0: float = a.v
			var y0: float = a.node.rotation.y
			_tick(a, delta, true)
			if a.owner == "life":
				a.max_acc = maxf(a.max_acc, (a.v - v0) / delta)
				a.max_dec = maxf(a.max_dec, (v0 - a.v) / delta if v0 > 0.12 else 0.0)
				a.max_turn = maxf(a.max_turn, absf(angle_difference(y0, a.node.rotation.y)) / delta)
			prof[a.zone + "/près"] = int(prof.get(a.zone + "/près", 0)) + Time.get_ticks_usec() - t2


func _external(a: Agent) -> String:
	if game.world.ko.has(a.key):
		return "ko"                       # au sol (ou porté) : la vie de rue ne le déplace plus
	if game.npc_ai.has(a.key) or game.world.rennes.hostile.has(a.key):
		return "combat"
	if game.world.is_staggered(a.key):
		return "stagger"
	return ""


func _tick(a: Agent, dt: float, near: bool) -> void:
	if a.owner == "talk":
		a.hold_t -= dt
		a.v = move_toward(a.v, 0.0, a.decel * 1.8 * dt)        # il termine son pas
		_advance(a, dt)
		if a.hold_t <= 0.0 and not game.dialog_open:
			a.owner = "life"
			a.path = PackedVector3Array()
		return
	match a.phase:
		"start":
			_next_task(a)
		"rise":
			_rise(a, dt)
		"act":
			var t := a.task()
			if str(t.get("act", "")) == "descend" and a.desc_left > 0.0:
				_descend(a, dt)
				return
			a.v = move_toward(a.v, 0.0, a.decel * 2.0 * dt)
			if t.has("face") and a.v < 0.05:
				a.yaw = rotate_toward(a.yaw, float(t["face"]), a.pivot * dt)
				a.node.rotation.y = a.yaw
			_advance(a, dt)
			a.act_t -= dt
			if a.act_t <= 0.0:
				_end_action(a)
				_next_task(a)
		"go":
			_go(a, dt, near)


# ---------- tâches ----------

func _next_task(a: Agent) -> void:
	if a.routine.is_empty():
		a.phase = "act"
		a.act_t = 5.0
		return
	if bool(a.task().get("once", false)):
		a.routine.remove_at(a.task_i)          # tâche ponctuelle terminée : la routine reprend son cours
		a.task_i -= 1
		if a.routine.is_empty():
			a.phase = "act"
			a.act_t = 5.0
			return
	a.task_i = (a.task_i + 1) % a.routine.size()
	a.phase = "go"
	a.path = PackedVector3Array()
	a.blocked_t = 0.0
	a.replans = 0
	var t := a.task()
	if bool(t.get("park", false)):
		# rangé hors de la vue (rentré chez lui, parti en métro) jusqu'à ce qu'on lui donne une nouvelle routine
		_show(a, false)
		a.phase = "act"
		a.act_t = 1.0e9
		a.parked = true
		return
	if t.has("from"):
		# il sort d'un immeuble, ou remonte de l'escalier du métro
		a.node.global_position = t["from"]
		a.yaw = float(t.get("yaw", a.yaw))
		a.node.rotation.y = a.yaw
		a.v = 0.0
		_show(a, true)
		a.log.append(str(t.get("from_label", "sort")))
		if t.has("rise_to"):
			a.phase = "rise"


func _rise(a: Agent, dt: float) -> void:
	# Remonte les marches du métro jusqu'au trottoir, à pas réguliers, puis reprend sa route.
	var top: Vector3 = a.task()["rise_to"]
	var pos: Vector3 = a.node.global_position
	var d := top - pos
	var step := 0.85 * dt
	a.yaw = atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.05 else a.yaw
	a.node.rotation.y = a.yaw
	if d.length() <= step:
		a.node.global_position = top
		a.phase = "go"
		a.v = 0.6
		return
	a.node.global_position = pos + d.normalized() * step


func _descend(a: Agent, dt: float) -> void:
	# Descend l'escalier du métro : il avance en perdant de la hauteur, puis disparaît dans la station.
	var t := a.task()
	var dir: Vector3 = t["dir"]
	var length: float = float(t.get("len", 2.4))
	var drop: float = float(t.get("drop", 1.7))
	var step := minf(0.85 * dt, a.desc_left)
	a.yaw = atan2(-dir.x, -dir.z)
	a.node.rotation.y = a.yaw
	a.node.global_position += dir * step + Vector3(0.0, -drop / length * step, 0.0)
	a.desc_left -= step
	if a.desc_left <= 0.0:
		_show(a, false)
		a.log.append("descend dans le métro")

func _plan(a: Agent, avoid: Array = [], radius := 0.6) -> bool:
	var t := a.task()
	if t.is_empty():
		return false
	var pl = game.map_plan(a.zone)
	if pl == null:
		return false
	plans += 1
	var from: Vector3 = a.node.global_position
	var to: Vector3 = t["to"]
	var t0 := Time.get_ticks_usec()
	var p: PackedVector3Array = pl.path_avoiding(from, to, avoid, radius) if not avoid.is_empty() else pl.path(from, to)
	plan_us += Time.get_ticks_usec() - t0
	if p.size() < 2:
		plan_fail += 1
		return false
	if not _door_ok(p):
		return false
	p[0] = from
	a.path = p
	a.idx = 1
	return true


func _door_ok(p: PackedVector3Array) -> bool:
	# Les personnages ne passent pas à travers une porte fermée ou verrouillée (porte du studio) :
	# le corps est déplacé par le pilote, pas par la physique, c'est donc à lui de la respecter.
	if game.camp == null or bool(game.camp.door["open"]):
		return true
	var studio := Rect2(-3.2, -7.0, 6.4, 5.9)
	for k in range(p.size()):
		var q: Vector3 = p[k]
		if studio.has_point(Vector2(q.x, q.z)) and Transit.zone_at(q) == "gares":
			return false
		if k > 0:
			var m: Vector3 = p[k - 1].lerp(q, 0.5)
			if studio.has_point(Vector2(m.x, m.z)) and Transit.zone_at(m) == "gares":
				return false
	return true


func _arrive(a: Agent) -> void:
	var t := a.task()
	a.phase = "act"
	var dur: Variant = t.get("dur", 3.0)
	a.act_t = randf_range(dur.x, dur.y) if dur is Vector2 else float(dur)
	a.log.append(str(t.get("label", t.get("act", "idle"))))
	var mot: NpcMotion = game.world.motion_of.get(a.key)
	var act := str(t.get("act", "idle"))
	if act == "descend":
		a.desc_left = float(t.get("len", 2.4))
	elif act == "vanish":
		_show(a, false)                          # entre dans l'immeuble, dans la gare…
	elif act == "talk":
		a.talk_with = str(t.get("with", ""))
	elif act == "sit" and mot != null:
		mot.force_state = "sittalk" if bool(t.get("chat", false)) else "sit"
	if mot != null and act.begins_with("gesture:"):
		mot.play_gesture(act.trim_prefix("gesture:"))
	elif mot != null and act.begins_with("prop:"):
		var parts := act.trim_prefix("prop:").split(":")
		mot.hide_all_props()
		mot.show_prop(parts[0], true)
		if parts.size() > 1:
			mot.play_gesture(parts[1])
	elif mot != null and act == "look":
		mot.look_away(minf(a.act_t, 2.0))


func _end_action(a: Agent) -> void:
	a.talk_with = ""
	a.desc_left = 0.0
	var mot: NpcMotion = game.world.motion_of.get(a.key)
	if mot != null and mot.force_state in ["sit", "sittalk"]:
		mot.force_state = ""                     # il se lève
	if mot != null and str(a.task().get("act", "")).begins_with("prop:"):
		mot.hide_all_props()


# ---------- déplacement ----------

func _go(a: Agent, dt: float, near: bool) -> void:
	if a.yield_to != null:
		_yielding(a, dt)
		return
	if a.path.size() < 2:
		if not _plan(a):
			a.replans += 1
			if a.replans > 3:
				_next_task(a)             # destination inaccessible : il passe à autre chose
			else:
				a.phase = "act"
				a.act_t = 1.0
			return
	var pos: Vector3 = a.node.global_position
	# point de passage atteint, ou dépassé en arrondissant le virage (plus près du suivant que lui-même ne l'est) :
	# on ne revient jamais en arrière chercher un point qu'on a coupé
	while a.idx < a.path.size() - 1 and (_flat(pos, a.path[a.idx]) < 0.45 or _flat(pos, a.path[a.idx + 1]) < _flat(a.path[a.idx], a.path[a.idx + 1])):
		a.idx += 1
	var remain := _flat(pos, a.path[a.idx])
	for k in range(a.idx, a.path.size() - 1):
		remain += _flat(a.path[k], a.path[k + 1])
	if remain < 0.06 and a.v < 0.05:
		a.v = 0.0                    # il est arrivé au bout de son freinage : pas d'arrêt sec
		_arrive(a)
		return
	var look := _lookahead(a, pos, 1.1)
	var want_yaw := atan2(-(look.x - pos.x), -(look.z - pos.z))
	var vmax: float = a.vmax * float(a.task().get("speed", 1.0))
	var tv := minf(vmax, sqrt(2.0 * a.decel * maxf(remain - 0.02, 0.0)))    # freine pour s'arrêter pile
	var seating: bool = str(a.task().get("act", "")) == "sit" and remain < 2.0    # dernier pas vers sa chaise, entre les siens
	if near and not seating:
		if (a.frame + a.order) % 2 == 0:
			var tv_in := tv
			var yaw_in := want_yaw
			var r := _avoid(a, pos, tv, want_yaw, dt * 2.0)
			tv = r[0]
			want_yaw = r[1]
			a.av_cap = tv if tv < tv_in else 1.0e9
			a.av_off = angle_difference(yaw_in, want_yaw)
			if a.yield_to != null:
				return
		else:
			tv = minf(tv, a.av_cap)
			want_yaw += a.av_off
		if remain < 0.9 and a.blocked_t > 1.0:
			a.v = 0.0                    # sa place est prise par quelqu'un : il s'arrête juste à côté
			a.blocked_t = 0.0
			_arrive(a)
			return
	var err := absf(angle_difference(a.yaw, want_yaw))
	if err > 1.3:
		tv = 0.0                     # demi-tour : il pivote d'abord, sur place
	elif err > 0.55:
		tv *= 0.45                   # virage serré : il ralentit et suit une courbe
	a.yaw = rotate_toward(a.yaw, want_yaw, (a.turn if a.v > 0.25 else a.pivot) * dt)
	a.v = move_toward(a.v, tv, (a.accel if tv > a.v else a.decel * 1.5) * dt)
	_advance(a, dt)


func _advance(a: Agent, dt: float) -> void:
	if a.v > 0.0:
		var p: Vector3 = a.node.global_position + a.fwd() * a.v * dt
		a.node.global_position = Vector3(p.x, a.node.global_position.y, p.z)
	a.node.rotation.y = a.yaw


func _lookahead(a: Agent, pos: Vector3, dist: float) -> Vector3:
	# Point du tracé situé un peu plus loin : le personnage arrondit les angles au lieu de pivoter au coin.
	var left := dist
	var cur := pos
	for k in range(a.idx, a.path.size()):
		var nxt: Vector3 = a.path[k]
		var seg := _flat(cur, nxt)
		if seg >= left:
			return cur.lerp(nxt, left / maxf(seg, 0.001))
		left -= seg
		cur = nxt
	return a.path[a.path.size() - 1]


static func _flat(p: Vector3, q: Vector3) -> float:
	return Vector2(p.x - q.x, p.z - q.z).length()


# ---------- évitement ----------

func _others(a: Agent) -> Array:
	# [position, agent ou null pour le joueur], dans le quartier de a (a lui-même compris : les boucles le sautent)
	return _near.get(a.zone, [])


func _priority(a: Agent, b: Agent) -> bool:
	# b vient de céder le passage à a : a passe, il ne cède pas à son tour
	return b.gave_way == a.key and Time.get_ticks_msec() / 1000.0 - b.gave_way_at < 6.0


func _free(a: Agent, p: Vector3) -> bool:
	var pl = game.map_plan(a.zone)
	if pl == null or not pl.walkable(pl.world_to_cell(p)):
		return false
	for o in _others(a):
		if o[1] != a and _flat(o[0], p) < 0.6:
			return false
	return true


func _avoid(a: Agent, pos: Vector3, tv: float, want_yaw: float, dt: float) -> Array:
	var fwd := a.fwd()
	var right := a.right()
	# Quelqu'un arrive en face par un passage étroit (porte) : on s'en aperçoit de loin, et celui qui est
	# encore dans l'espace dégagé s'écarte avant que l'autre n'arrive sur lui.
	for o in (_others(a) if (a.frame + a.order) % 8 == 0 else []):
		var ob: Agent = o[1]
		if ob == null or ob == a or ob.v < 0.3 or ob.fwd().dot(fwd) > -0.3 or ob.yield_to == a or a.yield_to != null or _priority(a, ob):
			continue
		var rel0: Vector3 = o[0] - pos
		rel0.y = 0.0
		var ah := rel0.dot(fwd)
		if ah > 1.0 and ah < 3.5 and absf(rel0.dot(right)) < 1.0 and _narrow_ahead(a, pos, o[0], fwd, right):
			if _open_at(a, pos, right) and not _open_at(a, o[0], right) or (_open_at(a, pos, right) == _open_at(a, o[0], right) and a.order > ob.order):
				_start_yield(a, ob)
				return [0.0, want_yaw]
	var best := 9.0
	var bpos := Vector3.INF
	var bagent: Agent = null
	var bplayer := false
	for o in _others(a):
		if o[1] == a:
			continue
		var op: Vector3 = o[0]
		var dx := op.x - pos.x
		var dz := op.z - pos.z
		if dx * dx + dz * dz > 3.61:
			continue
		var rel := Vector3(dx, 0.0, dz)
		var ahead := rel.dot(fwd)
		var lat := absf(rel.dot(right))
		if ahead > 0.05 and ahead < 1.3 and lat < BODY and ahead < best:
			best = ahead
			bpos = o[0]
			bagent = o[1]
			bplayer = o[1] == null
	a.side_t -= dt
	if bpos == Vector3.INF:
		a.blocked_t = maxf(0.0, a.blocked_t - dt)
		if a.side_t > 0.0 and a.side != 0.0:
			var d := (Vector3(-sin(want_yaw), 0.0, -cos(want_yaw)) + right * a.side * 0.5).normalized()
			want_yaw = atan2(-d.x, -d.z)
		elif a.side_t <= 0.0:
			a.side = 0.0
		return [tv, want_yaw]
	if bplayer:
		# le joueur est planté devant : on s'arrête à distance, puis on contourne
		tv = 0.0 if best < 1.15 else minf(tv, 0.35)   # marge : l'évitement n'est recalculé qu'une image sur deux
		a.blocked_t += dt
		if a.blocked_t > 1.6:
			_reroute(a, [bpos], 1.05)            # large détour : il ne frôle pas le joueur en passant
		return [tv, want_yaw]
	var b: Agent = bagent
	var head_on: bool = b.v > 0.1 and b.fwd().dot(fwd) < -0.3
	if head_on:
		# passage étroit (porte, entre deux étals) : celui qui est encore dans l'espace dégagé s'écarte et attend
		if _narrow_ahead(a, pos, bpos, fwd, right):
			if b.yield_to != a and not _priority(a, b) and (_open_at(a, pos, right) or (not _open_at(a, bpos, right) and a.order > b.order)):
				_start_yield(a, b)
				return [0.0, want_yaw]
			return [0.0 if best < 0.9 else minf(tv, 0.5), want_yaw]
		if a.side == 0.0:
			if _free(a, pos + right * PASS_RIGHT + fwd * 0.5):
				a.side = 1.0
			elif _free(a, pos - right * PASS_RIGHT + fwd * 0.5):
				a.side = -1.0
			a.side_t = 1.4
			if a.side != 0.0:
				a.log.append("tient sa droite")
		if a.side != 0.0:
			var d2 := (Vector3(-sin(want_yaw), 0.0, -cos(want_yaw)) + right * a.side * 0.9).normalized()
			return [minf(tv, a.vmax * 0.75), atan2(-d2.x, -d2.z)]
		# passage trop étroit pour deux : l'un s'écarte et attend, l'autre passe
		if b.yield_to != a and not _priority(a, b) and (b.side != 0.0 or a.order > b.order):
			_start_yield(a, b)
			return [0.0, want_yaw]
		return [0.0 if best < 0.9 else minf(tv, 0.3), want_yaw]
	# même sens : on règle son pas sur celui de devant ; s'il s'est arrêté, on le contourne
	if b.v > 0.15 and b.fwd().dot(fwd) > 0.3:
		return [minf(tv, b.v * 0.9), want_yaw]
	tv = 0.0 if best < 0.9 else minf(tv, 0.35)
	a.blocked_t += dt
	if a.blocked_t > 1.2:
		_reroute(a, [bpos])
	return [tv, want_yaw]


func _walk_ok(a: Agent, p: Vector3) -> bool:
	var pl = game.map_plan(a.zone)
	return pl != null and pl.walkable(pl.world_to_cell(p))


func _narrow(a: Agent, mid: Vector3, fwd: Vector3, right: Vector3) -> bool:
	# Moins de 1,6 m praticable en travers à l'endroit où ils vont se croiser.
	return not (_walk_ok(a, mid + right * 0.85) and _walk_ok(a, mid - right * 0.85))


func _narrow_ahead(a: Agent, pos: Vector3, bpos: Vector3, fwd: Vector3, right: Vector3) -> bool:
	# Le tronçon qui les sépare (et un pas au-delà) passe-t-il par un endroit trop étroit pour deux ?
	var d := _flat(pos, bpos) + 0.6
	var k := 0.3
	while k <= d:
		if _narrow(a, pos + fwd * k, fwd, right):
			return true
		k += 0.3
	return false


func _open_at(a: Agent, p: Vector3, right: Vector3) -> bool:
	return _walk_ok(a, p + right * 0.85) and _walk_ok(a, p - right * 0.85)


func _reroute(a: Agent, avoid: Array, radius := 0.6) -> void:
	a.blocked_t = 0.0
	a.replans += 1
	if _plan(a, avoid, radius):
		a.log.append("contourne")
	elif a.replans > 4:
		_next_task(a)


func _start_yield(a: Agent, b: Agent) -> void:
	# Il s'écarte du passage (sur le côté, ou recule d'un pas) et laisse passer l'autre.
	var pos: Vector3 = a.node.global_position
	var fwd := a.fwd()
	var right := a.right()
	var spots: Array = []
	for k in [0.9, 1.3, 1.7]:
		spots.append(pos + right * k)
		spots.append(pos - right * k)
		spots.append(pos - fwd * 0.9 + right * k)
		spots.append(pos - fwd * 0.9 - right * k)
	spots.append(pos - fwd * 1.4)
	spots.append(pos - fwd * 2.0)
	var bp: Vector3 = b.node.global_position
	var bf: Vector3 = b.fwd()
	for s in spots:
		# jamais vers l'autre, ni sur la ligne qu'il va suivre
		var rel: Vector3 = s - bp
		rel.y = 0.0
		var along := rel.dot(bf)
		var off := (rel - bf * along).length()
		if (s - pos).dot(bp - pos) > 0.1 or (along > -0.5 and off < 0.85):
			continue
		if _free(a, s):
			a.yield_to = b
			a.yield_t = 0.0
			a.gave_way = b.key
			a.gave_way_at = Time.get_ticks_msec() / 1000.0
			a.path = PackedVector3Array([pos, s])
			a.idx = 1
			a.log.append("cède le passage")
			return
	a.yield_to = b                 # aucune place : il attend sur place que l'autre recule
	a.yield_t = 0.0
	a.gave_way = b.key
	a.gave_way_at = Time.get_ticks_msec() / 1000.0
	a.path = PackedVector3Array([pos, pos])
	a.idx = 1


func _yielding(a: Agent, dt: float) -> void:
	var pos: Vector3 = a.node.global_position
	if a.path.is_empty():
		a.yield_to = null          # chemin vidé pendant l'attente : on reprend une planification normale
		return
	var target: Vector3 = a.path[a.path.size() - 1]
	var d := _flat(pos, target)
	a.yield_t += dt
	if d > 0.08:
		var want := atan2(-(target.x - pos.x), -(target.z - pos.z))
		a.yaw = rotate_toward(a.yaw, want, a.pivot * dt)
		var tv := minf(0.8, sqrt(2.0 * a.decel * d))
		a.v = move_toward(a.v, tv if absf(angle_difference(a.yaw, want)) < 0.8 else 0.0, a.accel * dt)
		_advance(a, dt)
	else:
		a.v = 0.0
	var b := a.yield_to
	var gone: bool = b == null or not is_instance_valid(b.node) or _flat(b.node.global_position, pos) > 1.8 or b.phase != "go"
	if (gone and a.yield_t > 0.6) or a.yield_t > 8.0:
		a.yield_to = null
		a.path = PackedVector3Array()
		a.side = 0.0
