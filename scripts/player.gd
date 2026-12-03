extends CharacterBody3D
# Joueur : ZQSD + souris, saut, trois vues (F5), objet tenu dans la main gauche, coup de poing.

const Inventory := preload("res://scripts/inventory.gd")

const SPEED := 4.2
const SPRINT_SPEED := 6.8
const CARRY_SPEED := 2.6          # en portant quelqu'un sur l'épaule : ni sprint ni saut
var carrying := false
var needs_mult := 1.0               # faim ou fatigue extrêmes : allure ralentie
var speed_mult := 1.0               # effets de la weed goûtée : plus vite, plus lent, plus haut
var jump_mult := 1.0
const STEP_HEIGHT := 0.36      # marche, bordure ou petit obstacle qu'on enjambe sans sauter
const STAMINA_DRAIN := 0.25     # par seconde de sprint : 4 s d'effort
const STAMINA_REGEN := 0.2      # par seconde au repos : 5 s pour tout récupérer
const STAMINA_DELAY := 0.8      # pause avant la récupération
const STAMINA_RESTART := 0.3    # après un épuisement, il faut regagner 30 % pour repartir
const DOUBLE_TAP_S := 0.28     # double appui sur Avancer : sprint jusqu'au relâchement
const MOUSE_SENS := 0.0025
const GRAVITY := 20.0
const JUMP_SPEED := 6.2
const PUNCH_TIME := 0.3
const STAND_HEIGHT := 1.75        # capsule debout
const CROUCH_HEIGHT := 1.05       # capsule accroupie
const EYE_STAND := 1.62
const EYE_CROUCH := 0.98
const CROUCH_SPEED := 1.3        # accroupi : pas courts, allure lente
const CROUCH_BLEND := 2.8         # transition d'environ 0,35 s : le point de vue descend sans à-coup

var controls_enabled := true
var head: Node3D            # pivot de la tête : porte le tangage et la caméra
var cam: Camera3D
var pitch := 0.0
var view_mode := 0          # 0 première personne, 1 vue de dos, 2 vue de face
var held_id := ""
var sprinting := false
var stamina := 1.0
var exhausted := false
var _stam_wait := 0.0
var _fwd_tap_t := 99.0
var _fwd_double := false
var punch_t := -1.0
var crouching := false      # posture réellement prise (pas seulement demandée)
var crouch_blocked := false # relevage refusé : plafond trop bas
var body_height := STAND_HEIGHT
var crouch_height := CROUCH_HEIGHT  # capsule accroupie du personnage choisi (sa tête y tient)
var eye_y := EYE_STAND               # hauteur réelle des yeux (lue sur le squelette)
var _shape: CollisionShape3D
var _cap: CapsuleShape3D

var model: Node3D           # corps complet (visible hors première personne)
var viewmodel: Node3D       # bras et objet (visibles en première personne)
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _hand_tp: Node3D
var _hand_fp: Node3D
var _fist_fp: Node3D
var _walk := 0.0
# Caméra : position lissée entre deux pas de physique (la physique tourne à 60 Hz, l'affichage souvent plus vite),
# rotation appliquée à chaque image, hauteur calée sur la posture plutôt que sur la tête animée.
var _pos_prev := Vector3.ZERO
var _pos_cur := Vector3.ZERO
var _eye_stand_idle := -1.0      # yeux debout à l'arrêt (mesurés sur le squelette)
var _eye_crouch_idle := -1.0     # yeux accroupi à l'arrêt
var _move_w := 0.0               # 0 à l'arrêt (la caméra suit les yeux du squelette), 1 en mouvement (hauteur de posture)
var _bob_phase := 0.0
var _step_smooth := 0.0          # marche franchie : la caméra rattrape la hauteur en douceur
const BOB_AMPL := 0.012          # balancement en marchant : ±1,2 cm, un cycle par pas
const BOB_STEP := 0.75           # longueur d'un pas (m)
# Vue extérieure : la caméra est une petite sphère qui ne traverse pas les murs ; elle se rapproche aussitôt
# qu'un obstacle se présente et ne recule qu'en douceur quand il disparaît.
const CAM_RADIUS := 0.22
const CAM_CLOSE := 0.75          # en deçà (m de la tête), le corps est masqué
var _cam_dist := -1.0
var _cam_close := false
var _cam_frame := -1


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.875
	add_child(shape)
	_shape = shape
	_cap = cap
	collision_mask = 3                # décor (1) + corps des PNJ (2)
	floor_snap_length = 0.4           # redescend une bordure sans tomber
	head = Node3D.new()
	head.position.y = EYE_STAND
	add_child(head)
	cam = Camera3D.new()
	cam.fov = GameSettings.fov
	cam.top_level = true              # placée à chaque image (_update_camera), indépendante du pas de physique
	head.add_child(cam)
	cam.make_current()
	_build_model()
	_build_viewmodel()
	apply_outfit(outfit)
	set_view(0)
	GameSettings.fov_changed.connect(apply_fov)


