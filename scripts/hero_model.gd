extends Node3D
# Corps du protagoniste (homme ou femme) : modèle humain à squelette, tenue de la garde-robe et animations.
# Utilisé partout où le joueur se voit en entier (vue extérieure, cabine d'essayage, création du personnage) :
# c'est toujours la même personne et la même tenue.

const WardrobeScript := preload("res://scripts/wardrobe.gd")

const PATHS := {"h": "res://assets/characters/joueur_h.glb", "f": "res://assets/characters/joueur_f.glb"}
const KINDS := ["h", "f"]

signal pose_ready               # pose finale calculée (animation + accroupi) : la caméra s'y cale dans la même image
const KIND_NAMES := {"h": "Homme", "f": "Femme"}
# teinte de peau des mains de la vue à la première personne (même carnation que le modèle)
const SKIN := {"h": Color(0.86, 0.66, 0.54), "f": Color(0.9, 0.71, 0.6)}
# proportions des mains et avant-bras de la première personne
const HAND_SCALE := {"h": Vector3.ONE, "f": Vector3(0.86, 0.88, 0.94)}
# vitesse au sol de chaque cycle (m/s) : la cadence des pas suit la vitesse réelle
const REF := {"ual_walk": 0.91, "ual_jog": 2.7, "ual_sprint": 3.5, "ual_crouch_walk": 0.65}
const LIB := "g"
const CrouchPose := preload("res://scripts/crouch_pose.gd")
const BODY_LAYER := 1 << 19      # calque du corps : masqué à la caméra en première personne (l'ombre reste)
const CROUCH_EYE_RATIO := 0.62   # yeux accroupi / yeux debout (accroupi sur les talons, buste à peine penché)

var kind := "h"
var body: Node3D               # instance du glb
var skeleton: Skeleton3D
var ap: AnimationPlayer
var parts := {}                # « Haut », « Manches », « Bas », « Bas_mollets », « Chaussures », « Corps » -> MeshInstance3D
var outfit: Dictionary = {}
var hand_l: Node3D             # objet tenu (main gauche)
var head_top := 1.75           # sommet du crâne (espace du modèle)
var chest_front := 0.15
var sole := 0.0                # décalage vertical : semelles posées au sol
var anim := ""                 # animation de locomotion en cours
var _oneshot := ""
var _oneshot_t := 0.0
var _extras: Array = []
var crouch: Node                 # pose accroupie procédurale (bassin, buste, jambes)
var eye_stand := 1.62            # hauteur des yeux debout (sol → yeux)
var eye_crouch := 1.0            # hauteur des yeux visée accroupi
var crouch_capsule := 1.15       # capsule accroupie : la tête y tient
var _eye_off := Vector3.ZERO     # position des yeux dans le repère de l'os de la tête
var eye_local := Vector3.INF      # yeux (repère du squelette) lus après les modificateurs (pose finale)
var modified_frames := 0          # nombre de poses finales calculées (diagnostic)
var final_local := {}             # os -> position dans le repère du squelette, pose finale (suit le joueur même téléporté)
var _mats := {}


func setup(p_kind: String) -> void:
	kind = p_kind if KINDS.has(p_kind) else "h"
	if body != null:
		remove_child(body)
		body.queue_free()
	parts.clear()
	_mats.clear()
	_extras.clear()
	anim = ""
	var ps := load(PATHS[kind]) as PackedScene
	body = ps.instantiate() as Node3D
	body.name = "Corps_" + kind
	body.rotation.y = PI                  # le modèle regarde -Z comme les PNJ
	add_child(body)
	skeleton = body.find_child("Skeleton3D", true, false) as Skeleton3D
	for c in body.find_children("*", "MeshInstance3D", true, false):
		parts[c.name] = c
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		(c as MeshInstance3D).layers = BODY_LAYER
	# semelles au sol, mesures pour les accessoires
	if parts.has("Chaussures"):
		sole = -(parts["Chaussures"] as MeshInstance3D).get_aabb().position.y
	body.position.y = sole
	if parts.has("Corps"):
		var ab: AABB = (parts["Corps"] as MeshInstance3D).get_aabb()
		head_top = ab.end.y
	if parts.has("Haut"):
		chest_front = (parts["Haut"] as MeshInstance3D).get_aabb().end.z
	ap = body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and NpcMotion.library() != null and not ap.has_animation_library(LIB):
		ap.add_animation_library(LIB, NpcMotion.library())
	hand_l = _attach("hand_l", Vector3(0.0, 0.0, 0.0))
	_measure()
	crouch = CrouchPose.new()
	crouch.name = "Accroupi"
	skeleton.add_child(crouch)
	crouch.drop = _crouch_drop()
	crouch.lift = _idle_lift()
	skeleton.skeleton_updated.connect(_on_skeleton_updated)
	apply_outfit(outfit if not outfit.is_empty() else WardrobeScript.DEFAULT_WORN)
	play("ual_idle", 1.0, 0.0)


