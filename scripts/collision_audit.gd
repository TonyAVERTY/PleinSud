extends Node
const METRO_RENNES := preload("res://scripts/rennes.gd")
# Audit des collisions : scénarios joués avec le vrai contrôleur du joueur (Input simulé, physique réelle).
# Lancé par --autotest=collisions (fonctionne en headless). Les lignes « DEFAUT » décrivent ce qui est cassé.

const Transit := preload("res://scripts/transit.gd")

var game: Node
var failures := 0
var defects: Array = []


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   : ", label)
	else:
		failures += 1
		print("  ECHEC: ", label)


func note(label: String) -> void:
	defects.append(label)
	print("  DEFAUT: ", label)


# ---------------------------------------------------------------- outils

func frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func ensure_control() -> void:
	# Reprise de contrôle : ferme l'appel de Yanis / les dialogues / le téléphone qui coupent les commandes.
	var guard := 0
	while (game.dialog_open or game.phone_open) and guard < 12:
		if game.dialog_open:
			game.choose_dialog(0)
		if game.phone_open:
			game.toggle_phone()
		guard += 1
	game.busy = false
	game.player.controls_enabled = true


func place(pos: Vector3, yaw: float) -> void:
	ensure_control()
	var p = game.player
	p.global_position = pos
	p.rotation.y = yaw
	p.velocity = Vector3.ZERO
	p.set_pitch(0.0)


func press(actions: Array, on := true) -> void:
	for a in actions:
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)


func yaw_for(dir: Vector3) -> float:
	# le joueur avance vers -Z local : yaw tel que (-sin, -cos) = dir
	return atan2(-dir.x, -dir.z)


func walk(seconds: float, actions := ["move_forward"]) -> void:
	ensure_control()
	press(actions, true)
	await frames(int(seconds * float(Engine.physics_ticks_per_second)))
	press(actions, false)
	await frames(3)


func space() -> PhysicsDirectSpaceState3D:
	return game.player.get_world_3d().direct_space_state


func capsule_free(pos: Vector3) -> bool:
	# La capsule du joueur posée en pos (pieds) touche-t-elle quelque chose ?
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.9, 0))
	q.collision_mask = 3
	q.exclude = [game.player.get_rid()]
	return space().intersect_shape(q, 1).is_empty()


func ground_at(x: float, z: float, from_y := 3.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, -3.0, z), 1, [game.player.get_rid()])
	var h := space().intersect_ray(q)
	if h.is_empty():
		return -99.0
	if absf(float(h["position"].y) - from_y) < 0.01:
		return -98.0       # point de départ dans un volume plein (étal, meuble, bâtiment) : pas un sol praticable
	return h["position"].y


# ---------------------------------------------------------------- scénarios

func run(g: Node) -> int:
	game = g
	await frames(5)
	game.camp.shutters_open = true
	game.camp.door["open"] = false
	game._sync_world()
	game._spy_cd = 1.0e9          # les patrouilleurs ne doivent pas se mettre à poursuivre le joueur pendant les mesures
	game._arrest_cd = 1.0e9
	var only := OS.get_environment("AUDIT_ONLY")
	if only == "" or only.contains("door"):
		await _scenario_door()
		await _scenario_door_details()
	if only == "" or only.contains("steps"):
		await _scenario_steps()
	if only == "" or only.contains("river"):
		await _scenario_river()
	if only == "" or only.contains("wall_slide"):
		await _scenario_wall_slide()
	if only == "" or only.contains("window_run"):
		await _scenario_window_run()
	if only == "" or only.contains("low_fps"):
		await _scenario_low_fps()
	if only == "" or only.contains("ground_and_steps"):
		await _scenario_ground_and_steps()
	if only == "" or only.contains("interaction_occlusion"):
		await _scenario_interaction_occlusion()
	if only == "" or only.contains("saved_position"):
		await _scenario_saved_position()
	if only == "" or only.contains("spawn_points"):
		await _scenario_spawn_points()
	if only == "" or only.contains("vehicles"):
		await _scenario_vehicles()
	if only == "" or only.contains("npc_walk_into"):
		await _scenario_npc_walk_into()
	if only == "" or only.contains("npc_bodies"):
		await _scenario_npc_bodies()
	print("  --- %d défaut(s) relevé(s)" % defects.size())
	return failures