func apply_fov() -> void:
	cam.fov = GameSettings.fov


# ---------- modèles ----------

func _mesh_box(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _mesh_ball(parent: Node, pos: Vector3, r: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


const WardrobeScript := preload("res://scripts/wardrobe.gd")

const HeroModel := preload("res://scripts/hero_model.gd")

var hero: Node3D                   # corps complet du protagoniste (homme ou femme), tenue et animations
var character := "h"               # apparence choisie à la création : « h » ou « f »
var _torso_mi: MeshInstance3D      # haut du vêtement (raccourci pour les tests)
var _fp_materials: Array = []      # matériaux des manches à la première personne (recolorés avec le haut)
var _fp_skin: Array = []           # peau des mains à la première personne (carnation du personnage)
var _fp_arms: Array = []           # avant-bras de la première personne (proportions du personnage)
var outfit := {}                   # tenue appliquée : emplacement -> article


func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	hero = HeroModel.new()
	model.add_child(hero)
	hero.setup(character)
	hero.pose_ready.connect(_sync_eye)
	_hand_tp = hero.hand_l
	_torso_mi = hero.parts.get("Haut")
	crouch_height = hero.crouch_capsule


func set_character(kind: String) -> void:
	# Change d'apparence (création du personnage, chargement) : corps, mains de la première personne, tenue gardée.
	character = kind if HeroModel.KINDS.has(kind) else "h"
	var keep_held := held_id
	hero.setup(character)
	_hand_tp = hero.hand_l
	_torso_mi = hero.parts.get("Haut")
	crouch_height = hero.crouch_capsule
	_eye_stand_idle = -1.0
	_eye_crouch_idle = -1.0
	_set_body_height(body_height)
	_sync_eye()
	apply_outfit(outfit if not outfit.is_empty() else WardrobeScript.DEFAULT_WORN)
	for a in _fp_arms:
		(a as Node3D).scale = HeroModel.HAND_SCALE[character]
	for m in _fp_skin:
		(m as StandardMaterial3D).albedo_color = HeroModel.SKIN[character]
	set_held(keep_held)


func apply_outfit(worn: Dictionary) -> void:
	# Habille le corps (vue extérieure, cabine) et les manches (première personne) avec la même tenue.
	var W := WardrobeScript
	outfit = W.clean_worn(worn)
	if hero != null:
		hero.apply_outfit(outfit)
	var top: Dictionary = W.ITEMS[outfit["haut"]]
	for fm in _fp_materials:
		(fm as StandardMaterial3D).albedo_color = (top["color"] as Color) if str(top["style"]) != "court" else HeroModel.SKIN[character]
	outfit_changed.emit()


signal outfit_changed


func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	cam.add_child(viewmodel)
	var jacket := Color(0.24, 0.3, 0.42)
	var skin := Color(0.85, 0.68, 0.56)
	# bras gauche : tient l'objet
	var al := Node3D.new()
	al.position = Vector3(-0.3, -0.3, -0.3)
	al.rotation_degrees = Vector3(18, -8, 0)
	viewmodel.add_child(al)
	if not _arm_model(al, "res://assets/props/main_gauche.glb"):
		_mesh_box(al, Vector3(0, 0, 0.05), Vector3(0.1, 0.1, 0.5), jacket)
		_mesh_ball(al, Vector3(0, 0, -0.22), 0.06, skin)
	_hand_fp = Node3D.new()
	_hand_fp.position = Vector3(0, 0.03, -0.3)
	al.add_child(_hand_fp)
	# poing droit : sert à frapper
	_fist_fp = Node3D.new()
	_fist_fp.position = Vector3(0.3, -0.3, -0.3)
	_fist_fp.rotation_degrees = Vector3(18, 8, 0)
	viewmodel.add_child(_fist_fp)
	if not _arm_model(_fist_fp, "res://assets/props/main_droite.glb"):
		_mesh_box(_fist_fp, Vector3(0, 0, 0.05), Vector3(0.1, 0.1, 0.5), jacket)
		_mesh_ball(_fist_fp, Vector3(0, 0, -0.22), 0.065, skin)


func _arm_model(parent: Node3D, path: String) -> bool:
	# Avant-bras et main modélisés (manche, poignet, doigts) pour la vue à la première personne.
	if not ResourceLoader.exists(path):
		return false
	var m := (load(path) as PackedScene).instantiate() as Node3D
	parent.add_child(m)
	m.scale = HeroModel.HAND_SCALE[character]
	_fp_arms.append(m)
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for si in range(mi.mesh.get_surface_count()):
			var sm := mi.mesh.surface_get_material(si)
			if sm is StandardMaterial3D and str(sm.resource_name) == "Peau_main":
				var sk := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
				sk.albedo_texture = null
				sk.albedo_color = HeroModel.SKIN[character]
				sk.roughness = 0.7
				mi.set_surface_override_material(si, sk)
				_fp_skin.append(sk)
			if sm is StandardMaterial3D and str(sm.resource_name).begins_with("Manche"):
				var dup := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_texture = null          # la teinte bleue est cuite dans la texture : on part d'une couleur unie
				dup.roughness = 0.9
				mi.set_surface_override_material(si, dup)
				_fp_materials.append(dup)
	return true


func set_held(id: String) -> void:
	held_id = id
	for h in [_hand_fp, _hand_tp]:
		if h == null:
			continue
		for c in h.get_children():
			h.remove_child(c)
			c.queue_free()
		if id != "":
			h.add_child(Inventory.model(id))
	# vue extérieure : l'objet est dans la main gauche du squelette


func set_view(mode: int) -> void:
	view_mode = posmod(mode, 3)
	_cam_dist = -1.0
	_cam_close = false
	viewmodel.visible = view_mode == 0
	_apply_cull()
	_place_camera()


func cycle_view() -> int:
	set_view(view_mode + 1)
	return view_mode


func body_shown() -> bool:
	# corps entier visible à la caméra (vue extérieure, cabine) ; en première personne il reste animé et projette son ombre.
	# En vue extérieure, quand un mur ramène la caméra contre la tête, le corps est masqué (pas de nuque plein écran).
	return fitting or (view_mode != 0 and not _cam_close)


func _apply_cull() -> void:
	if cam == null:
		return
	var all := 0xFFFFF
	cam.cull_mask = all if body_shown() else (all & ~HeroModel.BODY_LAYER)


func view_name() -> String:
	return ["première personne", "vue de dos", "vue de face"][view_mode]


func punch() -> void:
	if punch_t < 0.0 or punch_t > PUNCH_TIME * 0.6:
		punch_t = 0.0
		gesture("ual_punch")


func look_origin() -> Vector3:
	return head.global_position


func look_dir() -> Vector3:
	return -head.global_transform.basis.z


func set_pitch(p: float) -> void:
	pitch = clamp(p, -1.4, 1.4)
	if head != null:
		head.rotation.x = pitch


# ---------- caméra ----------

var fitting := false
var fit_cam := Vector3.ZERO


func set_fitting(on: bool, cam_pos: Vector3) -> void:
	# Cabine d'essayage : caméra fixe en face, corps entier visible, bras de la première personne masqués.
	fitting = on
	fit_cam = cam_pos
	viewmodel.visible = not on and view_mode == 0
	_apply_cull()
	_place_camera()


func _place_camera() -> void:
	_update_camera()


func render_origin() -> Vector3:
	# Position du joueur au moment de l'affichage : entre les deux derniers pas de physique.
	if not is_inside_tree():
		return global_position
	if global_position.distance_to(_pos_cur) > 0.001:
		_pos_prev = global_position          # déplacé hors du pas de physique (téléportation, métro, réveil) : pas de glissé
		_pos_cur = global_position
		_step_smooth = 0.0
	return _pos_prev.lerp(_pos_cur, Engine.get_physics_interpolation_fraction())


func _update_camera() -> void:
	if cam == null or not is_inside_tree():
		return
	var base := render_origin()
	# le corps visible suit la même position lissée que la caméra (sinon il tremble en vue extérieure)
	if model != null:
		model.position = global_basis.inverse() * (base - global_position)
	if fitting:
		cam.global_position = fit_cam
		cam.look_at(global_position + Vector3(0, 0.95, 0), Vector3.UP)
		return
	var look := Basis(Vector3.UP, rotation.y) * Basis(Vector3.RIGHT, pitch)
	var eye := base + Vector3(0, head.position.y + _step_smooth, 0)
	if view_mode == 0:
		cam.global_transform = Transform3D(look, eye)
		return
	var local := Vector3(0, 0.35, 3.2) if view_mode == 1 else Vector3(0, 0.15, -3.0)
	var basis := look if view_mode == 1 else look * Basis(Vector3.UP, PI)
	var offset := look * local
	var full := offset.length()
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = CAM_RADIUS
	q.shape = sph
	q.transform = Transform3D(Basis(), eye)
	q.motion = offset
	q.collision_mask = 1                  # décor seulement : un passant ne pousse pas la caméra
	q.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	var free := full
	if not space.intersect_shape(q, 1).is_empty():
		free = 0.0                        # la tête touche déjà un mur : caméra aux yeux
	else:
		free = full * float(space.cast_motion(q)[0])
	# rapprochement immédiat (jamais dans le mur), recul progressif (pas de saut quand l'obstacle disparaît)
	var frame := Engine.get_process_frames()
	if _cam_dist < 0.0 or free < _cam_dist:
		_cam_dist = free
	elif frame != _cam_frame:
		_cam_dist = minf(free, move_toward(_cam_dist, free, 4.0 * get_process_delta_time()))
	_cam_frame = frame
	var close := _cam_dist < CAM_CLOSE
	if close != _cam_close:
		_cam_close = close
		_apply_cull()
	cam.global_transform = Transform3D(basis, eye + offset.normalized() * _cam_dist)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	# (en mode headless des tests, la souris n'est jamais réellement capturée)
	var can_look := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"
	if event is InputEventMouseMotion and can_look:
		var k := MOUSE_SENS * GameSettings.mouse_sens
		rotate_y(-event.relative.x * k)
		var dy: float = event.relative.y * k
		if GameSettings.invert_y:
			dy = -dy
		set_pitch(pitch - dy)


const PAD_LOOK_SPEED := 2.9       # rad/s à pleine inclinaison du stick (avant le réglage de sensibilité)


func _process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	_move_w = move_toward(_move_w, clampf(speed / 1.0, 0.0, 1.0), 4.0 * delta)
	if speed > 0.2:
		_bob_phase = fmod(_bob_phase + speed * delta * PI / BOB_STEP, TAU)
	else:
		_bob_phase = lerpf(_bob_phase, 0.0 if _bob_phase < PI else TAU, minf(1.0, 6.0 * delta))
	_step_smooth = move_toward(_step_smooth, 0.0, 2.5 * delta)
	_sync_eye()            # après l'animation : la caméra suit les yeux du personnage, debout comme accroupi


func _physics_process(delta: float) -> void:
	if controls_enabled:
		var lv: Vector2 = Pad.look_vector()
		if lv != Vector2.ZERO:
			rotate_y(-lv.x * PAD_LOOK_SPEED * delta)
			set_pitch(pitch - lv.y * PAD_LOOK_SPEED * 0.8 * delta)
	var dir := Vector3.ZERO
	var run := false
	_fwd_tap_t += delta
	if controls_enabled:
		var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = transform.basis * Vector3(v.x, 0.0, v.y)
		# sprint : touche maintenue, ou double appui sur Avancer (jusqu'à ce qu'on relâche)
		if Input.is_action_just_pressed("move_forward"):
			_fwd_double = _fwd_tap_t < DOUBLE_TAP_S
			_fwd_tap_t = 0.0
		if not Input.is_action_pressed("move_forward"):
			_fwd_double = false
		run = (Input.is_action_pressed("sprint") or _fwd_double) and v.y < 0.2 and v.length() > 0.1
	else:
		_fwd_double = false
	if exhausted:
		run = false
	if run:
		stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
		_stam_wait = STAMINA_DELAY
		if stamina <= 0.0:
			exhausted = true
			run = false
	else:
		_stam_wait = maxf(0.0, _stam_wait - delta)
		if _stam_wait <= 0.0:
			stamina = minf(1.0, stamina + STAMINA_REGEN * delta)
		if exhausted and stamina >= STAMINA_RESTART:
			exhausted = false
	_update_crouch(delta)
	if crouching or carrying:
		run = false
	sprinting = run
	var spd := CROUCH_SPEED if crouching else (SPRINT_SPEED if run else SPEED)
	spd *= speed_mult * needs_mult
	if carrying:
		spd = minf(spd, CARRY_SPEED)
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	if is_on_floor():
		velocity.y = 0.0
		if controls_enabled and not crouching and not carrying and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_SPEED * jump_mult
	else:
		velocity.y -= GRAVITY * delta
	_try_step_up(delta)
	move_and_slide()
	_animate(delta)
	_pos_prev = _pos_cur
	_pos_cur = global_position


func wants_crouch() -> bool:
	return controls_enabled and InputMap.has_action("crouch") and Input.is_action_pressed("crouch")


func _set_body_height(h: float) -> void:
	body_height = h
	_cap.height = h
	_shape.position.y = h * 0.5
	var k := crouch_k()
	if hero != null:
		hero.set_crouch(k)
	else:
		head.position.y = lerpf(EYE_STAND, EYE_CROUCH, k)


func crouch_k() -> float:
	# 0 debout, 1 accroupi : un seul coefficient pour la capsule, la pose et la caméra
	return clampf(inverse_lerp(STAND_HEIGHT, crouch_height, body_height), 0.0, 1.0)


func _sync_eye() -> void:
	# La caméra se place à la hauteur réelle des yeux du personnage (pose animée et accroupi compris),
	# sans jamais sortir de la capsule.
	if hero == null or not is_inside_tree():
		return
	var bone := clampf(to_local(hero.eye_point()).y - model.position.y, 0.5, body_height - 0.06)
	var k := crouch_k()
	if _move_w <= 0.001:
		# à l'arrêt : on mémorise la vraie hauteur des yeux debout et accroupi
		if k < 0.02:
			_eye_stand_idle = bone
		elif k > 0.98:
			_eye_crouch_idle = bone
	# en mouvement, l'animation penche la tête : la caméra garde la hauteur de la posture (debout → accroupi),
	# avec un balancement régulier et léger (désactivable dans les paramètres)
	var es: float = _eye_stand_idle if _eye_stand_idle > 0.0 else hero.eye_stand
	var ec: float = _eye_crouch_idle if _eye_crouch_idle > 0.0 else hero.eye_crouch
	var ref := lerpf(es, ec, k * k * (3.0 - 2.0 * k))
	if GameSettings.camera_bob:
		ref += sin(_bob_phase * 2.0) * BOB_AMPL * _move_w
	# à l'arrêt la caméra suit les yeux réels ; dès qu'on bouge, l'écart à la posture est borné à 3 cm puis s'efface
	var dev := bone - ref
	if _move_w > 0.0:
		dev = clampf(dev, -0.03, 0.03) * (1.0 - _move_w)
	eye_y = clampf(ref + dev, 0.5, body_height - 0.06)
	head.position.y = eye_y
	_update_camera()


func head_point() -> Vector3:
	return hero.bone_point("head") + Vector3(0, 0.06, 0) if hero != null else global_position + Vector3(0, body_height * 0.92, 0)


func chest_point() -> Vector3:
	return hero.bone_point("spine_03") if hero != null else global_position + Vector3(0, body_height * 0.55, 0)


func can_stand() -> bool:
	# Vérifie l'espace au-dessus de la tête avant de se relever : plafond, meuble bas, étagère.
	if body_height >= STAND_HEIGHT - 0.001:
		return true
	return not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - body_height + 0.03))