func height() -> float:
	return head_top + sole


func _measure() -> void:
	# yeux au repos (maillage des yeux), bassin, puis cibles de l'accroupi
	var eye := Vector3(0, head_top - 0.12, 0.08)
	for k in parts:
		if str(k).ends_with("low-poly"):
			eye = (parts[k] as MeshInstance3D).get_aabb().get_center()
	var hi := skeleton.find_bone("head")
	if hi >= 0:
		_eye_off = skeleton.get_bone_global_rest(hi).affine_inverse() * eye
	eye_stand = eye.y + sole
	eye_crouch = eye_stand * CROUCH_EYE_RATIO
	crouch_capsule = eye_crouch + 0.15


func _crouch_drop() -> float:
	# descente du bassin pour que les yeux arrivent à eye_crouch (le buste incliné abaisse déjà un peu la tête)
	var pi := skeleton.find_bone("pelvis")
	var pel_y := skeleton.get_bone_global_rest(pi).origin.y if pi >= 0 else 0.95
	var above := (eye_stand - sole) - pel_y
	return maxf(0.0, eye_stand - eye_crouch - above * (1.0 - cos(crouch.lean)))


func _idle_lift() -> float:
	# écart entre le bassin au repos et le bassin de l'animation d'attente (genoux pliés par le reciblage)
	var lib := NpcMotion.library()
	var pi := skeleton.find_bone("pelvis")
	if lib == null or pi < 0 or not lib.has_animation("ual_idle"):
		return 0.0
	var a: Animation = lib.get_animation("ual_idle")
	var ti := a.find_track(NodePath("Human_rig/Skeleton3D:pelvis"), Animation.TYPE_POSITION_3D)
	if ti < 0:
		return 0.0
	var par := skeleton.get_bone_parent(pi)
	var pg: Transform3D = skeleton.get_bone_global_rest(par) if par >= 0 else Transform3D.IDENTITY
	var anim_y: float = (pg * a.position_track_interpolate(ti, 0.0)).y       # en repère du squelette (le parent est tourné)
	var rest_y: float = skeleton.get_bone_global_rest(pi).origin.y
	return clampf(rest_y - anim_y, 0.0, 0.2)


func set_crouch(k: float) -> void:
	if crouch != null:
		crouch.amount = clampf(k, 0.0, 1.0)


func _on_skeleton_updated() -> void:
	# pose finale (animation + accroupi) : on mémorise la position des yeux pour la caméra
	modified_frames += 1
	var hi := skeleton.find_bone("head")
	if hi >= 0:
		eye_local = skeleton.get_bone_global_pose(hi) * _eye_off
	for b in ["head", "spine_01", "spine_03", "hand_l", "pelvis", "thigh_l", "calf_l", "foot_l", "foot_r"]:
		var i := skeleton.find_bone(b)
		if i >= 0:
			final_local[b] = skeleton.get_bone_global_pose(i).origin
	pose_ready.emit()


func _final(bone: String) -> Vector3:
	return skeleton.global_transform * (final_local[bone] as Vector3) if final_local.has(bone) else global_position


func feet_points() -> Dictionary:
	return {"l": _final("foot_l"), "r": _final("foot_r")}