func _scenario_door() -> void:
	print("== Porte du studio")
	var w = game.world
	# fermée : on ne passe pas
	game.camp.door["open"] = false
	w.set_door(false)
	place(Vector3(0.0, 0.05, 1.0), 0.0)      # face à la porte (vers -Z)
	await frames(3)
	await walk(1.5)
	check(game.player.global_position.z > -0.9, "porte fermée : le joueur est arrêté (z=%.2f)" % game.player.global_position.z)
	# ouverte : on passe, au centre, en biais, en sprint, dans les deux sens, plusieurs fois
	for cycle in range(4):
		game.camp.door["open"] = true
		w.set_door(true)
		await frames(2)
		for off in [0.0, -0.15, 0.3]:
			place(Vector3(off, 0.05, 1.0), 0.0)
			await frames(3)
			await walk(1.6)
			var z: float = game.player.global_position.z
			check(z < -2.0, "porte ouverte (cycle %d, décalage %.2f) : passage vers l'intérieur (z=%.2f)" % [cycle, off, z])
			place(Vector3(off, 0.05, -2.5), PI)
			await frames(3)
			await walk(1.6)
			z = game.player.global_position.z
			check(z > 0.5, "porte ouverte (cycle %d, décalage %.2f) : passage vers la rue (z=%.2f)" % [cycle, off, z])
		game.camp.door["open"] = false
		w.set_door(false)
		await frames(2)
	# en sprint, en diagonale
	game.camp.door["open"] = true
	w.set_door(true)
	place(Vector3(-0.9, 0.05, 2.0), yaw_for(Vector3(0.45, 0, -1).normalized()))
	await frames(3)
	press(["sprint"], true)
	await walk(1.2)
	press(["sprint"], false)
	check(game.player.global_position.z < -1.5, "porte : passage en sprint et en diagonale (z=%.2f)" % game.player.global_position.z)
	game.camp.door["open"] = false
	w.set_door(false)


func _scenario_door_details() -> void:
	print("== Porte : battant et fermeture")
	var w = game.world
	game.camp.door["open"] = true
	w.set_door(true)
	await frames(3)
	var q := PhysicsRayQueryParameters3D.create(Vector3(-1.5, 1.0, -1.7), Vector3(0.0, 1.0, -1.7), 1, [game.player.get_rid()])
	var h := space().intersect_ray(q)
	check(not h.is_empty() and absf(h["position"].x + 0.58) < 0.12, "porte ouverte : le battant a une collision à sa place (x=%.2f)" % (h["position"].x if not h.is_empty() else 9.0))
	var q2 := PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.0, 0.5), Vector3(0.0, 1.0, -2.5), 1, [game.player.get_rid()])
	check(space().intersect_ray(q2).is_empty(), "porte ouverte : le passage central est dégagé")
	game.camp.door["open"] = false
	w.set_door(false)
	await frames(3)
	var q3 := PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.0, 0.5), Vector3(0.0, 1.0, -2.5), 1, [game.player.get_rid()])
	check(not space().intersect_ray(q3).is_empty(), "porte fermée : le passage est bouché")
	var q4 := PhysicsRayQueryParameters3D.create(Vector3(-1.5, 1.0, -1.7), Vector3(0.0, 1.0, -1.7), 1, [game.player.get_rid()])
	check(space().intersect_ray(q4).is_empty(), "porte fermée : plus d'ancien battant resté en place dans la pièce")
	# fermer la porte sur le joueur est refusé
	game.camp.door["open"] = true
	w.set_door(true)
	place(Vector3(0.0, 0.05, -1.1), 0.0)
	game._door_do("close")
	check(bool(game.camp.door["open"]), "fermer la porte alors qu'on est dans le passage : refusé")
	place(Vector3(0.0, 0.05, 1.0), 0.0)
	game._door_do("close")
	check(not bool(game.camp.door["open"]), "fermer la porte depuis la rue : accepté")
	w.set_door(false)


