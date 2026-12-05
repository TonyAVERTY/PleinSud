extends RefCounted
# Figurants des événements de rue : l'événement se joue dans la rue, avec de vrais passants animés, avant que le choix
# ne s'ouvre. Altercation (coups, esquives), voleur qui court, agents qui arrêtent les passants, inconnu qui fait signe,
# voisine qui appelle. Ils sont pilotés par la vie de rue (déplacements, évitement, animations de NpcMotion), bloquent
# le joueur comme n'importe quel passant, et repartent (ou sont rangés) une fois l'événement joué.

const Transit := preload("res://scripts/transit.gd")

const CUES := {
	"altercation": "Des cris, plus loin devant toi.",
	"vol": "« Au voleur ! »",
	"controle": "Un barrage de police, devant toi.",
	"rencontre": "Quelqu'un te fait signe, sous un porche.",
	"renseignement": "Une voisine t'appelle depuis un seuil.",
}
const TRIGGER_DIST := {"altercation": 6.0, "vol": 5.0, "controle": 5.5, "rencontre": 4.0, "renseignement": 4.0}
const MAX_WAIT := 16.0                  # s : si le joueur s'en désintéresse, l'événement le rattrape quand même

var game: Node
var keys: Array = []
var center := Vector3.ZERO
var fwd := Vector3(0, 0, -1)            # du joueur vers la scène
var kind_id := ""
var waited := 0.0
var _clear_in := -1.0
var _seq := 0


func _init(g: Node) -> void:
	game = g


static func yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


static func right_of(f: Vector3) -> Vector3:
	return Vector3(-f.z, 0.0, f.x)


func active() -> bool:
	return not keys.is_empty()


func _free(p: Vector3) -> bool:
	return game._spot_ok(p)


func _pick_center(pl: Vector3, f: Vector3) -> Vector3:
	# Un point libre devant le joueur, dans le même quartier, assez dégagé pour deux personnes côte à côte.
	var zid: String = Transit.zone_at(pl)
	for dist in [9.0, 7.5, 11.0, 6.0]:
		for ang in [0.0, 0.45, -0.45, 0.9, -0.9]:
			var d := f.rotated(Vector3.UP, ang)
			var p: Vector3 = pl + d * dist
			p.y = pl.y
			var r := right_of(d)
			if Transit.zone_at(p) == zid and _free(p) and _free(p + r * 0.7) and _free(p - r * 0.7) and _free(p + d * 1.2):
				fwd = d
				return p
	return Vector3.INF


func _make(model: String, pos: Vector3, yaw: float, routine: Array, opts := {}) -> String:
	_seq += 1
	var key := "evt_%d" % _seq
	var o := {"zone": game.zone}
	o.merge(opts)
	game.spawn_pedestrian(key, model, pos, yaw, "flaneur", routine, o)
	keys.append(key)
	return key


func _gest(pos: Vector3, yaw: float, name: String, dur: Variant = 1.6) -> Dictionary:
	return {"to": pos, "act": "gesture:" + name, "face": yaw, "dur": dur, "label": name}