func pose_debug() -> Dictionary:
	# mesures de la pose finale : descente du bassin, flexion du genou gauche, inclinaison du buste
	var inv := skeleton.global_transform.affine_inverse()
	var pel: Vector3 = inv * _final("pelvis")
	var th: Vector3 = inv * _final("thigh_l")
	var ca: Vector3 = inv * _final("calf_l")
	var fo: Vector3 = inv * _final("foot_l")
	var s1: Vector3 = inv * _final("spine_01")
	var s3: Vector3 = inv * _final("spine_03")
	var rest_pel := skeleton.get_bone_global_rest(skeleton.find_bone("pelvis")).origin.y
	var r1 := skeleton.get_bone_global_rest(skeleton.find_bone("spine_01")).origin
	var r3 := skeleton.get_bone_global_rest(skeleton.find_bone("spine_03")).origin
	# inclinaison du buste vers l'avant par rapport au repos (le squelette féminin est déjà un peu penché au repos)
	var lean := rad_to_deg(atan2((s3 - s1).z, (s3 - s1).y) - atan2((r3 - r1).z, (r3 - r1).y))
	return {"pelvis_drop": rest_pel - pel.y, "knee_deg": 180.0 - rad_to_deg((th - ca).angle_to(fo - ca)), "lean_deg": lean}


func eye_point() -> Vector3:
	if eye_local != Vector3.INF:
		return skeleton.global_transform * eye_local
	# position réelle des yeux (monde), pose animée et accroupi compris
	var hi := skeleton.find_bone("head")
	if hi < 0:
		return global_position + Vector3(0, eye_stand, 0)
	return skeleton.global_transform * (skeleton.get_bone_global_pose(hi) * _eye_off)


func bone_point(bone: String) -> Vector3:
	if final_local.has(bone):
		return _final(bone)
	var i := skeleton.find_bone(bone)
	if i < 0:
		return global_position
	return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin


func _attach(bone: String, model_pos: Vector3) -> Node3D:
	# Point attaché à un os, placé à une position donnée du modèle au repos (espace du modèle, face vers +Z).
	if skeleton == null or skeleton.find_bone(bone) < 0:
		var n0 := Node3D.new()
		body.add_child(n0)
		n0.position = model_pos
		return n0
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skeleton.add_child(ba)
	var n := Node3D.new()
	ba.add_child(n)
	var rest: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	n.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, model_pos)    # axes du modèle au repos
	return n


func _mat(part: String) -> StandardMaterial3D:
	if not _mats.has(part):
		var m := StandardMaterial3D.new()
		m.roughness = 0.88
		_mats[part] = m
		if parts.has(part):
			(parts[part] as MeshInstance3D).material_override = m
	return _mats[part]