func _scenario_steps() -> void:
	print("== Marches et bordures (obstacles de test posés dans la rue)")
	var heights := [0.08, 0.2, 0.3, 0.45, 0.8]
	var made: Array = []
	for i in range(heights.size()):
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.0, heights[i], 6.0)
		cs.shape = sh
		b.add_child(cs)
		b.position = Vector3(-12.0 + i * 5.0, heights[i] * 0.5, 4.5)
		game.world.add_child(b)
		made.append(b)
	await frames(3)
	for i in range(heights.size()):
		var hh: float = heights[i]
		var bx: float = -12.0 + i * 5.0
		for mode in ["marche", "sprint"]:
			place(Vector3(bx - 2.0, 0.05, 4.5), yaw_for(Vector3(1, 0, 0)))
			await frames(3)
			if mode == "sprint":
				press(["sprint"], true)
			await walk(1.2 if mode == "marche" else 0.9)
			press(["sprint"], false)
			var px: float = game.player.global_position.x
			var py: float = game.player.global_position.y
			if hh <= 0.3:
				check(px > bx + 1.0, "obstacle de %.2f m (%s) : franchi (x=%.1f, y=%.2f)" % [hh, mode, px, py])
			else:
				check(px < bx - 0.3, "obstacle de %.2f m (%s) : bloque comme un mur (x=%.1f)" % [hh, mode, px])
		# redescente de l'autre côté
		if hh <= 0.3:
			place(Vector3(bx + 0.45, hh + 0.05, 4.5), yaw_for(Vector3(1, 0, 0)))
			await frames(3)
			await walk(0.8)
			check(game.player.global_position.y < 0.08 and game.player.global_position.x > bx + 1.0, "obstacle de %.2f m : descente en marchant, sans rester en l'air (y=%.2f)" % [hh, game.player.global_position.y])
	for b in made:
		b.queue_free()
	await frames(2)


func _scenario_river() -> void:
	print("== République : rivière, pont, parapets")
	var ox := 400.0
	game.world.rennes.show_zone("republique")
	await frames(3)
	# sauter + sprinter contre le parapet depuis la rive nord et la rive sud
	for z0 in [-6.0, 6.0]:
		place(Vector3(ox + 10.0, 0.05, z0), yaw_for(Vector3(0, 0, -signf(z0))))
		await frames(3)
		press(["sprint", "jump"], true)
		await walk(1.6, ["move_forward"])
		press(["sprint", "jump"], false)
		check(absf(game.player.global_position.z) > 3.0, "parapet côté z=%.0f : impossible à franchir en sautant (z=%.2f)" % [z0, game.player.global_position.z])
	# du milieu du pont vers les côtés
	for dirx in [1.0, -1.0]:
		place(Vector3(ox, 0.05, 0.0), yaw_for(Vector3(dirx, 0, 0)))
		await frames(3)
		press(["sprint", "jump"], true)
		await walk(1.6, ["move_forward"])
		press(["sprint", "jump"], false)
		check(absf(game.player.global_position.x - ox) < 2.7 and game.player.global_position.y > -0.3, "bord du pont (sens %.0f) : garde-corps, on ne tombe pas dans la rivière (x=%.1f, y=%.2f)" % [dirx, game.player.global_position.x - ox, game.player.global_position.y])
	# traversée normale du pont, d'une rive à l'autre
	place(Vector3(ox, 0.05, -6.0), yaw_for(Vector3(0, 0, 1)))
	await frames(3)
	await walk(3.0)
	check(game.player.global_position.z > 3.5, "le pont reste franchissable d'une rive à l'autre (z=%.1f)" % game.player.global_position.z)
	game.world.rennes.show_zone("gares")


func _scenario_wall_slide() -> void:
	print("== Longer une façade en diagonale")
	# façade nord de la rue de Gares : mur du bâtiment de gauche, z = -1.0 (face sud)
	var dir := Vector3(1.0, 0.0, -0.45).normalized()
	for start_x in [-22.0, -9.0, 4.0]:
		place(Vector3(start_x, 0.05, 1.5), yaw_for(dir))
		await frames(3)
		var x0: float = game.player.global_position.x
		var xs: Array = []
		var flips := 0
		var prev_vx := 0.0
		ensure_control()
		press(["move_forward"], true)
		for i in range(150):
			await get_tree().physics_frame
			xs.append(game.player.global_position.x)
			var vx: float = game.player.velocity.x
			if prev_vx != 0.0 and signf(vx) != signf(prev_vx) and absf(vx) > 0.05:
				flips += 1
			prev_vx = vx
		press(["move_forward"], false)
		var dx: float = game.player.global_position.x - x0
		# vitesse le long du mur attendue : SPEED * cos(angle) ≈ 3.8 m/s sur 2,5 s ; on tolère un frottement
		check(dx > 6.0, "longer le mur depuis x=%.0f : progression %.1f m en 2,5 s" % [start_x, dx])
		check(flips == 0, "longer le mur depuis x=%.0f : aucune oscillation de vitesse (%d inversions)" % [start_x, flips])