func stage(id: String) -> bool:
	clear()
	if not CUES.has(id) or game.life == null:
		return false
	var pl: Vector3 = game.player.global_position
	var f: Vector3 = -game.player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var c := _pick_center(pl, f)
	if c == Vector3.INF:
		return false
	center = c
	kind_id = id
	waited = 0.0
	var r := right_of(fwd)
	var toward_player := yaw_to(-fwd)           # regarde le joueur
	match id:
		"altercation":
			var pa := c - r * 0.55
			var pb := c + r * 0.55
			var ya := yaw_to(r)
			var yb := yaw_to(-r)
			_make("crowd_0", pa, ya, [_gest(pa, ya, "ual_punch", Vector2(1.0, 1.6)), _gest(pa, ya, "g_hand_out", 1.4), _gest(pa, ya, "ual_punch", Vector2(1.0, 1.6)), _gest(pa, ya, "g_shrug", 1.2)])
			_make("crowd_3", pb, yb, [_gest(pb, yb, "g_hand_out", 1.6), _gest(pb, yb, "ual_hit", 1.2), _gest(pb, yb, "g_shrug", 1.4), _gest(pb, yb, "ual_punch", Vector2(1.0, 1.6))])
			for i in 3:                                # des badauds, qui regardent sans bouger
				var pw := c + fwd * (-3.0 - i * 0.4) + r * (-2.2 + i * 2.2)
				if _free(pw):
					_make(["crowd_5", "crowd_2", "crowd_7"][i], pw, yaw_to(c - pw), [_gest(pw, yaw_to(c - pw), "g_cross_arms", Vector2(3.0, 6.0))])
		"vol":
			var pg := c + r * 1.6
			_make("crowd_1", pg, yaw_to(-r), [_gest(pg, yaw_to(-r), "ual_hit", 1.4), _gest(pg, yaw_to(-r), "g_hand_out", 2.0)])
			var away := pl - fwd * 16.0 + r * 1.4        # il file droit sur le joueur, puis plus loin derrière lui
			_make("crowd_4", c, toward_player, [{"to": away, "face": yaw_to(-fwd), "dur": 0.2, "label": "file avec le sac"}, {"park": true}], {"vmax": 3.4})
		"controle":
			var p1 := c - r * 0.9
			var p2 := c + r * 0.9
			_make("police_m", p1, toward_player, [_gest(p1, toward_player, "g_hand_out", 2.0), _gest(p1, toward_player, "g_beckon", 1.6)])
			_make("police_f", p2, toward_player, [_gest(p2, toward_player, "g_cross_arms", Vector2(3.0, 5.0)), _gest(p2, toward_player, "g_notebook", 2.0)])
			var pq := c + fwd * 1.8 + r * 0.4
			if _free(pq):
				_make("crowd_6", pq, yaw_to(c - pq), [_gest(pq, yaw_to(c - pq), "g_phone", Vector2(3.0, 5.0))])
		"rencontre":
			_make("crowd_6", c, toward_player, [_gest(c, toward_player, "g_beckon", 2.0), _gest(c, toward_player, "g_hand_out", 2.0), _gest(c, toward_player, "g_cross_arms", 1.6)])
		"renseignement":
			_make("crowd_1", c, toward_player, [_gest(c, toward_player, "g_wave", 1.8), _gest(c, toward_player, "g_beckon", 2.0), _gest(c, toward_player, "ual_talk", 2.0)])
	return not keys.is_empty()


func trigger_dist() -> float:
	return float(TRIGGER_DIST.get(kind_id, 5.0))


func lead_position() -> Vector3:
	# Là où se passe l'action : le premier figurant (le voleur court, les autres restent sur place).
	var k: String = keys[keys.size() - 1] if kind_id == "vol" else keys[0]
	var n: Node3D = game.world.actor(k)
	return n.global_position if n != null else center


func ready_for_choice(delta: float) -> bool:
	# Le choix s'ouvre quand le joueur est assez près de l'action, ou après un moment.
	if keys.is_empty():
		return true
	waited += delta
	var pl: Vector3 = game.player.global_position
	var d := Vector2(pl.x - lead_position().x, pl.z - lead_position().z).length()
	return d < trigger_dist() or waited > MAX_WAIT


func freeze() -> void:
	# Le choix est ouvert : tout le monde se fige dans sa pose.
	for k in keys:
		var a = game.life.get_agent(k)
		if a != null:
			a.owner = "scene"
			a.v = 0.0


func _away(k: String, dir: Vector3, dist := 14.0) -> Dictionary:
	var n: Node3D = game.world.actor(k)
	var p: Vector3 = (n.global_position if n != null else center) + dir * dist
	return {"to": p, "dur": 0.2, "label": "s'éloigne"}


