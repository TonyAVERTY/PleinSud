extends CharacterBody3D
# Joueur : ZQSD + souris, saut, trois vues (F5), objet tenu dans la main gauche, coup de poing.

const Inventory := preload("res://scripts/inventory.gd")

const SPEED := 4.2
const SPRINT_SPEED := 6.8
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
const CROUCH_SPEED := 2.0
const CROUCH_BLEND := 9.0         # vitesse de transition (par seconde)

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

var _torso_mi: MeshInstance3D
var _legs_mi: Array = []           # jambes (haut du pantalon)
var _shoes_mi: Array = []
var _sleeves_mi: Array = []
var _extras: Node3D                # détails de tenue (pans du manteau, revers, bord de chapeau…) reconstruits à chaque changement
var _hat_root: Node3D
var _fp_materials: Array = []      # matériaux des manches à la première personne (recolorés avec le haut)
var outfit := {}                   # tenue appliquée : emplacement -> article


func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var jacket := Color(0.24, 0.3, 0.42)
	var jeans := Color(0.13, 0.15, 0.22)
	var skin := Color(0.85, 0.68, 0.56)
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.11, 0.85, 0)
	model.add_child(_leg_l)
	_legs_mi.append(_mesh_box(_leg_l, Vector3(0, -0.4, 0), Vector3(0.18, 0.8, 0.2), jeans))
	_shoes_mi.append(_mesh_box(_leg_l, Vector3(0, -0.82, -0.05), Vector3(0.2, 0.1, 0.32), Color(0.1, 0.1, 0.1)))
	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.11, 0.85, 0)
	model.add_child(_leg_r)
	_legs_mi.append(_mesh_box(_leg_r, Vector3(0, -0.4, 0), Vector3(0.18, 0.8, 0.2), jeans))
	_shoes_mi.append(_mesh_box(_leg_r, Vector3(0, -0.82, -0.05), Vector3(0.2, 0.1, 0.32), Color(0.1, 0.1, 0.1)))
	_torso_mi = _mesh_box(model, Vector3(0, 1.18, 0), Vector3(0.5, 0.65, 0.28), jacket)
	_mesh_ball(model, Vector3(0, 1.72, 0), 0.16, skin)
	_mesh_box(model, Vector3(0, 1.72, -0.15), Vector3(0.06, 0.06, 0.06), Color(0.75, 0.58, 0.46))
	_hat_root = Node3D.new()
	_hat_root.position = Vector3(0, 1.86, 0)
	model.add_child(_hat_root)
	_extras = Node3D.new()
	model.add_child(_extras)
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.32, 1.45, 0)
	model.add_child(_arm_l)
	_sleeves_mi.append(_mesh_box(_arm_l, Vector3(0, -0.28, 0), Vector3(0.12, 0.56, 0.12), jacket))
	_mesh_ball(_arm_l, Vector3(0, -0.6, 0), 0.07, skin)
	_hand_tp = Node3D.new()
	_hand_tp.position = Vector3(0, -0.66, -0.04)
	_arm_l.add_child(_hand_tp)
	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.32, 1.45, 0)
	model.add_child(_arm_r)
	_sleeves_mi.append(_mesh_box(_arm_r, Vector3(0, -0.28, 0), Vector3(0.12, 0.56, 0.12), jacket))
	_mesh_ball(_arm_r, Vector3(0, -0.6, 0), 0.07, skin)
	apply_outfit(WardrobeScript.DEFAULT_WORN)


func _tint(mi: MeshInstance3D, c: Color) -> void:
	(mi.material_override as StandardMaterial3D).albedo_color = c