func _scenario_window_run() -> void:
	print("== Courir contre une vitre et un mur")
	var w = game.world
	for fx in [-1.9, 1.9, -0.9, 3.5]:
		place(Vector3(fx, 0.05, 2.0), 0.0)
		await frames(3)
		press(["sprint"], true)
		await walk(1.5)
		press(["sprint"], false)
		var z: float = game.player.global_position.z
		check(z > -1.0, "sprint contre la façade à x=%.1f : arrêté (z=%.2f)" % [fx, z])
	# de l'intérieur vers la fenêtre
	for fx in [-1.9, 1.9]:
		place(Vector3(fx, 0.05, -3.0), PI)
		await frames(3)
		press(["sprint"], true)
		await walk(1.5)
		press(["sprint"], false)
		var z2: float = game.player.global_position.z
		check(z2 < -1.1, "sprint depuis l'intérieur contre la fenêtre x=%.1f : arrêté (z=%.2f)" % [fx, z2])


func _scenario_low_fps() -> void:
	print("== Traversée à faible fréquence physique")
	var old := Engine.physics_ticks_per_second
	for hz in [20, 30, 60, 144]:
		Engine.physics_ticks_per_second = hz
		await frames(3)
		for fx in [-1.9, 1.9]:
			place(Vector3(fx, 0.05, 2.0), 0.0)
			await frames(2)
			press(["sprint"], true)
			await walk(1.5)
			press(["sprint"], false)
			var z: float = game.player.global_position.z
			check(z > -1.0, "physique à %d Hz : pas de traversée de la vitre/mur à x=%.1f (z=%.2f)" % [hz, fx, z])
	Engine.physics_ticks_per_second = old
	await frames(3)