func react(id: String, idx: int) -> void:
	# Ce qui se passe sous les yeux du joueur selon son choix, puis les figurants repartent.
	if keys.is_empty():
		return
	var r := right_of(fwd)
	for k in keys:
		var a = game.life.get_agent(k)
		if a != null:
			a.owner = "life"
	var n0: Node3D = game.world.actor(keys[0])
	var p0: Vector3 = n0.global_position if n0 != null else center
	match id:
		"altercation":
			var ka: String = keys[0]
			var kb: String = keys[1] if keys.size() > 1 else keys[0]
			var pa: Vector3 = game.world.actor(ka).global_position
			var pb: Vector3 = game.world.actor(kb).global_position
			var ya := yaw_to(pb - pa)
			var yb := yaw_to(pa - pb)
			if idx == 2:                              # le joueur passe son chemin : ça dégénère
				game.life.set_routine(ka, [_gest(pa, ya, "ual_punch", 0.9), _gest(pa, ya, "ual_punch", 0.9), _gest(pa, ya, "ual_punch", 1.0), _away(ka, -r), {"park": true}])
				game.life.set_routine(kb, [_gest(pb, yb, "ual_hit", 1.1), _gest(pb, yb, "ual_hit", 1.1), _gest(pb, yb, "ual_hit_head", 1.4), _away(kb, r), {"park": true}])
			else:                                     # ils reculent, l'un hausse les épaules, ils partent chacun de leur côté
				game.life.set_routine(ka, [_gest(pa, ya, "g_shrug", 1.8), _away(ka, -r), {"park": true}])
				game.life.set_routine(kb, [_gest(pb, yb, "g_hand_out", 1.6), _away(kb, r), {"park": true}])
			for i in range(2, keys.size()):
				game.life.set_routine(keys[i], [_away(keys[i], (-fwd + r * (i - 3)).normalized(), 10.0), {"park": true}])
		"vol":
			var thief: String = keys[keys.size() - 1]
			var granny: String = keys[0]
			var tp: Vector3 = game.world.actor(thief).global_position
			if idx == 2:                              # le voleur file, la vieille dame reste sur le trottoir
				game.life.set_routine(thief, [{"to": tp - fwd * 18.0, "dur": 0.2, "label": "file"}, {"park": true}])
			else:                                     # il est bloqué, ou trébuche : il se relève, lâche tout, repart
				game.life.set_routine(thief, [_gest(tp, yaw_to(-fwd), "ual_hit", 1.6), {"to": tp - fwd * 18.0, "dur": 0.2, "label": "s'enfuit"}, {"park": true}])
			var gp: Vector3 = game.world.actor(granny).global_position
			game.life.set_routine(granny, [_gest(gp, yaw_to(p0 - gp), "g_wave" if idx == 0 else "g_hand_out", 3.0), {"park": true}])
		"controle":
			for k in keys:
				var kp: Vector3 = game.world.actor(k).global_position
				var yy := yaw_to(game.player.global_position - kp)
				game.life.set_routine(k, [_gest(kp, yy, "g_beckon" if idx == 0 else "g_hand_out", 2.2), _gest(kp, yy, "g_notebook", 2.0), {"park": true}])
		_:
			for k in keys:
				var kp2: Vector3 = game.world.actor(k).global_position
				game.life.set_routine(k, [_gest(kp2, yaw_to(game.player.global_position - kp2), "g_wave" if idx == 0 else "g_shrug", 2.0), _away(k, fwd, 10.0), {"park": true}])
	_clear_in = 22.0


func update(delta: float) -> void:
	if _clear_in > 0.0:
		_clear_in -= delta
		if _clear_in <= 0.0:
			clear()


func clear() -> void:
	# Les figurants quittent la scène : plus de pilote, plus de corps, plus de modèle.
	for k in keys:
		var n: Node3D = game.world.actor(k)
		game.life.release(k)
		game.world.rennes.extras.erase(k)
		game.world.motion_of.erase(k)
		game.world.anim_players.erase(k)
		if n != null and is_instance_valid(n):
			n.queue_free()
	keys.clear()
	kind_id = ""
	_clear_in = -1.0
