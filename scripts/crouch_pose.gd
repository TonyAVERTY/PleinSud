extends SkeletonModifier3D
# Accroupi procédural, appliqué par-dessus l'animation d'attente ou de marche :
#  - le bassin descend (amount × drop) et le buste s'incline légèrement (amount × lean), la tête se redresse ;
#  - chaque jambe est recalculée (IK à deux os) : le pied garde sa position au sol et son orientation animées,
#    le genou plie vers l'avant ; les pas sont raccourcis (stride) en mouvement.
# Un seul coefficient (amount, 0 → 1) suit la hauteur de la capsule : pose, caméra et collision restent synchronisées.

var amount := 0.0          # 0 debout, 1 accroupi
var lift := 0.0            # redressement debout : l'animation d'attente reciblée garde les genoux pliés (bassin trop bas)
var drop := 0.5            # descente du bassin à amount = 1 (m)
var lean := deg_to_rad(18.0)
var stride := 0.5          # raccourcissement des pas accroupi (fraction de la foulée de marche)
var _ready_bones := false
var _b := {}
var _len := {}
var _axis := {}


func _bones() -> bool:
	if _ready_bones:
		return true
	var sk := get_skeleton()
	if sk == null:
		return false
	for n in ["pelvis", "spine_01", "spine_03", "neck_01", "head", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
		var i := sk.find_bone(n)
		if i < 0:
			return false
		_b[n] = i
	for s in ["l", "r"]:
		var th: Transform3D = sk.get_bone_global_rest(_b["thigh_" + s])
		var ca: Transform3D = sk.get_bone_global_rest(_b["calf_" + s])
		var fo: Transform3D = sk.get_bone_global_rest(_b["foot_" + s])
		_len["a" + s] = th.origin.distance_to(ca.origin)
		_len["b" + s] = ca.origin.distance_to(fo.origin)
		# axe de chaque os (vers l'os suivant) dans son propre repère au repos
		_axis["thigh_" + s] = th.basis.inverse() * (ca.origin - th.origin).normalized()
		_axis["calf_" + s] = ca.basis.inverse() * (fo.origin - ca.origin).normalized()
		_len["ankle" + s] = fo.origin.y
	_ready_bones = true
	return true


func _process_modification() -> void:
	if (amount <= 0.001 and lift <= 0.001) or not _bones():
		return
	var sk := get_skeleton()
	var k := clampf(amount, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)          # transition douce
	var pel0: Transform3D = sk.get_bone_global_pose(_b["pelvis"])
	var feet := {}
	for s in ["l", "r"]:
		feet[s] = sk.get_bone_global_pose(_b["foot_" + s])
	# pied d'appui posé au sol : le plus bas des deux revient à la hauteur de cheville au repos (l'animation reciblée
	# l'enfonce de quelques centimètres) ; l'autre pied garde son écart (pas en l'air)
	var low := minf((feet["l"] as Transform3D).origin.y, (feet["r"] as Transform3D).origin.y)
	# (dans les deux sens : une silhouette plus petite que celle de l'animation aurait les pieds en l'air)
	var plant := minf(float(_len["anklel"]), float(_len["ankler"])) - low
	for s in ["l", "r"]:
		var f: Transform3D = feet[s]
		f.origin.y += plant
		feet[s] = f
	# bassin
	var pel := pel0
	pel.origin.y += lift - drop * e
	sk.set_bone_global_pose(_b["pelvis"], pel)
	# buste légèrement incliné vers l'avant (+Z : face du modèle), tête redressée pour garder le regard à l'horizontale
	var sp: Transform3D = sk.get_bone_global_pose(_b["spine_01"])
	sp.basis = Basis(Vector3.RIGHT, lean * e) * sp.basis
	sk.set_bone_global_pose(_b["spine_01"], sp)
	var hd: Transform3D = sk.get_bone_global_pose(_b["head"])
	hd.basis = Basis(Vector3.RIGHT, -lean * e * 0.85) * hd.basis
	sk.set_bone_global_pose(_b["head"], hd)
	# Bassin jamais plus haut que ce que les jambes atteignent : les pieds restent posés (silhouettes de tailles différentes)
	var need := 0.0
	for s in ["l", "r"]:
		var ft0: Transform3D = feet[s]
		var hp: Vector3 = sk.get_bone_global_pose(_b["thigh_" + s]).origin
		var reach: float = float(_len["a" + s]) + float(_len["b" + s]) - 0.004
		var dz := ft0.origin.z - hp.z
		if s in ["l", "r"]:
			dz = lerpf(dz, (ft0.origin.z - pel0.origin.z) * stride + (pel0.origin.z - hp.z), e)
		var hz := Vector2(ft0.origin.x - hp.x, dz).length()
		var vy := hp.y - ft0.origin.y
		if hz < reach:
			var max_vy := sqrt(reach * reach - hz * hz)
			need = maxf(need, vy - max_vy)
	if need > 0.0:
		pel.origin.y -= need
		sk.set_bone_global_pose(_b["pelvis"], pel)
	# jambes
	for s in ["l", "r"]:
		var foot0: Transform3D = feet[s]
		var target := foot0.origin
		# pas plus courts : la position du pied par rapport au bassin est rapprochée, le pied lève moins haut
		var rel_z := target.z - pel0.origin.z
		target.z = lerpf(target.z, pel0.origin.z + rel_z * stride, e)
		var ground: float = _len["ankle" + s]
		target.y = lerpf(target.y, ground + (target.y - ground) * 0.6, e)
		var hip: Vector3 = sk.get_bone_global_pose(_b["thigh_" + s]).origin
		var a: float = _len["a" + s]
		var b: float = _len["b" + s]
		var to := target - hip
		var d := clampf(to.length(), absf(a - b) + 0.01, a + b - 0.001)
		var dir := to.normalized()
		# genou vers l'avant (et un peu vers l'extérieur)
		var pole := Vector3(0.12 if s == "l" else -0.12, 0.0, 1.0)
		pole = (pole - dir * pole.dot(dir)).normalized()
		var x := (a * a - b * b + d * d) / (2.0 * d)
		var hgt := sqrt(maxf(a * a - x * x, 0.0))
		var knee := hip + dir * x + pole * hgt
		_aim(sk, "thigh_" + s, hip, knee)
		_aim(sk, "calf_" + s, knee, hip + dir * d)
		var ft := foot0
		ft.origin = hip + dir * d
		sk.set_bone_global_pose(_b["foot_" + s], ft)


func _aim(sk: Skeleton3D, bone: String, from: Vector3, to: Vector3) -> void:
	var g: Transform3D = sk.get_bone_global_pose(_b[bone])
	var cur: Vector3 = (g.basis * _axis[bone]).normalized()
	var want := (to - from).normalized()
	var axis := cur.cross(want)
	var basis := g.basis
	if axis.length() > 0.00001:
		basis = Basis(axis.normalized(), cur.signed_angle_to(want, axis.normalized())) * basis
	sk.set_bone_global_pose(_b[bone], Transform3D(basis, from))