func _scenario_ground_and_steps() -> void:
	print("== Sol : trous et marches")
	var holes := 0
	var steps := 0
	var worst := 0.0
	for zid in Transit.ZONES:
		var z: Dictionary = Transit.ZONES[zid]
		var o: Vector3 = z["origin"]
		var r: Rect2 = z["rect"]
		var prev_row: Array = []
		for ix in range(int(r.size.x)):
			var row: Array = []
			for iz in range(int(r.size.y)):
				var x := o.x + r.position.x + 0.5 + float(ix)
				var zz := o.z + r.position.y + 0.5 + float(iz)
				var h := ground_at(x, zz, 0.35)
				row.append(h)
				if METRO_RENNES.METRO.has(zid) and METRO_RENNES.metro_hole(zid).grow(0.05).has_point(Vector2(x, zz)):
					row[iz] = -60.0          # trémie de métro : volontaire, fermée par une barrière (contrôlée plus bas)
					continue
				if h < -98.5:
					holes += 1
					if holes <= 8 or holes % 40 == 0:
						note("trou (pas de sol) dans %s en (%.1f, %.1f)" % [zid, x, zz])
				if iz > 0 and row[iz - 1] > -50.0 and h > -50.0 and absf(h - row[iz - 1]) > 0.04:
					steps += 1
					worst = maxf(worst, absf(h - row[iz - 1]))
					if steps <= 6:
						note("marche de %.2f m dans %s en (%.1f, %.1f)" % [absf(h - row[iz - 1]), zid, x, zz])
			prev_row = row
	check(holes == 0, "aucun trou dans les zones jouables (%d cellules sans sol)" % holes)
	# trémies de métro : un rayon tombant d'en haut doit être arrêté par la barrière (on ne tombe pas dans l'escalier)
	var open_pits := 0
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	for zid in METRO_RENNES.METRO:
		var hr: Rect2 = METRO_RENNES.metro_hole(zid)
		for k in range(5):
			var p := hr.position + hr.size * Vector2(0.2 + 0.15 * k, 0.5)
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 3.0, p.y), Vector3(p.x, -3.0, p.y))
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty() or float(hit["position"].y) < 0.9:
				open_pits += 1
				note("trémie de métro ouverte dans %s en (%.1f, %.1f)" % [zid, p.x, p.y])
	check(open_pits == 0, "trémies de métro fermées par leur barrière (%d points ouverts)" % open_pits)
	var low: Array = []
	for b in game.world.find_children("*", "StaticBody3D", true, false):
		if b.get_child_count() == 0 or not (b.get_child(0) is CollisionShape3D):
			continue
		var cs := b.get_child(0) as CollisionShape3D
		if not (cs.shape is BoxShape3D):
			continue
		var bs := (cs.shape as BoxShape3D).size
		var gc := cs.global_transform.origin
		var top := gc.y + bs.y * 0.5
		var bottom := gc.y - bs.y * 0.5
		if top > 0.04 and top <= 0.45 and bottom < 0.12 and bs.x < 30.0 and bs.z < 30.0:
			low.append("%s en (%.1f, %.1f) hauteur %.2f taille %.1f x %.1f" % [b.get_parent().name, gc.x, gc.z, top, bs.x, bs.z])
	print("  info : %d petits obstacles solides (hauteur <= 45 cm) : %s" % [low.size(), str(low.slice(0, 8))])
	print("  info : %d cellules avec une marche > 4 cm (max %.2f m)" % [steps, worst])
	for pt in [Vector2(183.5, -8.5), Vector2(184.5, -6.5), Vector2(187.5, -8.5)]:
		var rq := PhysicsRayQueryParameters3D.create(Vector3(pt.x, 0.35, pt.y), Vector3(pt.x, -1.0, pt.y), 1, [game.player.get_rid()])
		var hh := space().intersect_ray(rq)
		var cn: Node = hh.get("collider", null)
		var cs2: CollisionShape3D = cn.get_child(0) if cn != null and cn.get_child_count() > 0 else null
		print("  info : sonde (%.1f, %.1f) : sol à %.2f, objet %s taille %s" % [pt.x, pt.y, hh.get("position", Vector3(0, -99, 0)).y, str(cn.get_parent().name) if cn != null else "-", str((cs2.shape as BoxShape3D).size) if cs2 != null and cs2.shape is BoxShape3D else "?"])


func _old_rule_would_target(key: String) -> bool:
	# L'ancienne règle (sans rayon) : portée et cône de visée seulement.
	var a: Node3D = game.world.actor(key)
	var origin: Vector3 = game.player.look_origin()
	var to: Vector3 = a.global_position + Vector3(0, 1.2, 0) - origin
	return Vector2(to.x, to.z).length() <= game.INTERACT_DIST and game.player.look_dir().dot(to.normalized()) > 0.9


func _aim_at(key: String) -> void:
	var a: Node3D = game.world.actor(key)
	var tq: Vector3 = (a.global_position + Vector3(0, 1.2, 0)) - game.player.look_origin()
	game.player.rotation.y = atan2(-tq.x, -tq.z)
	game.player.set_pitch(atan2(tq.y, Vector2(tq.x, tq.z).length()))


