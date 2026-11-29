extends RefCounted
# Plan praticable d'un quartier pour la carte : grille de 0,5 m mesurée sur les collisions réelles du décor
# (couche 1). Une case est praticable si un corps debout y tient et qu'un sol plat existe dessous ;
# elle est « intérieure » si un plafond la couvre. Sert au dessin de la carte et au calcul d'itinéraire (A*).

const Transit := preload("res://scripts/transit.gd")

const CELL := 0.5
const BLOCKED := 0
const OUTSIDE := 1
const INSIDE := 2
const COL_BLOCKED := Color("#0B0D11D0")
const COL_OUTSIDE := Color("#3A4350")
const COL_INSIDE := Color("#5B6272")

var zone := ""
var origin := Vector3.ZERO          # origine du quartier dans le monde
var rect := Rect2()                 # rectangle du quartier, en local (x, z)
var w := 0
var h := 0
var cells := PackedByteArray()
var texture: ImageTexture
var astar := AStarGrid2D.new()
var build_ms := 0


func build(space: PhysicsDirectSpaceState3D, zone_id: String, exclude: Array, body_mask := 1) -> void:
	var t0 := Time.get_ticks_msec()
	zone = zone_id
	var z: Dictionary = Transit.ZONES[zone_id]
	origin = z["origin"]
	rect = z["rect"]
	w = int(ceil(rect.size.x / CELL))
	h = int(ceil(rect.size.y / CELL))
	cells.resize(w * h)
	var body := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.4, 1.3, 0.4)           # un corps debout, de 0,3 m (marches, bordures franchies) à 1,6 m
	body.shape = shape
	body.collision_mask = body_mask             # décor, et les personnages qui restent à leur place (couche 2)
	body.exclude = exclude
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for j in range(h):
		for i in range(w):
			var p := cell_to_world(Vector2i(i, j))
			var v := BLOCKED
			body.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0))
			if space.intersect_shape(body, 1).is_empty():
				var down := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.6, 0), 1, exclude)
				var hit := space.intersect_ray(down)
				if not hit.is_empty() and absf(float(hit["position"].y) - p.y) < 0.35:
					var up := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.75, 0), p + Vector3(0, 7.0, 0), 1, exclude)
					v = INSIDE if not space.intersect_ray(up).is_empty() else OUTSIDE
			cells[j * w + i] = v
			img.set_pixel(i, j, COL_INSIDE if v == INSIDE else (COL_OUTSIDE if v == OUTSIDE else COL_BLOCKED))
	texture = ImageTexture.create_from_image(img)
	astar.region = Rect2i(0, 0, w, h)
	astar.cell_size = Vector2(CELL, CELL)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for j in range(h):
		for i in range(w):
			if cells[j * w + i] == BLOCKED:
				astar.set_point_solid(Vector2i(i, j), true)
			elif _touches_blocked(i, j):
				astar.set_point_weight_scale(Vector2i(i, j), 3.0)   # le tracé garde ses distances avec les murs et les jambages
	build_ms = Time.get_ticks_msec() - t0


func _touches_blocked(i: int, j: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var q := Vector2i(i + dx, j + dy)
			if (dx != 0 or dy != 0) and q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and cells[q.y * w + q.x] == BLOCKED:
				return true
	return false


func cell_to_world(c: Vector2i) -> Vector3:
	return origin + Vector3(rect.position.x + (c.x + 0.5) * CELL, 0.0, rect.position.y + (c.y + 0.5) * CELL)


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor((p.x - origin.x - rect.position.x) / CELL)), 0, w - 1),
		clampi(int(floor((p.z - origin.z - rect.position.y) / CELL)), 0, h - 1))


func world_to_unit(p: Vector3) -> Vector2:
	# position dans le rectangle du quartier, de (0, 0) à (1, 1) ; nord (−z) en haut
	return Vector2((p.x - origin.x - rect.position.x) / rect.size.x, (p.z - origin.z - rect.position.y) / rect.size.y)


func walkable(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h and cells[c.y * w + c.x] != BLOCKED


func nearest_walkable(c: Vector2i, max_r := 8) -> Vector2i:
	if walkable(c):
		return c
	for r in range(1, max_r + 1):
		var best := Vector2i(-1, -1)
		var bd := INF
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var q := c + Vector2i(dx, dy)
				if walkable(q):
					var d := Vector2(dx, dy).length()
					if d < bd:
						bd = d
						best = q
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	# Itinéraire praticable du joueur jusqu'à un point (porte) : suite de points du monde, vide si aucun chemin.
	var out := PackedVector3Array()
	var a := nearest_walkable(world_to_cell(from))
	var b := nearest_walkable(world_to_cell(to))
	if a.x < 0 or b.x < 0:
		return out
	var ids := astar.get_id_path(a, b)
	if ids.is_empty():
		return out
	var prev_dir := Vector2i.ZERO
	for k in range(ids.size()):
		var c: Vector2i = ids[k]
		var dir := (ids[mini(k + 1, ids.size() - 1)] - c) if k < ids.size() - 1 else Vector2i.ZERO
		if k == 0 or k == ids.size() - 1 or dir != prev_dir:      # seuls les virages : tracé léger
			out.append(cell_to_world(c))
		prev_dir = dir
	out.append(Vector3(to.x, 0.0, to.z))
	return out


func path_avoiding(from: Vector3, to: Vector3, avoid: Array, radius := 0.6) -> PackedVector3Array:
	# Même itinéraire, en contournant des points occupés (un piéton arrêté, le joueur planté dans un passage).
	var blocked: Array = []
	for a in avoid:
		var pa: Vector3 = a
		var c0 := world_to_cell(pa)
		var r := int(ceil(radius / CELL))
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := c0 + Vector2i(dx, dy)
				if walkable(c) and not astar.is_point_solid(c) and cell_to_world(c).distance_to(Vector3(pa.x, cell_to_world(c).y, pa.z)) <= radius + CELL * 0.5:
					if c != world_to_cell(from) and c != world_to_cell(to):
						astar.set_point_solid(c, true)
						blocked.append(c)
	var out := path(from, to)
	for c in blocked:
		astar.set_point_solid(c, false)
	return out


static func path_length(pts: PackedVector3Array) -> float:
	var d := 0.0
	for k in range(1, pts.size()):
		d += Vector2(pts[k].x - pts[k - 1].x, pts[k].z - pts[k - 1].z).length()
	return d
