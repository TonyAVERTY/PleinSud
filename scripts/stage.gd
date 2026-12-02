extends Node
# Mise en scène : ce qu'un personnage fait, le jeu le montre. Les dialogues ne gardent que la parole.
# (Règle vérifiée par le test « narration » : aucun texte ne raconte le geste d'un personnage.)

const Voices := preload("res://scripts/voices.gd")

var game: Node
var _looks := {}            # clé -> Node3D temporaire visé par le regard
var _cars: Array = []
var _borrowed := {}        # clé -> position d'origine (rendue après la scène)


func setup(g: Node) -> void:
	game = g


func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _mot(key: String) -> NpcMotion:
	return game.world.motion_of.get(key)


func face_player(key: String, secs := 4.0, gesture := "") -> void:
	# il se tourne vers le joueur (et peut faire un geste : tendre la main, prendre, montrer…)
	game._attend(key, secs, gesture)


func gesture(key: String, g: String) -> void:
	var m := _mot(key)
	if m != null:
		m.hide_all_props()
		m.play_gesture(g)


func look_at(key: String, point: Vector3, secs := 2.5, body := false) -> void:
	# le regard (et le buste si body) se pose sur un point du décor, puis revient
	var m := _mot(key)
	if m == null:
		return
	var t: Node3D = _looks.get(key)
	if t == null or not is_instance_valid(t):
		t = Node3D.new()
		game.world.add_child(t)
		_looks[key] = t
	t.global_position = point
	m.interest = t
	m.face_interest = body
	var life = game.life
	if life != null and life.has(key):
		life.hold(key, secs)
	await wait(secs)
	if m.interest == t:
		m.interest = null
		m.face_interest = false


func onlookers(center: Vector3, radius := 12.0, secs := 5.0) -> int:
	# les passants proches s'arrêtent et regardent la scène
	var n := 0
	for k in game.world.actor_keys():
		var key := str(k)
		if not (key.begins_with("foule_") or key.begins_with("pieton_")):
			continue
		var a: Node3D = game.world.actor(key)
		if a == null or not a.is_visible_in_tree() or a.global_position.distance_to(center) > radius:
			continue
		look_at(key, center + Vector3(0, 1.4, 0), secs, true)
		n += 1
	return n


func say(speaker: String, text: String, secs := -1.0) -> void:
	# réplique sans choix : sous-titre en cinématique, voix si elle existe ; on attend qu'elle soit dite
	game.ui.show_dialog(speaker, text, [])
	game.ui.set_cinematic(Voices.is_story(speaker))
	game._play_voice(Voices.voice_of(speaker), text)
	var d := secs
	if d < 0.0:
		d = clampf(0.9 + text.length() * 0.055, 1.6, 7.0)
	await wait(d)
	while game.voice_playing():
		await get_tree().process_frame
	if not game.dialog_open:
		game.ui.hide_dialog()


func patrol_pass(from: Vector3, to: Vector3, secs: float) -> Node3D:
	# une voiture de patrouille traverse la rue au ralenti, gyrophare éteint (elle ne s'arrête pas)
	var car: Node3D = game.world.vehicle(game.world, "res://assets/props/voiture.glb", from, 0.0, Color(0.92, 0.93, 0.95))
	if car == null:
		return null
	var d := to - from
	car.rotation.y = atan2(-d.x, -d.z) + PI / 2.0
	var bar := MeshInstance3D.new()           # rampe lumineuse éteinte sur le toit
	var bm := BoxMesh.new()
	bm.size = Vector3(0.25, 0.1, 1.0)
	bar.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.25, 0.8)
	bar.material_override = mat
	bar.position = Vector3(0, 1.55, 0)
	car.add_child(bar)
	car.set_meta("patrol", true)
	_cars.append(car)
	var tw := create_tween()
	tw.tween_property(car, "global_position", to, secs)
	tw.tween_callback(func():
		_cars.erase(car)
		car.queue_free())
	return car


func borrow(key: String) -> Node3D:
	# La scène prend le personnage : ni la vie de rue ni la ronde ne le déplacent jusqu'à release().
	var n: Node3D = game.world.actor(key)
	if n == null:
		return null
	if not _borrowed.has(key):
		_borrowed[key] = n.global_position
	if game.life != null and game.life.has(key):
		game.life.take(key)
	for p in game.world.rennes.patrol:
		if p["key"] == key:
			p["hold"] = true
	return n


func release_all() -> void:
	for key in _borrowed.keys():
		var n: Node3D = game.world.actor(key)
		if n != null and n.global_position.distance_to(_borrowed[key]) > 30.0:
			n.global_position = _borrowed[key]           # venu d'un autre quartier : il retourne à sa ronde
		if game.life != null and game.life.has(key):
			game.life.give_back(key)
		for p in game.world.rennes.patrol:
			if p["key"] == key:
				p["hold"] = false
	_borrowed.clear()


func walk_to(key: String, to: Vector3, speed := 1.4) -> void:
	# marche réelle jusqu'à un point (l'animation suit le déplacement)
	var n := borrow(key)
	if n == null:
		return
	to.y = n.global_position.y
	var d := n.global_position.distance_to(to)
	if d < 0.05:
		return
	var dir: Vector3 = (to - n.global_position).normalized()
	n.rotation.y = atan2(-dir.x, -dir.z)
	var from := n.global_position
	var dur := d / speed
	var t := 0.0
	while t < dur and is_instance_valid(n):
		await get_tree().process_frame
		t += get_process_delta_time()
		n.global_position = from.lerp(to, minf(t / dur, 1.0))


func approach(key: String, speed := 2.2, stop := 1.4, max_from := 9.0) -> void:
	# l'agent vient jusqu'au joueur ; trop loin (ou ailleurs), il arrive du bout de la rue derrière toi
	var n := borrow(key)
	if n == null:
		return
	var pp: Vector3 = game.player.global_position
	var fwd: Vector3 = game.player.look_dir()
	fwd.y = 0.0
	fwd = fwd.normalized()
	if n.global_position.distance_to(pp) > max_from:
		n.global_position = game.find_free_position(pp - fwd * max_from)
		n.visible = true
	var end: Vector3 = pp + (n.global_position - pp).normalized() * stop
	await walk_to(key, end, speed)
	face_player(key, 6.0)


func cars() -> Array:
	return _cars.filter(func(c): return is_instance_valid(c))