func _scenario_interaction_occlusion() -> void:
	print("== Interaction à travers un obstacle")
	var w = game.world
	var key := "laverie"
	var npc: Node3D = w.actor(key)
	var home: Vector3 = npc.position
	var cases := [
		["porte fermée du studio", Vector3(0.0, 0.0, -1.9), Vector3(0.0, 0.05, 0.2)],
		["mur plein de la façade", Vector3(-3.0, 0.0, -1.9), Vector3(-3.0, 0.05, 0.2)],
		["vitre de la fenêtre", Vector3(-1.9, 0.0, -1.9), Vector3(-1.9, 0.05, 0.2)],
	]
	game.camp.door["open"] = false
	w.set_door(false)
	for c in cases:
		npc.position = c[1]
		place(c[2], 0.0)
		_aim_at(key)
		await frames(4)
		var old: bool = _old_rule_would_target(key)
		var seen: String = game._look_target(game.INTERACT_DIST)
		if old:
			note("sans rayon, on pouvait viser un PNJ à travers : %s" % c[0])
		check(seen != key, "PNJ derrière %s : non ciblable (ancienne règle l'aurait ciblé : %s)" % [c[0], str(old)])
	# porte ouverte : ciblable de l'autre côté
	game.camp.door["open"] = true
	w.set_door(true)
	npc.position = Vector3(0.1, 0.0, -1.9)
	place(Vector3(0.1, 0.05, 0.2), 0.0)
	_aim_at(key)
	await frames(4)
	check(game._look_target(game.INTERACT_DIST) == key, "porte ouverte : le PNJ est ciblable")
	game.camp.door["open"] = false
	w.set_door(false)
	# en clair : ciblable, de face comme de côté
	npc.position = home
	for off in [Vector3(0, 0.05, 1.4), Vector3(1.3, 0.05, 0.6), Vector3(-1.2, 0.05, 0.9)]:
		game.player.global_position = npc.global_position + off
		_aim_at(key)
		await frames(4)
		check(game._look_target(game.INTERACT_DIST) == key, "terrain dégagé (approche %s) : PNJ ciblable" % str(off))
	# stabilité : un léger tremblement de la visée au bord ne fait pas clignoter la cible
	game.player.global_position = npc.global_position + Vector3(0, 0.05, 1.4)
	_aim_at(key)
	var base_yaw: float = game.player.rotation.y
	var changes := 0
	var prev := ""
	for i in range(60):
		game.player.rotation.y = base_yaw + deg_to_rad(24.0 + sin(float(i) * 1.7) * 1.6)     # bord du cône
		await get_tree().process_frame
		var cur: String = game._look_target(game.INTERACT_DIST)
		if i > 0 and cur != prev:
			changes += 1
		prev = cur
	check(changes <= 2, "visée au bord de la cible : %d changements d'état en 60 images (pas de clignotement)" % changes)
	game._prev_target = ""


func _scenario_saved_position() -> void:
	print("== Position sauvegardée devenue invalide")
	var w = game.world
	game.camp.door["open"] = false
	w.set_door(false)
	await frames(3)
	# position valide : inchangée
	var ok_pos := Vector3(-2.0, 0.05, -2.5)
	check(game.find_free_position(ok_pos).distance_to(ok_pos) < 0.01, "position libre : conservée")
	# dans le lit, dans un mur, dans le battant de la porte fermée, dans une vitre : un point libre voisin, même quartier, même niveau
	var bad := {"dans le lit": Vector3(-2.4, 0.2, -5.6), "dans la façade": Vector3(-3.0, 0.05, -1.1), "dans la porte fermée": Vector3(0.0, 0.05, -1.1),
		"dans la vitre": Vector3(-1.9, 0.05, -1.1), "dans le mobilier": Vector3(2.6, 0.05, -3.2)}
	for k in bad:
		var v: Vector3 = bad[k]
		var f: Vector3 = game.find_free_position(v)
		check(f.distance_to(v) > 0.05 and f.distance_to(v) < 7.0 and capsule_free(f + Vector3(0, 0.02, 0)) and absf(f.y - 0.05) < 0.4 and Transit.zone_at(f) == Transit.zone_at(v),
			"position %s : déplacée vers un point libre proche (%.1f, %.1f, %.1f)" % [k, f.x, f.y, f.z])
	# chargement réel : la validation s'exécute après le chargement
	game.player.global_position = Vector3(0.0, 0.05, -1.1)
	game._validate_player_position()
	await frames(6)
	check(capsule_free(game.player.global_position + Vector3(0, 0.02, 0)), "après chargement : joueur sorti de la porte fermée")