func apply_outfit(worn: Dictionary) -> void:
	# Habille le corps (3e personne) et les manches (1re personne) : couleurs, formes (short, manteau long, casquette, chapeau, costume).
	var W := WardrobeScript
	outfit = W.clean_worn(worn)
	var top: Dictionary = W.ITEMS[outfit["haut"]]
	var bot: Dictionary = W.ITEMS[outfit["bas"]]
	var hat: Dictionary = W.ITEMS[outfit["tete"]]
	var sho: Dictionary = W.ITEMS[outfit["pieds"]]
	_tint(_torso_mi, top["color"])
	for m in _sleeves_mi:
		_tint(m, top["color"] if str(top["style"]) != "court" else Color(0.85, 0.68, 0.56))     # t-shirt : bras nus
	for m in _legs_mi:
		_tint(m, bot["color"])
		var short: bool = str(bot["style"]) == "short"
		(m as MeshInstance3D).scale = Vector3(1, 0.5, 1) if short else Vector3.ONE
		(m as MeshInstance3D).position.y = -0.2 if short else -0.4
	for m in _shoes_mi:
		_tint(m, sho["color"])
		(m as MeshInstance3D).scale = Vector3(1.0, 2.2, 1.0) if str(sho["style"]) == "botte" else Vector3.ONE
		(m as MeshInstance3D).position.y = -0.76 if str(sho["style"]) == "botte" else -0.82
	for c in _hat_root.get_children():
		_hat_root.remove_child(c)
		c.queue_free()
	for c in _extras.get_children():
		_extras.remove_child(c)
		c.queue_free()
	var hc: Color = hat["color"]
	match str(hat["style"]):
		"bonnet":
			_mesh_box(_hat_root, Vector3.ZERO, Vector3(0.34, 0.08, 0.34), hc)
		"casquette":
			_mesh_box(_hat_root, Vector3(0, -0.01, 0), Vector3(0.34, 0.09, 0.34), hc)
			_mesh_box(_hat_root, Vector3(0, -0.04, -0.24), Vector3(0.3, 0.025, 0.16), hat["accent"])
		"chapeau":
			_mesh_box(_hat_root, Vector3(0, -0.03, 0), Vector3(0.62, 0.025, 0.62), hc)
			_mesh_box(_hat_root, Vector3(0, 0.07, 0), Vector3(0.34, 0.16, 0.34), hc)
			_mesh_box(_hat_root, Vector3(0, 0.03, 0), Vector3(0.345, 0.03, 0.345), hat["accent"])
	var ts: String = str(top["style"])
	if ts == "long" or ts == "costume":
		_mesh_box(_extras, Vector3(0, 0.62, 0), Vector3(0.54, 0.62 if ts == "long" else 0.4, 0.3), top["color"])
	if ts == "costume":
		_mesh_box(_extras, Vector3(0, 1.28, -0.145), Vector3(0.1, 0.42, 0.02), Color(0.92, 0.92, 0.9))      # chemise
		_mesh_box(_extras, Vector3(0, 1.22, -0.16), Vector3(0.05, 0.34, 0.02), top["accent"])                  # cravate
	if ts == "raye":
		for k in range(4):
			_mesh_box(_extras, Vector3(0, 0.98 + k * 0.15, -0.141), Vector3(0.505, 0.05, 0.005), top["accent"])
	# manches à la première personne : le matériau « Manche_veste » prend la couleur du haut
	for fm in _fp_materials:
		(fm as StandardMaterial3D).albedo_color = (top["color"] as Color) if str(top["style"]) != "court" else Color(0.8, 0.6, 0.48)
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
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for si in range(mi.mesh.get_surface_count()):
			var sm := mi.mesh.surface_get_material(si)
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
		for c in h.get_children():
			h.remove_child(c)
			c.queue_free()
		if id != "":
			h.add_child(Inventory.model(id))
	# bras gauche levé quand il tient quelque chose (vue 3e personne)
	_arm_l.rotation.x = -1.2 if id != "" else 0.0


func set_view(mode: int) -> void:
	view_mode = posmod(mode, 3)
	model.visible = view_mode != 0
	viewmodel.visible = view_mode == 0
	_place_camera()


func cycle_view() -> int:
	set_view(view_mode + 1)
	return view_mode


func view_name() -> String:
	return ["première personne", "vue de dos", "vue de face"][view_mode]


func punch() -> void:
	if punch_t < 0.0 or punch_t > PUNCH_TIME * 0.6:
		punch_t = 0.0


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
	model.visible = on or view_mode != 0
	viewmodel.visible = not on and view_mode == 0
	_place_camera()


func _place_camera() -> void:
	if fitting:
		cam.global_position = fit_cam
		cam.look_at(global_position + Vector3(0, 0.95, 0), Vector3.UP)
		return
	if view_mode == 0:
		cam.position = Vector3.ZERO
		cam.rotation = Vector3.ZERO
		return
	var local := Vector3(0, 0.35, 3.2) if view_mode == 1 else Vector3(0, 0.15, -3.0)
	cam.rotation = Vector3.ZERO if view_mode == 1 else Vector3(0, PI, 0)
	var from := head.global_position
	var to := head.to_global(local)
	if is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			to = hit["position"] + (from - to).normalized() * 0.25
	cam.global_position = to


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
	if crouching:
		run = false
	sprinting = run
	var spd := CROUCH_SPEED if crouching else (SPRINT_SPEED if run else SPEED)
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	if is_on_floor():
		velocity.y = 0.0
		if controls_enabled and not crouching and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_SPEED
	else:
		velocity.y -= GRAVITY * delta
	_try_step_up(delta)
	move_and_slide()
	_animate(delta)
	_place_camera()


func wants_crouch() -> bool:
	return controls_enabled and InputMap.has_action("crouch") and Input.is_action_pressed("crouch")


func _set_body_height(h: float) -> void:
	body_height = h
	_cap.height = h
	_shape.position.y = h * 0.5
	var k := inverse_lerp(STAND_HEIGHT, CROUCH_HEIGHT, h)
	head.position.y = lerpf(EYE_STAND, EYE_CROUCH, k)
	model.scale.y = lerpf(1.0, 0.66, k)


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
	var target := CROUCH_HEIGHT if crouching else STAND_HEIGHT
	var h := move_toward(body_height, target, (STAND_HEIGHT - CROUCH_HEIGHT) * CROUCH_BLEND * delta)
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


func _animate(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > 0.2 and is_on_floor():
		_walk += delta * speed * 2.2
	else:
		_walk = lerpf(_walk, round(_walk / PI) * PI, 8.0 * delta)
	var swing := sin(_walk) * 0.6 * clampf(speed / SPEED, 0.0, 1.6)
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	if held_id == "":
		_arm_l.rotation.x = -swing * 0.8
	_arm_r.rotation.x = swing * 0.8
	var fist_z := 0.0
	if punch_t >= 0.0:
		punch_t += delta
		var k := sin(PI * clampf(punch_t / PUNCH_TIME, 0.0, 1.0))
		_arm_r.rotation.x = -1.5 * k
		fist_z = -0.35 * k
		if punch_t >= PUNCH_TIME:
			punch_t = -1.0
	_fist_fp.position = Vector3(0.3, -0.3, -0.3 + fist_z)
	# léger balancement de l'objet tenu en première personne
	viewmodel.position = Vector3(0, sin(_walk * 2.0) * 0.006 * clampf(speed / SPEED, 0.0, 1.6), 0)
