extends Node
# Circulation de la rue de Gares : une voiture à la fois sur la voie nord, qui ralentit et s'arrête pour le joueur
# et les passants, klaxonne un peu si on lui barre la route, puis repart. Aucune collision : elle freine avant.
# Son : passage de voiture et klaxon enregistrés (BigSoundBank, CC0).

const LANE_Z := 3.5               # voie nord de la rue (le côté sud est occupé par la voiture garée et le stationnement)
const X_MIN := -27.0
const X_MAX := 27.0
const CRUISE := 8.0               # m/s (environ 29 km/h : rue de quartier)
const ACCEL := 4.0
const BRAKE := 14.0
const LOOK_AHEAD := 11.0
const HALF_WIDTH := 1.7           # largeur du couloir surveillé de chaque côté de l'axe
const HONK_AFTER := 2.0
const PAINTS := [Color(0.12, 0.2, 0.34), Color(0.78, 0.78, 0.8), Color(0.1, 0.1, 0.12), Color(0.55, 0.12, 0.1), Color(0.25, 0.4, 0.3)]

var game: Node
var enabled := true               # les tests qui mesurent des durées réelles coupent la circulation
var car: Node3D
var dir := 1.0
var speed := 0.0
var _timer := 15.0
var _stopped_t := 0.0
var _honked := false
var _rng := RandomNumberGenerator.new()


func setup(g: Node) -> void:
	game = g
	_rng.randomize()
	# chargé en tâche de fond dès le départ : la première voiture ne fait pas saccader le jeu
	ResourceLoader.load_threaded_request("res://assets/art/veh_voiture.glb" if game.world.art_mode else "res://assets/props/voiture.glb")
	if game.world.art_mode:
		ResourceLoader.load_threaded_request("res://assets/art/veh_citadine.glb")


static func blocked(car_x: float, dir_x: float, others: Array) -> bool:
	# Une personne est devant la voiture, dans le couloir de la voie : il faut freiner.
	for o in others:
		var p: Vector3 = o
		var ahead := (p.x - car_x) * dir_x
		if ahead > -0.5 and ahead < LOOK_AHEAD and absf(p.z - LANE_Z) < HALF_WIDTH:
			return true
	return false


func _people() -> Array:
	var out: Array = [game.player.global_position]
	for k in game.world.actor_keys():
		var a: Node3D = game.world.actor(k)
		if a != null and a.visible:
			out.append(a.global_position)
	return out


func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	var active: bool = enabled and str(game.zone) == "gares" and not game.finished and not game.epilogue
	var hour := float(game.minutes) / 60.0
	var gp: Vector3 = game.player.global_position
	if car == null:
		if not active or hour < 6.0 or hour >= 23.5 or absf(gp.x) > 50.0:
			return
		_timer -= delta
		if _timer <= 0.0:
			_spawn()
		return
	if not active:
		_remove()
		return
	var stop := blocked(car.position.x, dir, _people())
	if stop:
		speed = maxf(0.0, speed - BRAKE * delta)
		if speed <= 0.05:
			_stopped_t += delta
			if _stopped_t > HONK_AFTER and not _honked:
				_honked = true
				game.sounds.play_at("klaxon", car.global_position + Vector3(0, 1.0, 0), -2.0, 0.0, 8.0)
	else:
		speed = minf(CRUISE, speed + ACCEL * delta)
		_stopped_t = 0.0
		_honked = false
	car.position.x += dir * speed * delta
	if (dir > 0.0 and car.position.x > X_MAX) or (dir < 0.0 and car.position.x < X_MIN):
		_remove()


func _spawn() -> void:
	dir = 1.0 if _rng.randf() < 0.5 else -1.0
	var x := X_MIN if dir > 0.0 else X_MAX
	var paint: Color = PAINTS[_rng.randi_range(0, PAINTS.size() - 1)]
	if game.world.art_mode:
		var ids := ["terracotta", "ciel", "moutarde", "sauge", "rose_poudre", "sarcelle", "blanc_casse", "bordeaux"]
		paint = game.world.Art.color(ids[_rng.randi_range(0, ids.size() - 1)])
	var model_path := "res://assets/props/voiture.glb"
	if game.world.art_mode and _rng.randf() < 0.45:
		model_path = "res://assets/art/veh_citadine.glb"          # deux silhouettes de voiture en circulation
	car = game.world.vehicle(self, model_path, Vector3(x, 0.0, LANE_Z), 0.0 if dir > 0.0 else PI, paint)
	speed = CRUISE * 0.6
	_stopped_t = 0.0
	_honked = false
	_timer = _rng.randf_range(22.0, 55.0)
	if car != null:
		game.sounds.attach("voiture", car, -4.0, Callable(), 11.0, 1.0, 10.0, Vector3(0, 0.8, 0))


func _remove() -> void:
	if car != null and is_instance_valid(car):
		car.queue_free()
	car = null
	speed = 0.0