func _scenario_spawn_points() -> void:
	print("== Points d'apparition")
	var pts := {"nouvelle partie": game.world.spawn, "réveil (respawn)": game.RESPAWN_POS}
	for zid in Transit.ZONES:
		pts["arrivée " + zid] = (Transit.ZONES[zid]["origin"] as Vector3) + (Transit.ZONES[zid]["arrive"] as Vector3)
	for k in pts:
		var p: Vector3 = pts[k]
		var free := capsule_free(p + Vector3(0, 0.02, 0))
		var gy := ground_at(p.x, p.z, p.y + 1.0)
		if not free:
			note("point d'apparition « %s » (%.1f, %.1f, %.1f) : la capsule est dans un obstacle" % [k, p.x, p.y, p.z])
		if gy < -50.0 or absf(gy - p.y) > 0.3:
			note("point d'apparition « %s » : sol absent ou éloigné (sol à %.2f, joueur à %.2f)" % [k, gy, p.y])
		check(free and gy > -50.0 and absf(gy - p.y) <= 0.3, "apparition « %s » : libre et au sol" % k)


func _scenario_vehicles() -> void:
	print("== Véhicules et objets volumineux")
	var w = game.world
	# voiture du joueur : visible dans chaque quartier où elle peut se garer
	game.camp.owns_car = true
	var seen_no_body := 0
	for zid in Transit.PARKING:
		var pk: Vector3 = Transit.PARKING[zid]
		var o: Vector3 = Transit.ZONES[zid]["origin"] if Transit.ZONES.has(zid) else Vector3.ZERO
		var from := o + pk + Vector3(-6.0, 0.9, 0.0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(12.0, 0.0, 0.0), 1, [game.player.get_rid()])
		var h := space().intersect_ray(q)
		if h.is_empty():
			seen_no_body += 1
	if seen_no_body > 0:
		note("la voiture garée n'a aucune collision dans %d quartier(s) : on la traverse" % seen_no_body)
	print("  info : voitures sans collision : %d / %d" % [seen_no_body, Transit.PARKING.size()])


func _scenario_npc_walk_into() -> void:
	print("== Un PNJ qui marche vers le joueur immobile")
	var w = game.world
	var cop: Node3D = w.actor("police_1")
	# la patrouille longe z = 1,3 : le joueur se plante sur son chemin et attend
	cop.position = Vector3(-4.0, 0.0, 1.3)
	w.rennes.patrol[0]["dir"] = 1.0
	place(Vector3(0.0, 0.05, 1.3), 0.0)
	await frames(2)
	var start: Vector3 = game.player.global_position
	var max_dev := 0.0
	var max_y := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 7000:
		await get_tree().physics_frame
		max_dev = maxf(max_dev, game.player.global_position.distance_to(start))
		max_y = maxf(max_y, game.player.global_position.y)
	print("  info : le policier a traversé la position du joueur : déviation max %.2f m, hauteur max %.2f m" % [max_dev, max_y])
	check(max_y < 0.3, "le joueur n'est pas projeté en l'air par un PNJ qui lui marche dessus (y max %.2f)" % max_y)
	check(max_dev < 2.0, "le joueur n'est pas catapulté (déviation %.2f m)" % max_dev)
	# un geste de la main d'un PNJ ne pousse pas le joueur
	var ya: Node3D = w.actor("yanis")
	var mot = w.motion_of.get("yanis")
	game.player.global_position = ya.global_position + Vector3(0.0, 0.05, -0.75)
	await frames(2)
	var before: Vector3 = game.player.global_position
	if mot != null:
		mot.play_gesture("g_hand_out")
	await frames(90)
	check(game.player.global_position.distance_to(before) < 0.05, "un geste de la main ne pousse pas le joueur (déplacement %.3f m)" % game.player.global_position.distance_to(before))


func _scenario_npc_bodies() -> void:
	print("== Corps des PNJ")
	var w = game.world
	var bad := 0
	for k in w.actor_keys():
		var a: Node3D = w.actor(k)
		if a == null:
			continue
		var body: StaticBody3D = null
		for c in a.get_children():
			if c is StaticBody3D:
				body = c
		if body == null:
			bad += 1
			continue
		var cs := body.get_child(0) as CollisionShape3D
		if cs == null:
			bad += 1
	var sans: Array = []
	for k in w.actor_keys():
		var a2: Node3D = w.actor(k)
		var has := false
		for c2 in a2.get_children():
			if c2 is StaticBody3D:
				has = true
		if not has:
			sans.append(k)
	check(bad == 0, "chaque PNJ a un corps de collision (sans : %s)" % str(sans))
