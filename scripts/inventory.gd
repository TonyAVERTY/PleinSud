extends RefCounted
# Inventaire à 9 emplacements : objets empilables, sélection, modèles 3D tenus en main.

const SIZE := 9

var slots: Array = []     # chaque case : {} (vide) ou {"id": String, "qty": int}
var selected := 0


static func defs() -> Dictionary:
	return {
		"brume": {"name": "Weed", "max": 10, "letter": "W", "color": Color(0.3, 0.85, 0.8)},
		"cles": {"name": "Clés du studio", "max": 1, "letter": "C", "color": Color(0.85, 0.7, 0.3)},
	}


func _init(size := SIZE) -> void:
	# Sac : 9 cases ; armoire du studio : 27 (3 lignes de 9).
	slots.resize(size)
	for i in range(size):
		slots[i] = {}


func clear() -> void:
	for i in range(slots.size()):
		slots[i] = {}
	selected = 0


func is_empty(i: int) -> bool:
	return slots[i].is_empty()


func count(id: String) -> int:
	var n := 0
	for s in slots:
		if not s.is_empty() and s["id"] == id:
			n += int(s["qty"])
	return n


func add(id: String, qty := 1) -> int:
	# Retourne la quantité qui n'a pas pu être rangée (inventaire plein).
	var d: Dictionary = defs()
	if not d.has(id) or qty <= 0:
		return qty
	var mx: int = d[id]["max"]
	for s in slots:
		if qty <= 0:
			break
		if not s.is_empty() and s["id"] == id and int(s["qty"]) < mx:
			var put := mini(qty, mx - int(s["qty"]))
			s["qty"] = int(s["qty"]) + put
			qty -= put
	for i in range(slots.size()):
		if qty <= 0:
			break
		if slots[i].is_empty():
			var put2 := mini(qty, mx)
			slots[i] = {"id": id, "qty": put2}
			qty -= put2
	return qty


func room(id: String) -> int:
	# Place restante pour cet objet (piles entamées + cases vides).
	var d: Dictionary = defs()
	if not d.has(id):
		return 0
	var mx: int = d[id]["max"]
	var r := 0
	for s in slots:
		if s.is_empty():
			r += mx
		elif s["id"] == id:
			r += mx - int(s["qty"])
	return r


func remove(id: String, qty := 1) -> bool:
	if qty <= 0 or count(id) < qty:
		return false
	for i in range(slots.size()):
		if qty <= 0:
			break
		var s: Dictionary = slots[i]
		if not s.is_empty() and s["id"] == id:
			var take := mini(qty, int(s["qty"]))
			s["qty"] = int(s["qty"]) - take
			qty -= take
			if int(s["qty"]) <= 0:
				slots[i] = {}
	return true


func take_at(i: int, qty: int) -> int:
	# Retire jusqu'à qty unités de la case i ; retourne la quantité retirée.
	if i < 0 or i >= slots.size() or slots[i].is_empty() or qty <= 0:
		return 0
	var n := mini(qty, int(slots[i]["qty"]))
	slots[i]["qty"] = int(slots[i]["qty"]) - n
	if int(slots[i]["qty"]) <= 0:
		slots[i] = {}
	return n


func remove_all(id: String) -> void:
	remove(id, count(id))


func selected_id() -> String:
	var s: Dictionary = slots[selected]
	return "" if s.is_empty() else str(s["id"])


func select(i: int) -> void:
	selected = clampi(i, 0, slots.size() - 1)


func cycle(dir: int) -> void:
	selected = posmod(selected + dir, slots.size())


func item_name(id: String) -> String:
	var d: Dictionary = defs()
	return str(d[id]["name"]) if d.has(id) else ""


func to_array() -> Array:
	var out := []
	for s in slots:
		out.append(s.duplicate())
	return out


func from_array(a: Array, sel := 0) -> void:
	clear()
	var d: Dictionary = defs()
	for i in range(mini(a.size(), slots.size())):
		var e: Variant = a[i]
		if typeof(e) == TYPE_DICTIONARY and e.has("id") and d.has(str(e["id"])):
			var q := clampi(int(e.get("qty", 1)), 1, int(d[str(e["id"])]["max"]))
			slots[i] = {"id": str(e["id"]), "qty": q}
	selected = clampi(sel, 0, slots.size() - 1)


static func model(id: String) -> Node3D:
	# Petit modèle 3D de l'objet (≈ 10 cm), orienté vers l'avant (-Z).
	var root := Node3D.new()
	var glb := {"brume": "res://assets/props/sachet.glb", "cles": "res://assets/props/cles.glb"}
	if glb.has(id) and ResourceLoader.exists(glb[id]):
		# objet modélisé à l'échelle réelle (sachet zip de 7 × 9 cm, trousseau de deux clés)
		var m := (load(glb[id]) as PackedScene).instantiate() as Node3D
		m.scale = Vector3.ONE * (1.3 if id == "brume" else 1.6)
		root.add_child(m)
		return root
	if id == "brume":
		var vial := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.028
		cm.bottom_radius = 0.028
		cm.height = 0.12
		vial.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.85, 0.8, 0.8)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.3, 0.85, 0.8)
		m.emission_energy_multiplier = 1.2
		m.roughness = 0.2
		vial.material_override = m
		root.add_child(vial)
		var cap := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.03, 0.035)
		cap.mesh = bm
		cap.position = Vector3(0, 0.075, 0)
		var cm2 := StandardMaterial3D.new()
		cm2.albedo_color = Color(0.9, 0.9, 0.92)
		cap.material_override = cm2
		root.add_child(cap)
	elif id == "cles":
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.025
		tm.outer_radius = 0.04
		ring.mesh = tm
		ring.rotation.x = PI / 2.0
		var km := StandardMaterial3D.new()
		km.albedo_color = Color(0.85, 0.7, 0.3)
		km.metallic = 0.6
		km.roughness = 0.35
		ring.material_override = km
		root.add_child(ring)
		for i in range(2):
			var key := MeshInstance3D.new()
			var kb := BoxMesh.new()
			kb.size = Vector3(0.012, 0.09, 0.02)
			key.mesh = kb
			key.position = Vector3(0.0, -0.08, (i - 0.5) * 0.03)
			key.material_override = km
			root.add_child(key)
	return root
