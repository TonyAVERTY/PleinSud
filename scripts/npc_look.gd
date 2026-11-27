class_name NpcLook
extends SkeletonModifier3D
# Orientation du haut du corps d'un PNJ : la rotation demandée (yaw autour de la verticale, pitch vers le haut/bas)
# est répartie sur le buste, le cou puis la tête. C'est ce qui fait « regarder » le personnage et tourner les
# épaules avant le corps. Appliqué après l'animation, donc compatible avec toutes les poses.

const CHAIN := [["spine_02", 0.12], ["spine_03", 0.18], ["neck_01", 0.30], ["head", 0.40]]

var yaw := 0.0      # radians, relatif au corps (positif = vers la gauche du personnage)
var pitch := 0.0    # radians, positif = regarde vers le haut
var _ids: Array = []


func _ready() -> void:
	active = true


func _bone_ids() -> void:
	var sk := get_skeleton()
	_ids.clear()
	for c in CHAIN:
		_ids.append(sk.find_bone(str(c[0])))


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or (absf(yaw) < 0.001 and absf(pitch) < 0.001):
		return
	if _ids.is_empty():
		_bone_ids()
	for i in range(CHAIN.size()):
		var id: int = _ids[i]
		if id < 0:
			continue
		var w: float = CHAIN[i][1]
		var g: Transform3D = sk.get_bone_global_pose(id)
		var rot := Basis(Vector3.UP, yaw * w) * Basis(Vector3.RIGHT, -pitch * w)
		g.basis = rot * g.basis
		sk.set_bone_global_pose(id, g)