func _prim(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	mi.material_override = m
	mi.layers = BODY_LAYER               # accessoire du corps : masqué en première personne comme le reste
	parent.add_child(mi)
	mi.position = pos
	_extras.append(mi)
	return mi


func _cyl(r_top: float, r_bot: float, h: float, seg := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = seg
	return c


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _stripes(base: Color, accent: Color) -> ImageTexture:
	var img := Image.create(4, 8, false, Image.FORMAT_RGB8)
	for y in range(8):
		for x in range(4):
			img.set_pixel(x, y, accent if y < 3 else base)
	return ImageTexture.create_from_image(img)


func apply_outfit(worn: Dictionary) -> void:
	var W := WardrobeScript
	outfit = W.clean_worn(worn)
	if body == null:
		return
	for e in _extras:
		if is_instance_valid(e):
			e.get_parent().remove_child(e)
			e.queue_free()
	_extras.clear()
	var top: Dictionary = W.ITEMS[outfit["haut"]]
	var bot: Dictionary = W.ITEMS[outfit["bas"]]
	var hat: Dictionary = W.ITEMS[outfit["tete"]]
	var sho: Dictionary = W.ITEMS[outfit["pieds"]]
	var ts := str(top["style"])
	# haut : teinte unie (rayures pour la marinière), manches longues sauf T-shirt
	var mh := _mat("Haut")
	mh.albedo_color = top["color"]
	mh.albedo_texture = null
	mh.uv1_triplanar = false
	if ts == "raye":
		mh.albedo_color = Color.WHITE
		mh.albedo_texture = _stripes(top["color"], top["accent"])
		mh.uv1_triplanar = true
		mh.uv1_scale = Vector3(8, 8, 8)
		mh.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var sleeves: Variant = parts.get("Manches")
	if sleeves != null:
		(sleeves as MeshInstance3D).visible = ts != "court"
		var ms := _mat("Manches")
		ms.albedo_color = top["color"] if ts != "raye" else top["color"]
	# bas : short = mollets nus
	_mat("Bas").albedo_color = bot["color"]
	_mat("Bas_mollets").albedo_color = bot["color"]
	_mat("Cuisses").albedo_color = bot["color"]
	for leg in ["Bas_mollets", "Cuisses"]:
		if parts.has(leg):
			(parts[leg] as MeshInstance3D).visible = str(bot["style"]) != "short"
	_mat("Chaussures").albedo_color = sho["color"]
	if skeleton == null:
		return
	# bottines : tige de cuir autour de la cheville
	if str(sho["style"]) == "botte":
		for side in ["l", "r"]:
			var calf := _attach("calf_" + side, Vector3(0.1 if side == "l" else -0.1, 0.16, 0.0))
			_prim(calf, _cyl(0.058, 0.064, 0.2), Vector3.ZERO, sho["color"])
	# couvre-chef
	var head := _attach("head", Vector3(0, head_top - 0.06, 0.0))
	var hc: Color = hat["color"]
	match str(hat["style"]):
		"bonnet":
			_prim(head, _cyl(0.088, 0.11, 0.12), Vector3(0, 0.0, -0.012), hc)
			_prim(head, _cyl(0.112, 0.112, 0.04), Vector3(0, -0.05, -0.012), hc.darkened(0.15))
		"casquette":
			_prim(head, _cyl(0.09, 0.104, 0.075), Vector3(0, 0.02, -0.01), hc)
			_prim(head, _box(Vector3(0.17, 0.014, 0.09)), Vector3(0, -0.012, 0.115), hat["accent"])
		"chapeau":
			_prim(head, _cyl(0.19, 0.19, 0.014), Vector3(0, -0.005, -0.005), hc)
			_prim(head, _cyl(0.095, 0.108, 0.13), Vector3(0, 0.06, -0.005), hc)
			_prim(head, _cyl(0.11, 0.11, 0.028), Vector3(0, 0.012, -0.005), hat["accent"])
	# manteau long : pans jusqu'aux genoux ; costume : chemise et cravate
	if ts == "long" or ts == "costume":
		var hips := _attach("pelvis", Vector3(0, head_top * 0.5, 0))
		var h := 0.52 if ts == "long" else 0.18
		var r0 := 0.2 if kind == "h" else 0.19
		_prim(hips, _cyl(r0, r0 + (0.11 if ts == "long" else 0.015), h), Vector3(0, 0.03 - h * 0.5, -0.01), top["color"])
	if ts == "costume":
		var chest := _attach("spine_03", Vector3(0, head_top * 0.75, chest_front - 0.005))
		_prim(chest, _box(Vector3(0.1, 0.2, 0.012)), Vector3(0, 0.02, 0.0), Color(0.93, 0.93, 0.9))
		_prim(chest, _box(Vector3(0.045, 0.24, 0.014)), Vector3(0, 0.0, 0.006), top["accent"])


# ---------- animations ----------

func play(name: String, speed := 1.0, blend := 0.2) -> void:
	if ap == null:
		return
	var full := LIB + "/" + name
	if not ap.has_animation(full):
		return
	if anim != name or ap.current_animation != full:
		ap.play(full, blend)
		anim = name
	ap.speed_scale = speed


func gesture(name: String) -> void:
	# geste ponctuel (interaction, coup) : joué par-dessus la locomotion le temps du clip
	if ap == null or not ap.has_animation(LIB + "/" + name):
		return
	_oneshot = name
	_oneshot_t = ap.get_animation(LIB + "/" + name).length
	ap.play(LIB + "/" + name, 0.12)
	ap.speed_scale = 1.4
	anim = name


func locomotion(speed: float, crouch_k: float, delta: float) -> void:
	# Choisit le cycle selon la vitesse et la posture ; la cadence des pas suit la vitesse réelle.
	if _oneshot_t > 0.0:
		_oneshot_t -= delta * 1.4
		if speed < 0.6:
			return
		_oneshot_t = 0.0
	set_crouch(crouch_k)
	var name := "ual_idle"
	if crouch_k > 0.05:
		# accroupi : la marche de base est raccourcie par la pose (foulée × stride) ; cadence calée sur la vitesse
		name = "ual_walk" if speed > 0.12 else "ual_idle"
		if name == "ual_walk":
			play(name, clampf(speed / (0.91 * crouch.stride), 0.4, 2.6), 0.18)
			return
	elif speed > 5.2:
		name = "ual_sprint"
	elif speed > 1.8:
		name = "ual_jog"
	elif speed > 0.2:
		name = "ual_walk"
	var sc := 1.0
	if REF.has(name):
		sc = clampf(speed / float(REF[name]), 0.5, 2.2)
	play(name, sc, 0.18)