func _update_crouch(delta: float) -> void:
	var want := wants_crouch()
	crouch_blocked = false
	if want:
		crouching = true
	elif crouching:
		if can_stand():
			crouching = false
		else:
			crouch_blocked = true           # reste accroupi tant que le plafond est trop bas
	var target := crouch_height if crouching else STAND_HEIGHT
	var h := move_toward(body_height, target, (STAND_HEIGHT - crouch_height) * CROUCH_BLEND * delta)
	if h > body_height and not can_stand_to(h):
		return                              # pas de place pour grandir davantage
	if absf(h - body_height) > 0.0001:
		_set_body_height(h)


func can_stand_to(h: float) -> bool:
	return not test_move(global_transform, Vector3.UP * (h - body_height + 0.02))


func eye_height() -> float:
	return head.position.y


func _try_step_up(delta: float) -> void:
	# CharacterBody3D ne monte pas les marches : si un obstacle bas (<= STEP_HEIGHT) barre la route, on se hisse dessus.
	# Rien ne se passe contre un mur, une vitre ou un obstacle plus haut (le test en hauteur est aussi bloqué).
	if not is_on_floor() or velocity.y > 0.1:
		return
	var h := Vector2(velocity.x, velocity.z)
	if h.length() < 0.1:
		return
	var motion := Vector3(velocity.x, 0.0, velocity.z) * maxf(delta, 0.008)
	motion += motion.normalized() * 0.06          # un peu d'avance pour sentir le rebord
	var from := global_transform
	if not test_move(from, motion):
		return
	var up := Vector3.UP * STEP_HEIGHT
	if test_move(from, up):
		return                                     # plafond trop bas
	var raised := from.translated(up)
	if test_move(raised, motion):
		return                                     # toujours bloqué en haut : c'est un mur
	var down := KinematicCollision3D.new()
	if test_move(raised.translated(motion), Vector3.DOWN * (STEP_HEIGHT + 0.05), down):
		var gain := STEP_HEIGHT + down.get_travel().y
		if gain > 0.02 and gain <= STEP_HEIGHT and down.get_normal().y > 0.7:
			global_position.y += gain + 0.01
			_step_smooth -= gain + 0.01          # la caméra monte la marche en douceur, sans saut


func _animate(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > 0.2 and is_on_floor():
		_walk += delta * speed * 2.2
	else:
		_walk = lerpf(_walk, round(_walk / PI) * PI, 8.0 * delta)
	if hero != null:
		hero.locomotion(speed if is_on_floor() else 0.0, crouch_k(), delta)
	var fist_z := 0.0
	if punch_t >= 0.0:
		punch_t += delta
		var k := sin(PI * clampf(punch_t / PUNCH_TIME, 0.0, 1.0))
		fist_z = -0.35 * k
		if punch_t >= PUNCH_TIME:
			punch_t = -1.0
	_fist_fp.position = Vector3(0.3, -0.3, -0.3 + fist_z)
	# léger balancement de l'objet tenu en première personne
	viewmodel.position = Vector3(0, sin(_walk * 2.0) * 0.006 * clampf(speed / SPEED, 0.0, 1.6), 0)


func gesture(name: String) -> void:
	if hero != null:
		hero.gesture(name)
