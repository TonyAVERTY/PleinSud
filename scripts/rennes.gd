extends RefCounted
# Les quatre quartiers jouables de Rennes (versions compactes, commerces fictifs).
# Gares est le décor existant (rue du studio) complété ; les trois autres sont des zones séparées
# reliées par le métro. Chaque zone est un conteneur qu'on affiche seulement quand le joueur y est.

const Transit := preload("res://scripts/transit.gd")

var w: Node3D
var roots := {}                 # zone -> Node3D
var event_day: Node3D           # Charles-de-Gaulle : marché de l'après-midi
var event_eve: Node3D           # Charles-de-Gaulle : concert du soir
var crowd_eve: Array = []
var stage_glow: Array = []        # écran et projecteurs de la scène (la sono coupée les éteint)
var stage_omni: OmniLight3D
var stalls: Array = []
var directed := false           # vrai : la transition marché → concert est menée par quartiers_life.gd          # Charles-de-Gaulle : un nœud par étal (repliés un par un avant le concert)
var board: Label3D              # panneau des départs (Gares)
var patrol: Array = []          # {node, a, b, dir, speed}
var extras := {}                # id -> Node3D (personnages non jouables : patrouille...)
var hostile := {}               # id -> true quand le personnage est en colère (la ronde s'arrête)
var _tag_board := ""
var vans := {}                  # zone -> Node3D (fourgon de police, visible quand la police rôde)
var van_lights: Array = []
var cars := {}                  # zone -> Node3D (voiture du joueur)
var _t := 0.0


const STEP_COUNT := 6


func build(world: Node3D) -> void:
	for i in STEP_COUNT:
		build_step(world, i)


func build_step(world: Node3D, i: int) -> void:
	# Un quartier par étape (l'écran de chargement en fait une par image).
	match i:
		0:
			w = world
			_gares_additions()
		1:
			_cdg()
		2:
			_republique()
		3:
			_sainte_anne()
		4:
			_montpellier()
		5:
			show_zone("gares")
			set_van("")
			set_car("")


func show_zone(id: String) -> void:
	for z in roots:
		roots[z].visible = (z == id)


# ---------- outils ----------

func _begin() -> int:
	return w.get_child_count()


func _end(zone: String, n0: int) -> Node3D:
	# Range dans un conteneur tout ce qui a été ajouté au monde depuis n0.
	var root := Node3D.new()
	var moved: Array = []
	for i in range(n0, w.get_child_count()):
		moved.append(w.get_child(i))
	w.add_child(root)
	for c in moved:
		w.remove_child(c)
		root.add_child(c)
	roots[zone] = root
	return root


# bouches de métro (position locale dans la zone, orientation) : l'escalier descend vers -Z local, trémie x ±0,85 sur 2,55 m
const METRO := {"gares": [15.6, 1.2, -PI / 2.0], "cdg": [-18.0, 12.0, PI / 2.0], "republique": [18.0, 14.0, -PI / 2.0],
	"sainte_anne": [0.0, 13.3, PI]}


static func metro_hole(zone: String) -> Rect2:
	# Emprise de la trémie dans le monde (x, z), pour découper le sol.
	var m: Array = METRO[zone]
	var o: Vector3 = Transit.ZONES[zone]["origin"]
	var yaw: float = m[2]
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for c in [Vector2(-0.85, 0.0), Vector2(0.85, 0.0), Vector2(-0.85, -2.55), Vector2(0.85, -2.55)]:
		var p := Vector2(o.x + float(m[0]) + c.x * cos(yaw) + c.y * sin(yaw), float(m[1]) - c.x * sin(yaw) + c.y * cos(yaw))
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	return Rect2(mn, mx - mn)


func _zone_of(ox: float) -> String:
	for z in Transit.ZONES:
		if absf((Transit.ZONES[z]["origin"] as Vector3).x - ox) < 1.0:
			return z
	return ""


func _ground(ox: float, pav_color: Color, shared: Dictionary) -> void:
	var holes: Array = [metro_hole(_zone_of(ox))] if METRO.has(_zone_of(ox)) else []
	w.slab(w, Vector3(ox, -0.2, 0), Vector3(64, 0.4, 48), true, shared["asph"], holes)
	w.slab(w, Vector3(ox, 0.02, 0), Vector3(52, 0.04, 36), false, shared["pav"], holes)


func _shared(pav: Color, tex := "", meters := 2.0, tint := Color.WHITE) -> Dictionary:
	# Sol propre au quartier : texture de dallage (assets/textures/sols) si présente, sinon le motif généré.
	var a = w.tex_mat("asphalte", 5.0, Color(0.78, 0.78, 0.82))
	var p = w.tex_mat(tex, meters, tint) if tex != "" else null
	return {"asph": a if a != null else w.surf(2, Color(0.15, 0.15, 0.17), 1.0, 0.8, 0.0), "pav": p if p != null else w.surf(3, pav, 1.0, 0.9, 0.0)}


func _closing(ox: float, color: Color) -> void:
	var end = w.surf(0, color, 0.9, 0.95, 0.4)
	w.box(w, Vector3(ox - 28, 4, 0), Vector3(4, 8, 40), Color.WHITE, true, 0.0, 1.0, end)
	w.box(w, Vector3(ox + 28, 4, 0), Vector3(4, 8, 40), Color.WHITE, true, 0.0, 1.0, end)


func _person(parent: Node, pos: Vector3, color: Color, face := 0.0, kind := "", key := "") -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = face
	parent.add_child(n)
	if kind != "" and w.attach_person_model(n, kind, key):
		return n
	w.cyl(n, Vector3(0, 0.4, 0), 0.13, 0.8, Color(0.14, 0.15, 0.22))
	w.capsule(n, Vector3(0, 1.1, 0), 0.26, 0.9, color)
	w.ball(n, Vector3(0, 1.7, 0), 0.15, Color(0.82, 0.66, 0.55))
	return n


func _metro_entrance(zone: String, ox: float, lx: float, lz: float, yaw: float) -> void:
	if METRO.has(zone):
		lx = METRO[zone][0]
		lz = METRO[zone][1]
		yaw = METRO[zone][2]
	var mp := Node3D.new()
	mp.position = Vector3(ox + lx, 0, lz)
	mp.rotation.y = yaw
	w.add_child(mp)
	if w.model(mp, "res://assets/props/metro.glb", Vector3.ZERO, 0.0, 80.0) != null:
		# escalier sous verrière : murets et garde-corps (collision à 1,1 m), trémie fermée par une collision invisible
		w.solid_box(Vector3(-1.05, 0.55, -1.27), Vector3(0.3, 1.1, 2.95), mp)
		w.solid_box(Vector3(1.05, 0.55, -1.27), Vector3(0.3, 1.1, 2.95), mp)
		w.solid_box(Vector3(0.0, 0.55, -2.75), Vector3(2.4, 1.1, 0.3), mp)
		w.solid_box(Vector3(0.0, 0.6, -1.27), Vector3(1.8, 1.2, 2.55), mp)
		w.solid_box(Vector3(1.5, 1.6, 0.35), Vector3(0.16, 3.2, 0.16), mp)      # mât du totem
		w.text3d(mp, "MÉTRO", Vector3(1.5, 3.22, 0.455), 0.0045, Color(0.05, 0.05, 0.05), false, 0)
		var xo := 1.15
		for l in Transit.lines_at(zone):
			w.cyl(mp, Vector3(xo, 2.95, 0.46), 0.13, 0.03, Transit.LINE_COLORS[l], 0.8, Vector3(PI / 2.0, 0, 0))
			w.text3d(mp, l, Vector3(xo, 2.95, 0.48), 0.003, Color(1, 1, 1), false, 0)
			xo += 0.34
		w.text3d(mp, Transit.station_name(zone).to_upper(), Vector3(1.75, 2.95, 0.455), 0.0024, Color(0.05, 0.05, 0.05), false, 0)
		var back: Label3D = w.text3d(mp, "MÉTRO", Vector3(1.5, 3.1, 0.25), 0.0045, Color(0.05, 0.05, 0.05), false, 0)
		back.rotation.y = PI
		var lamp: OmniLight3D = w.omni(mp.global_transform * Vector3(0, 2.2, -0.8), Color(1.0, 0.93, 0.8), 0.9, 6.0)
		lamp.set_meta("day", true)
		w.spots["metro_" + zone] = {"point": mp.global_transform * Vector3(0, 1.2, 0.3), "dot": 0.8}
		return
	mp.queue_free()
	var p := Node3D.new()
	p.position = Vector3(ox + lx, 0, lz)
	p.rotation.y = yaw
	w.add_child(p)
	var dark := Color(0.14, 0.15, 0.18)
	w.box(p, Vector3(0, 1.3, 0), Vector3(2.6, 0.12, 1.8), dark, false)                 # auvent
	for sx in [-1.2, 1.2]:
		w.box(p, Vector3(sx, 0.65, 0), Vector3(0.1, 1.3, 1.6), Color(0.6, 0.62, 0.66), false, 0.0, 0.5)
	w.box(p, Vector3(0, 0.06, 0.2), Vector3(2.2, 0.12, 1.2), Color(0.1, 0.1, 0.12), false)
	w.box(p, Vector3(0, 2.2, 0.1), Vector3(0.16, 2.2, 0.16), dark, false)              # mât
	w.box(p, Vector3(0, 3.2, 0.1), Vector3(1.4, 0.7, 0.12), Color(0.88, 0.82, 0.2), false, 0.7)
	w.text3d(p, "MÉTRO", Vector3(0, 3.3, 0.18), 0.0045, Color(0.05, 0.05, 0.05), false, 0)
	var xoff := -0.35
	for l in Transit.lines_at(zone):
		w.cyl(p, Vector3(xoff, 3.05, 0.2), 0.16, 0.04, Transit.LINE_COLORS[l], 0.8, Vector3(PI / 2.0, 0, 0))
		w.text3d(p, l, Vector3(xoff, 3.05, 0.23), 0.003, Color(1, 1, 1), false, 0)
		xoff += 0.4
	w.text3d(p, Transit.station_name(zone).to_upper(), Vector3(0, 2.62, 0.18), 0.0026, Color(0.05, 0.05, 0.05), false, 0)
	w.omni(Vector3(ox + lx, 2.2, lz + 1.0), Color(1.0, 0.9, 0.6), 0.8, 5.5)
	w.spots["metro_" + zone] = {"point": Vector3(ox + lx, 1.2, lz), "dot": 0.8}


func _friend(id: String, label: String, pos: Vector3, color: Color, face: float) -> void:
	var pn := _person(w, pos, color, face, id, id)
	var tag = w.text3d(pn, label, Vector3(0, 2.3, 0), 0.0028, Color(0.9, 1.0, 0.85), false, 8)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 0.3
	shp.height = 1.8
	cs.shape = shp
	cs.position.y = 0.9
	body.add_child(cs)
	pn.add_child(body)
	extras[id] = pn


func _montpellier() -> void:
	# Épilogue : un autre ciel, la mer au bout de la place. Zone séparée, atteinte uniquement en train.
	var ox := 800.0
	var n0 := _begin()
	var sand := Color(0.66, 0.56, 0.38)
	var mtp_sol = w.tex_mat("calcaire", 2.0, Color(1.3, 1.25, 1.15))
	w.box(w, Vector3(ox, -0.2, 0), Vector3(64, 0.4, 48), Color.WHITE, true, 0.0, 1.0, mtp_sol if mtp_sol != null else w.surf(3, Color(0.5, 0.44, 0.34), 1.0, 0.9, 0.0))
	w.box(w, Vector3(ox + 14.5, 0.01, 0), Vector3(8, 0.04, 36), sand, false)                       # plage
	var sea = w.box(w, Vector3(ox + 70.0, 0.06, 0), Vector3(100, 0.1, 160), Color(0.06, 0.32, 0.58), false, 0.5)
	sea.material_override = _water(Color(0.02, 0.22, 0.42), Color(0.08, 0.5, 0.62), 0.8)
	sea.name = "Mer"
	w.box(w, Vector3(ox + 19.0, 0.4, 0), Vector3(0.4, 0.8, 40), Color(0.7, 0.66, 0.55), true)      # muret : on ne se baigne pas
	var wall = w.surf(0, Color(0.8, 0.7, 0.52), 0.9, 0.95, 0.4)
	w.box(w, Vector3(ox - 28.0, 4, 0), Vector3(4, 8, 40), Color.WHITE, true, 0.0, 1.0, wall)       # mur ouest
	for zz in [-19.5, 19.5]:
		w.box(w, Vector3(ox, 4, zz), Vector3(64, 8, 4), Color.WHITE, true, 0.0, 1.0, wall)         # murs nord et sud
	var ochre := [Color(0.88, 0.68, 0.42), Color(0.9, 0.78, 0.55), Color(0.82, 0.55, 0.38)]
	w.facade_style = "montpellier"
	w.shops_plan = [{"x": ox - 6.0, "type": "cafe", "name": "La Terrasse"}]
	_facade(ox, -14.0, 20.0, -16.0, 1.0, 1, ochre[0], 9.0, 1)
	_facade(ox, 6.0, 20.0, -16.0, 1.0, 1, ochre[1], 10.0, 4)
	_facade(ox, -10.0, 28.0, 16.0, -1.0, 1, ochre[2], 9.0, 6)
	_facade(ox, 14.0, 12.0, 16.0, -1.0, 1, ochre[0], 8.0, 2)
	w.shops_plan = []
	_street_plate(w, "PLACE SAINT-ROCH · MONTPELLIER", Vector3(ox - 25.95, 3.4, 1.0), PI / 2.0)
	# palmiers
	for px in [-14.0, -2.0, 10.0]:
		for pz in [-6.0, 12.0]:
			if w.model(w, "res://assets/props/palmier.glb", Vector3(ox + px, 0, pz), px * 0.7 + pz, 90.0) != null:
				w.solid_box(Vector3(ox + px, 1.5, pz), Vector3(0.45, 3.0, 0.45))
				continue
			w.cyl(w, Vector3(ox + px, 2.0, pz), 0.18, 4.0, Color(0.45, 0.33, 0.2))
			for i in range(6):
				var a := TAU * float(i) / 6.0
				var leaf = w.box(w, Vector3(ox + px + cos(a) * 0.9, 4.1, pz + sin(a) * 0.9), Vector3(1.8, 0.06, 0.4), Color(0.2, 0.55, 0.28), false)
				leaf.rotation.y = -a
				leaf.rotation.z = 0.25
	# terrasse
	var par := [Color(0.95, 0.9, 0.8), Color(0.9, 0.5, 0.3), Color(0.3, 0.6, 0.75)]
	for k in range(4):
		_table_set(ox, -10.0 + k * 3.6, 6.0 + (k % 2) * 3.0, par[k % 3])

	w.spots["mtp_terrasse"] = {"point": Vector3(ox - 5.4, 0.9, 7.5), "dot": 0.85}
	_friend("yanis", "Yanis", Vector3(ox - 6.2, 0, 7.0), Color(0.25, 0.55, 0.7), 0.0)
	# plage : trépied du retardateur
	w.cyl(w, Vector3(ox + 14.0, 0.5, 0.0), 0.03, 1.0, Color(0.1, 0.1, 0.12))
	w.box(w, Vector3(ox + 14.0, 1.05, 0.0), Vector3(0.1, 0.18, 0.06), Color(0.15, 0.15, 0.18), false)
	w.spots["mtp_photo"] = {"point": Vector3(ox + 14.0, 1.0, 0.0), "dot": 0.85}
	# voiture de Yanis
	var cr: Node3D = w.vehicle(w, "res://assets/props/voiture.glb", Vector3(ox + 4.0, 0, 12.0), 0.0, Color(0.55, 0.12, 0.08))
	if cr != null:
		w.solid_box(Vector3(0, 0.55, 0), Vector3(4.0, 0.7, 1.7), cr)
	else:
		cr = Node3D.new()
		cr.position = Vector3(ox + 4.0, 0, 12.0)
		w.add_child(cr)
		w.box(cr, Vector3(0, 0.55, 0), Vector3(4.0, 0.7, 1.7), Color(0.85, 0.3, 0.25))
		w.box(cr, Vector3(-0.2, 1.15, 0), Vector3(2.0, 0.6, 1.5), Color(0.75, 0.25, 0.2), false)
		w.box(cr, Vector3(-0.2, 1.15, 0), Vector3(1.9, 0.45, 1.52), Color(0.5, 0.72, 0.85), false, 0.1, 0.5)
		for wx in [-1.2, 1.2]:
			for wz in [-0.85, 0.85]:
				w.cyl(cr, Vector3(wx, 0.3, wz), 0.3, 0.2, Color(0.05, 0.05, 0.06), 0.0, Vector3(PI / 2.0, 0, 0))
	w.spots["mtp_car"] = {"point": Vector3(ox + 4.0, 1.0, 12.0), "dot": 0.85}
	# balcon : deux chaises (fin 2)
	# (modèle : tomettes, fer forgé, table bistro, guirlande ; la deuxième chaise, vert passé avec un coussin rayé,
	#  est devant la porte-fenêtre — « si je sors une chaise, je peux plus ouvrir la porte »)
	if w.model(w, "res://assets/props/balcon_yanis.glb", Vector3(ox - 20.0, 0, -13.0), 0.0, 60.0) != null:
		w.solid_box(Vector3(ox - 20.0, 0.1, -13.0), Vector3(6.0, 0.2, 4.0))
		w.omni(Vector3(ox - 20.0, 2.3, -12.6), Color(1.0, 0.78, 0.45), 0.7, 5.0)
	else:
		w.box(w, Vector3(ox - 20.0, 0.1, -13.0), Vector3(6.0, 0.2, 4.0), Color(0.5, 0.42, 0.34), true)
		w.box(w, Vector3(ox - 17.1, 0.6, -13.0), Vector3(0.12, 1.0, 4.0), Color(0.2, 0.22, 0.26), false)
		for cz in [-14.0, -12.0]:
			w.box(w, Vector3(ox - 21.0, 0.4, cz), Vector3(0.6, 0.08, 0.6), Color(0.6, 0.42, 0.25), false)
			w.box(w, Vector3(ox - 21.3, 0.75, cz), Vector3(0.08, 0.7, 0.6), Color(0.6, 0.42, 0.25), false)
		w.cyl(w, Vector3(ox - 20.0, 0.35, -13.0), 0.3, 0.05, Color(0.85, 0.85, 0.82))
	w.spots["mtp_chaise"] = {"point": Vector3(ox - 21.0, 0.8, -12.0), "dot": 0.85}
	# Malo (fin 1 et 2), caché jusqu'au moment venu
	var mm := _person(w, Vector3(ox + 10.5, 0, 6.0), Color(0.32, 0.34, 0.3), PI, "malo", "mtp_malo")
	if mm.get_node_or_null("Modele") == null:
		w.cyl(mm, Vector3(0, 1.5, 0), 0.2, 0.14, Color(0.2, 0.62, 0.3))
		w.box(mm, Vector3(0.34, 1.02, -0.2), Vector3(0.2, 0.28, 0.04), Color(0.9, 0.85, 0.7), false)
	var mbody := StaticBody3D.new()
	var mcs := CollisionShape3D.new()
	var mshp := CylinderShape3D.new()
	mshp.radius = 0.3
	mshp.height = 1.8
	mcs.shape = mshp
	mcs.position.y = 0.9
	mbody.add_child(mcs)
	mm.add_child(mbody)
	mm.visible = false
	extras["mtp_malo"] = mm
	w.omni(Vector3(ox + 6.0, 6.0, 0.0), Color(1.0, 0.95, 0.8), 0.9, 30.0)
	_end("montpellier", n0)


func _crowd(parent: Node, pos: Vector3, color: Color, face := 0.0) -> Node3D:
	# Passant : décor vivant, mais on peut le frapper comme tout le monde.
	var n := _person(parent, pos, color, face, "crowd_%d" % (extras.size() % 8))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 0.28
	shp.height = 1.75
	cs.shape = shp
	cs.position.y = 0.875
	body.add_child(cs)
	n.add_child(body)
	extras["foule_%d" % extras.size()] = n
	return n


func _bikes(x: float, z: float, yaw: float, n: int) -> void:
	# Arceaux de stationnement avec quelques vélos attachés (près d'une entrée de métro, d'une gare, d'un café).
	var p := Node3D.new()
	p.position = Vector3(x, 0, z)
	p.rotation.y = yaw
	w.add_child(p)
	for k in n:
		var zz := float(k) * 0.9
		w.model(p, "res://assets/props/arceau.glb", Vector3(0, 0, zz), 0.0, 40.0)
		if k % 3 != 2:
			w.model(p, "res://assets/props/velo.glb", Vector3(0.05, 0, zz + 0.28), (0.05 if k % 2 == 0 else -0.06), 40.0)
	w.solid_box(Vector3(0, 0.5, float(n - 1) * 0.45 + 0.14), Vector3(1.6, 1.0, float(n - 1) * 0.9 + 0.7), p)


func _water(deep: Color, shallow: Color, scale: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/eau.gdshader")
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("shallow", shallow)
	m.set_shader_parameter("wave_scale", scale)
	return m


func _street_plate(parent: Node, text: String, pos: Vector3, yaw := 0.0) -> void:
	# Plaque de nom de lieu émaillée, posée sur une façade à hauteur de premier étage.
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = yaw
	parent.add_child(p)
	var wd := 0.25 + float(text.length()) * 0.085
	w.box(p, Vector3(0, 0, 0), Vector3(wd + 0.06, 0.46, 0.03), Color(0.95, 0.95, 0.93), false)
	w.box(p, Vector3(0, 0, 0.018), Vector3(wd, 0.4, 0.01), Color(0.08, 0.2, 0.5), false)
	w.text3d(p, text, Vector3(0, 0, 0.026), 0.0032, Color(1, 1, 1), false, 0)


func _facade(ox: float, cx: float, width: float, face_z: float, normal: float, kind: int, color: Color, h := 9.0, door := 1) -> void:
	var cz: float = face_z - normal * 3.0
	w._block(ox + cx, cz, width, 6.0, h, kind, color, face_z, normal, door)


func _label(parent: Node, text: String, pos: Vector3, size := 0.012, color := Color(1, 1, 1), face_back := false) -> Label3D:
	return w.text3d(parent, text, pos, size, color, face_back, 6)


func _table_set(ox: float, x: float, z: float, parasol: Color) -> void:
	var t: Node3D = w.model(w, "res://assets/props/terrasse.glb", Vector3(ox + x, 0, z), float(int(x * 7.0) % 4) * 0.4, 60.0)
	if t != null:
		w.repaint(t, parasol.lightened(0.1), "Toile")
		w.contact_shadow(t, Vector2(2.0, 2.0), Vector3.ZERO, 0.35)
		return
	w.cyl(w, Vector3(ox + x, 0.7, z), 0.4, 0.05, Color(0.85, 0.85, 0.82))
	w.cyl(w, Vector3(ox + x, 0.35, z), 0.04, 0.7, Color(0.2, 0.2, 0.22))
	for a in [0.0, PI / 2.0, PI, 3.0 * PI / 2.0]:
		w.box(w, Vector3(ox + x + cos(a) * 0.65, 0.42, z + sin(a) * 0.65), Vector3(0.38, 0.05, 0.38), Color(0.25, 0.2, 0.15), false)
		w.box(w, Vector3(ox + x + cos(a) * 0.65, 0.22, z + sin(a) * 0.65), Vector3(0.05, 0.44, 0.05), Color(0.2, 0.2, 0.22), false)
	w.cyl(w, Vector3(ox + x, 2.3, z), 0.06, 2.2, Color(0.3, 0.3, 0.3))
	var par = w.cyl(w, Vector3(ox + x, 2.5, z), 1.25, 0.1, parasol)
	par.scale = Vector3(1.0, 1.0, 1.0)


# ---------- Gares : parvis, annonces de départ, patrouille ----------

func _gares_additions() -> void:
	var n0 := _begin()
	_metro_entrance("gares", 0.0, 15.6, 1.2, 0.0)
	_van("gares", 0.0, 12.5, 5.2, 0.0)
	_player_car("gares", 0.0)
	# commissariat de quartier (fictif) sur le parvis
	w.box(w, Vector3(21.85, 1.2, 1.5), Vector3(0.12, 2.4, 1.6), Color(0.12, 0.2, 0.45), false, 0.2)
	var csign = w.text3d(w, "COMMISSARIAT", Vector3(21.75, 2.9, 1.5), 0.005, Color(0.9, 0.95, 1.0), false, 4)
	csign.rotation.y = -PI / 2.0
	w.spots["commissariat"] = {"point": Vector3(21.6, 1.2, 1.5), "dot": 0.8}
	w.add_poi("commissariat", "gares", "Commissariat", "Commissariat de quartier", "service", Vector3(21.3, 0, 1.5))
	# portillon des quais : train pour Montpellier (ouvert pour la dernière soirée)
	w.box(w, Vector3(21.2, 0.6, 7.6), Vector3(0.5, 1.2, 1.6), Color(0.2, 0.22, 0.28), false)
	var tsign = w.text3d(w, "QUAIS · TGV MONTPELLIER", Vector3(21.55, 2.3, 7.6), 0.0045, Color(0.9, 0.95, 1.0), false, 4)
	tsign.rotation.y = -PI / 2.0
	w.spots["train"] = {"point": Vector3(20.8, 1.2, 7.6), "dot": 0.8}
	# parvis : bandeau de dalles claires et grand panneau « GARE » sur le bout de rue
	var parvis = w.tex_mat("esplanade", 2.0, Color(1.05, 1.05, 1.07))
	w.slab(w, Vector3(18.5, 0.03, 4.5), Vector3(8.0, 0.02, 9.0), false, parvis if parvis != null else w._mat(Color(0.62, 0.62, 0.66)), [metro_hole("gares")])
	w.box(w, Vector3(21.9, 4.0, 4.0), Vector3(0.15, 6.5, 8.0), Color(0.12, 0.14, 0.2), false)
	_label(w, "GARE DE RENNES", Vector3(21.8, 6.2, 4.0), 0.014, Color(1, 1, 1)).rotation.y = -PI / 2.0
	if w.model(w, "res://assets/props/departs.glb", Vector3(21.86, 3.45, 4.0), -PI / 2.0, 80.0) == null:
		w.box(w, Vector3(21.8, 3.4, 4.0), Vector3(0.1, 2.6, 4.6), Color(0.02, 0.04, 0.08), false, 0.2)
	board = w.text3d(w, "", Vector3(21.7, 3.5, 4.0), 0.0058, Color(1.0, 0.8, 0.25), false, 3)
	board.rotation.y = -PI / 2.0
	_tag_board = ""
	w.omni(Vector3(19.5, 3.5, 4.0), Color(1.0, 0.85, 0.55), 0.8, 8.0)
	_bikes(20.4, 0.1, 0.0, 3)
	# patrouille : deux agents qui font les cent pas sur le trottoir nord
	var kit := [Color(0.12, 0.17, 0.35), Color(0.12, 0.17, 0.35)]
	for i in range(2):
		var pn := _person(w, Vector3(-6.0 + i * 1.2, 0, 1.3), kit[i], 0.0, "police_m" if i == 0 else "police_f", "police_%d" % (i + 1))
		if pn.get_node_or_null("Modele") == null:
			w.box(pn, Vector3(0, 1.98, 0), Vector3(0.34, 0.1, 0.34), Color(0.05, 0.08, 0.2), false)     # képi
		var tag = w.text3d(pn, "Patrouille", Vector3(0, 2.3, 0), 0.0028, Color(0.75, 0.85, 1.0), false, 8)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shp := CylinderShape3D.new()
		shp.radius = 0.3
		shp.height = 1.8
		cs.shape = shp
		cs.position.y = 0.9
		body.add_child(cs)
		pn.add_child(body)
		extras["police_%d" % (i + 1)] = pn
		patrol.append({"key": "police_%d" % (i + 1), "node": pn, "a": -8.0 + i * 1.2, "b": 8.0 + i * 1.2, "dir": 1.0, "speed": 1.0, "z": 1.3})
	# tout reste dans le monde principal (Gares n'a pas de conteneur)
	var _unused := n0


func set_van(zone: String) -> void:
	# Le fourgon n'est là que quand la police rôde : caché, il ne doit pas non plus bloquer (on se cognait à un mur
	# invisible au milieu de la rue de Gares, et il cachait ce qu'on regardait).
	for z in vans:
		var on: bool = (z == zone)
		vans[z].visible = on
		for b in vans[z].find_children("*", "CollisionObject3D", true, false):
			(b as CollisionObject3D).collision_layer = 1 if on else 0


func set_car(zone: String) -> void:
	for z in cars:
		cars[z].visible = (z == zone)


func _van(zone: String, ox: float, lx: float, lz: float, yaw: float) -> void:
	var mv: Node3D = w.vehicle(w, "res://assets/props/fourgon.glb", Vector3(ox + lx, 0, lz), yaw)
	if mv != null:
		# fourgon modélisé : collision de la caisse, gyrophares = matériaux allumés/éteints en alternance
		w.solid_box(Vector3(0, 1.15, 0), Vector3(5.0, 2.1, 1.96), mv)
		var pair: Array = []
		for nm in ["Gyro_rouge", "Gyro_bleu"]:
			var g := mv.find_child(nm, true, false) as MeshInstance3D
			if g != null:
				var on := g.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
				on.emission_enabled = true
				on.emission_energy_multiplier = 4.0
				var off := on.duplicate() as StandardMaterial3D
				off.emission_energy_multiplier = 0.15
				g.set_meta("on", on)
				g.set_meta("off", off)
				pair.append(g)
		vans[zone] = mv
		if pair.size() == 2:
			van_lights.append(pair)
		return
	var v := Node3D.new()
	v.position = Vector3(ox + lx, 0, lz)
	v.rotation.y = yaw
	w.add_child(v)
	w.box(v, Vector3(0, 0.9, 0), Vector3(4.6, 1.3, 1.9), Color(0.92, 0.93, 0.96))
	w.box(v, Vector3(0, 1.0, 0.96), Vector3(4.4, 0.3, 0.04), Color(0.12, 0.25, 0.6), false)
	w.box(v, Vector3(-1.8, 1.25, 0), Vector3(1.0, 0.7, 1.7), Color(0.5, 0.72, 0.85), false, 0.1, 0.6)
	w.box(v, Vector3(0, 1.6, 0), Vector3(0.5, 0.14, 1.2), Color(0.1, 0.1, 0.12), false)
	var red = w.box(v, Vector3(0, 1.72, -0.35), Vector3(0.4, 0.14, 0.4), Color(1.0, 0.1, 0.1), false, 3.0)
	var blue = w.box(v, Vector3(0, 1.72, 0.35), Vector3(0.4, 0.14, 0.4), Color(0.2, 0.4, 1.0), false, 3.0)
	for wx in [-1.5, 1.5]:
		for wz in [-0.9, 0.9]:
			w.cyl(v, Vector3(wx, 0.35, wz), 0.35, 0.22, Color(0.05, 0.05, 0.06), 0.0, Vector3(PI / 2.0, 0, 0))
	w._label_police(v)
	vans[zone] = v
	van_lights.append([red, blue])


func _player_car(zone: String, ox: float) -> void:
	var p: Vector3 = Transit.PARKING[zone]
	var mc: Node3D = w.vehicle(w, "res://assets/props/voiture.glb", Vector3(ox + p.x, 0, p.z))
	if mc != null:
		# collision inchangée (caisse jusqu'à 0,9 m) : le point d'interaction à 1 m reste visible par-dessus
		w.solid_box(Vector3(0, 0.55, 0), Vector3(4.0, 0.7, 1.7), mc)
		cars[zone] = mc
		w.spots["car_" + zone] = {"point": Vector3(ox + p.x, 1.0, p.z), "dot": 0.85}
		return
	var c := Node3D.new()
	c.position = Vector3(ox + p.x, 0, p.z)
	w.add_child(c)
	w.box(c, Vector3(0, 0.55, 0), Vector3(4.0, 0.7, 1.7), Color(0.12, 0.35, 0.62))
	w.box(c, Vector3(-0.2, 1.15, 0), Vector3(2.0, 0.6, 1.5), Color(0.1, 0.3, 0.55), false)
	w.box(c, Vector3(-0.2, 1.15, 0), Vector3(1.9, 0.45, 1.52), Color(0.5, 0.72, 0.85), false, 0.1, 0.5)
	for wx in [-1.2, 1.2]:
		for wz in [-0.85, 0.85]:
			w.cyl(c, Vector3(wx, 0.3, wz), 0.3, 0.2, Color(0.05, 0.05, 0.06), 0.0, Vector3(PI / 2.0, 0, 0))
	for hz in [-0.6, 0.6]:
		w.box(c, Vector3(2.0, 0.65, hz), Vector3(0.05, 0.16, 0.3), Color(1.0, 0.95, 0.8), false, 1.2)
	cars[zone] = c
	w.spots["car_" + zone] = {"point": Vector3(ox + p.x, 1.0, p.z), "dot": 0.85}


func update(delta: float, minutes: float) -> void:
	_t += delta
	for pair in van_lights:
		var on := int(_t * 4.0) % 2 == 0
		if (pair[0] as Node).has_meta("on"):
			(pair[0] as MeshInstance3D).material_override = pair[0].get_meta("on" if on else "off")
			(pair[1] as MeshInstance3D).material_override = pair[1].get_meta("off" if on else "on")
		else:
			pair[0].visible = on
			pair[1].visible = not on
	for p in patrol:
		if bool(p.get("life", false)):
			continue            # rondes confiées au pilote de la vie de rue (street_life.gd)
		if hostile.has(p["key"]) or bool(p.get("hold", false)):
			continue            # en colère, ou le joueur est sur son chemin : l'agent s'arrête au lieu de le pousser
		var n: Node3D = p["node"]
		var x: float = n.position.x + float(p["dir"]) * float(p["speed"]) * delta
		if x > float(p["b"]):
			p["dir"] = -1.0
			x = float(p["b"])
		elif x < float(p["a"]):
			p["dir"] = 1.0
			x = float(p["a"])
		n.position.x = x
		n.position.z = float(p["z"])
		n.rotation.y = -PI / 2.0 if float(p["dir"]) > 0.0 else PI / 2.0
	var key := "%d" % int(minutes / 5.0)
	if board != null and key != _tag_board:
		_tag_board = key
		var lines := ["DÉPARTS"]
		for d in Transit.next_departures(minutes):
			lines.append("%s  %-8s %s  %s" % [Transit.hm(d["time"]), d["train"], d["dest"], d["track"]])
		board.text = "\n".join(lines)
	_update_cdg(minutes)


func announcement(minutes: float) -> String:
	# Annonce de gare ~5 minutes avant un départ (appelée une fois par minute de jeu).
	var m := int(minutes) % 1440
	for d in Transit.next_departures(float(m), 6):
		if int(d["time"]) - m == 5:
			return "Annonce : le %s pour %s partira dans cinq minutes, %s." % [d["train"], d["dest"], d["track"]]
	return ""


# ---------- Charles-de-Gaulle : esplanade ----------

func _cdg() -> void:
	var ox := 200.0
	var n0 := _begin()
	var sh := _shared(Color(0.7, 0.7, 0.72), "calcaire", 2.6, Color(1.05, 1.02, 0.98))
	_ground(ox, Color(0.7, 0.7, 0.72), sh)
	_closing(ox, Color(0.5, 0.52, 0.56))
	w.facade_style = "cdg"
	# façades modernes, claires, de part et d'autre de l'esplanade
	_facade(ox, -16.0, 18.0, -16.0, 1.0, 1, Color(0.66, 0.72, 0.78), 12.0, 3)
	_facade(ox, 4.0, 20.0, -16.0, 1.0, 1, Color(0.78, 0.76, 0.7), 10.0, 5)
	_facade(ox, 20.0, 12.0, -16.0, 1.0, 1, Color(0.62, 0.66, 0.7), 12.0, 2)
	_facade(ox, -10.0, 28.0, 16.0, -1.0, 1, Color(0.72, 0.74, 0.7), 10.0, 6)
	_facade(ox, 16.0, 20.0, 16.0, -1.0, 0, Color(0.58, 0.6, 0.64), 11.0, 2)
	# vaste esplanade : fontaine sèche au centre, bancs, arbres en bacs, lampadaires
	w.cyl(w, Vector3(ox, 0.05, 0), 5.2, 0.1, Color(0.55, 0.57, 0.6), 0.0, Vector3.ZERO, 1.0, 0.5)
	w.cyl(w, Vector3(ox, 0.09, 0), 4.2, 0.06, Color(0.18, 0.3, 0.4), 0.3, Vector3.ZERO, 1.0, 0.1)
	for i in range(9):
		var a := TAU * float(i) / 9.0
		w.cyl(w, Vector3(ox + cos(a) * 3.2, 0.5, sin(a) * 3.2), 0.05, 1.0, Color(0.7, 0.85, 1.0), 0.8, Vector3.ZERO, 0.5)
	for bx in [-12.0, -6.0, 6.0, 12.0]:
		if w.art_mode:
			w.art_prop("banc", Vector3(ox + bx, 0, 7.5), 0.0, {"Mobilier": "mobilier"})
			w.art_prop("arbre_b", Vector3(ox + bx, 0, 11.0))
			continue
		if w.model(w, "res://assets/props/banc.glb", Vector3(ox + bx, 0, 7.5), 0.0, 60.0) == null:
			w.box(w, Vector3(ox + bx, 0.45, 7.5), Vector3(2.0, 0.1, 0.5), Color(0.4, 0.28, 0.15), false)
			w.box(w, Vector3(ox + bx, 0.22, 7.5), Vector3(1.8, 0.44, 0.1), Color(0.15, 0.15, 0.17), false)
		w.cyl(w, Vector3(ox + bx, 0.4, 11.0), 0.6, 0.8, Color(0.3, 0.3, 0.33))
		w.ball(w, Vector3(ox + bx, 1.6, 11.0), 0.9, Color(0.22, 0.5, 0.28))
	for lx in [-18.0, -8.0, 8.0, 18.0]:
		w._lamp(ox + lx, -12.0)
		w._lamp(ox + lx, 12.5)
	if w.art_mode:
		for mx in [-8.5, 8.5]:
			for mz in [-4.5, 4.5]:
				w.art_prop("massif", Vector3(ox + mx, 0.0, mz))
		w.art_prop("colonne", Vector3(ox - 9.0, 0.0, 4.0), 0.0, {}, Vector3(1.1, 2.3, 1.1))
	var sign_p := Node3D.new()
	w.add_child(sign_p)
	_street_plate(sign_p, "ESPLANADE CHARLES-DE-GAULLE", Vector3(ox - 4.0, 3.6, -15.93))
	# marché de l'après-midi (12 h – 17 h)
	event_day = Node3D.new()
	w.add_child(event_day)
	var cols := [Color(0.85, 0.3, 0.25), Color(0.25, 0.55, 0.8), Color(0.9, 0.75, 0.2), Color(0.3, 0.65, 0.4), Color(0.8, 0.45, 0.7)]
	for i in range(5):
		var sx := ox - 16.0 + i * 4.2
		var st := Node3D.new()
		st.name = "Etal%d" % i
		event_day.add_child(st)
		stalls.append(st)
		w.box(st, Vector3(sx, 0.45, -8.0), Vector3(2.6, 0.9, 1.0), Color(0.5, 0.36, 0.22))
		var aw = w.box(st, Vector3(sx, 2.3, -8.3), Vector3(3.0, 0.08, 1.8), cols[i], false)
		aw.rotation.x = -0.2
		aw.name = "Auvent"
		for px in [-1.4, 1.4]:
			w.box(st, Vector3(sx + px, 1.15, -8.9), Vector3(0.07, 2.3, 0.07), Color(0.25, 0.25, 0.27), false).name = "Montant"
		var goods := Node3D.new()
		goods.name = "Marchandise"
		st.add_child(goods)
		for k in range(4):
			w.ball(goods, Vector3(sx - 0.8 + k * 0.5, 1.0, -8.0), 0.17, cols[(i + k) % 5])
	# concert du soir (à partir de 17 h)
	event_eve = Node3D.new()
	w.add_child(event_eve)
	w.box(event_eve, Vector3(ox + 10.0, 0.6, -9.0), Vector3(11.0, 1.2, 5.0), Color(0.12, 0.12, 0.15))
	w.box(event_eve, Vector3(ox + 10.0, 5.0, -11.2), Vector3(11.0, 6.0, 0.4), Color(0.08, 0.08, 0.12), false)
	stage_glow.append(w.box(event_eve, Vector3(ox + 10.0, 5.2, -10.9), Vector3(9.5, 4.2, 0.1), Color(0.5, 0.15, 0.7), false, 1.6))
	for i in range(6):
		stage_glow.append(w.cyl(event_eve, Vector3(ox + 5.5 + i * 1.8, 6.2, -8.5), 0.18, 0.3, Color(1.0, 0.9, 0.4) if i % 2 == 0 else Color(0.3, 0.8, 1.0), 2.2))
	w.box(event_eve, Vector3(ox + 3.8, 1.8, -8.8), Vector3(1.0, 1.8, 0.8), Color(0.1, 0.1, 0.12))
	w.box(event_eve, Vector3(ox + 16.2, 1.8, -8.8), Vector3(1.0, 1.8, 0.8), Color(0.1, 0.1, 0.12))
	stage_omni = w.omni(Vector3(ox + 10.0, 5.0, -6.0), Color(0.8, 0.4, 1.0), 2.0, 14.0)
	_label(event_eve, "CONCERT · ENTRÉE LIBRE", Vector3(ox + 10.0, 7.6, -11.0), 0.01, Color(1.0, 0.9, 0.5))
	# caisses de matériel à côté de la scène (Nino les y apporte avant le concert)
	for k in range(4):
		w.box(event_eve, Vector3(ox + 17.6 + (k % 2) * 0.7, 0.3 + int(k / 2) * 0.55, -5.2), Vector3(0.6, 0.5, 0.5), Color(0.12, 0.12, 0.14), false)
	# foule : plus nombreuse le soir
	var pc := [Color(0.7, 0.3, 0.3), Color(0.3, 0.4, 0.7), Color(0.75, 0.7, 0.3), Color(0.35, 0.6, 0.45), Color(0.55, 0.35, 0.6)]
	for i in range(8):
		_crowd(w, Vector3(ox - 10.0 + i * 2.7, 0, -4.0 + (i % 3) * 3.0), pc[i % 5], float(i))
	for i in range(14):
		var pe := _crowd(event_eve, Vector3(ox + 3.0 + (i % 7) * 2.0, 0, -5.5 + int(i / 7) * 1.8), pc[(i + 2) % 5], PI)
		crowd_eve.append(pe)
	_metro_entrance("cdg", ox, -18.0, 12.0, PI / 2.0)
	_bus_stop("cdg", ox, 14.0, 14.5, PI)
	_player_car("cdg", ox)
	w.npcs["theo"] = w._make_npc("theo", Vector3(ox - 6.0, 0.0, -4.5))
	w.npc_home["theo"] = w.npcs["theo"].position
	_end("cdg", n0)
	_update_cdg(15.0 * 60.0)


func _update_cdg(minutes: float) -> void:
	if event_day == null or directed:
		return
	var h := fposmod(minutes, 1440.0) / 60.0
	event_day.visible = h >= 12.0 and h < 17.0
	event_eve.visible = h >= 17.0 or h < 1.0


# ---------- République : quais, ponts, arrêts de bus ----------

func _bus_stop(zone: String, ox: float, x: float, z: float, yaw: float) -> void:
	var info: Dictionary = Transit.BUS_STOPS.get(zone, {})
	var p := Node3D.new()
	p.position = Vector3(ox + x, 0, z)
	p.rotation.y = yaw
	w.add_child(p)
	var dark := Color(0.15, 0.17, 0.2)
	if w.model(p, "res://assets/props/abribus.glb", Vector3.ZERO, 0.0, 70.0) != null:
		w.solid_box(Vector3(0, 1.2, 0.7), Vector3(3.3, 2.4, 0.06), p)
	else:
		w.box(p, Vector3(0, 2.45, 0), Vector3(3.4, 0.1, 1.5), dark, false)
		w.box(p, Vector3(0, 2.52, 0), Vector3(3.5, 0.05, 1.6), Color(0.3, 0.55, 0.5), false)
		for sx in [-1.6, 1.6]:
			w.box(p, Vector3(sx, 1.2, 0.6), Vector3(0.08, 2.4, 0.08), dark, false)
		w.box(p, Vector3(0, 1.3, 0.7), Vector3(3.2, 1.8, 0.04), Color(0.5, 0.75, 0.85), false, 0.15, 0.35)
		w.box(p, Vector3(0, 0.5, 0.4), Vector3(2.2, 0.08, 0.4), Color(0.4, 0.28, 0.15), false)
	w.box(p, Vector3(1.0, 3.0, -0.4), Vector3(0.9, 1.1, 0.08), Color(1.0, 0.8, 0.1), false, 0.7)
	_label(p, Transit.station_name(zone).to_upper(), Vector3(1.0, 3.35, -0.34), 0.0035, Color(0.05, 0.05, 0.05)).rotation.y = 0.0
	_label(p, " · ".join(info.get("lines", [])), Vector3(1.0, 2.75, -0.34), 0.0045, Color(0.05, 0.05, 0.05))
	_label(p, Transit.station_name(zone).to_upper(), Vector3(1.0, 3.35, -0.46), 0.0035, Color(0.05, 0.05, 0.05)).rotation.y = PI
	_label(p, " · ".join(info.get("lines", [])), Vector3(1.0, 2.75, -0.46), 0.0045, Color(0.05, 0.05, 0.05)).rotation.y = PI
	w.omni(Vector3(ox + x, 2.2, z - 0.5), Color(0.75, 0.95, 1.0), 0.8, 5.0)
	w.spots["bus_" + zone] = {"point": Vector3(ox + x, 1.3, z), "dot": 0.8}


func _republique() -> void:
	var ox := 400.0
	var n0 := _begin()
	var sh := _shared(Color(0.6, 0.58, 0.55), "granit_dalles", 2.0, Color(1.15, 1.15, 1.18))
	# sol en deux rives ; entre les deux, la rivière (plus bas) et un pont
	var holes := [metro_hole("republique")]
	for zc in [-13.5, 13.5]:
		w.slab(w, Vector3(ox, -0.2, zc), Vector3(64, 0.4, 21.0), true, sh["asph"], holes)
		w.slab(w, Vector3(ox, 0.02, zc * 0.8), Vector3(52, 0.04, 14.0), false, sh["pav"], holes)
	w.box(w, Vector3(ox, -1.6, 0), Vector3(64, 0.4, 6.4), Color(0.1, 0.1, 0.12), true)
	_closing(ox, Color(0.5, 0.48, 0.46))
	# la Vilaine, entre deux quais, traversée par un pont
	var water: Material = _water(Color(0.04, 0.08, 0.1), Color(0.1, 0.16, 0.18), 1.4)
	var wm = w.box(w, Vector3(ox, -0.9, 0), Vector3(60, 0.1, 6.0), Color.WHITE, true, 0.0, 1.0, water)
	wm.name = "Vilaine"
	for sz in [-3.2, 3.2]:
		w.box(w, Vector3(ox, -0.6, sz), Vector3(64, 1.2, 0.3), Color(0.45, 0.45, 0.48), false)
		for sx in [-16.25, 16.25]:
			w.box(w, Vector3(ox + sx, 0.45, sz), Vector3(27.5, 0.9, 0.2), Color(0.35, 0.36, 0.4), true)      # parapet
			# le saut franchit 0,95 m : la collision monte à 1,4 m pour qu'on ne puisse pas sauter dans la rivière
			var pb := StaticBody3D.new()
			var pcs := CollisionShape3D.new()
			var psh := BoxShape3D.new()
			psh.size = Vector3(27.5, 1.4, 0.2)
			pcs.shape = psh
			pb.position = Vector3(ox + sx, 0.7, sz)
			pb.add_child(pcs)
			w.add_child(pb)
	w.box(w, Vector3(ox, -0.1, 0), Vector3(5.0, 0.2, 6.4), Color(0.55, 0.55, 0.58), true)                  # pont
	for sx in [-2.5, 2.5]:
		for sz in [-3.1, 3.1]:
			w.box(w, Vector3(ox + sx, 0.5, sz), Vector3(0.12, 0.9, 0.12), Color(0.15, 0.15, 0.18), false)
		# garde-corps du pont : sans lui on tombait dans le lit de la rivière, d'où l'on ne ressortait plus
		w.box(w, Vector3(ox + sx, 0.92, 0), Vector3(0.07, 0.07, 6.2), Color(0.15, 0.15, 0.18), false)
		var rail := StaticBody3D.new()
		var rcs := CollisionShape3D.new()
		var rsh := BoxShape3D.new()
		rsh.size = Vector3(0.12, 1.4, 6.4)
		rcs.shape = rsh
		rail.position = Vector3(ox + sx, 0.7, 0)
		rail.add_child(rcs)
		w.add_child(rail)
	w.facade_style = "republique"
	w.shops_plan = [{"x": ox - 14.0, "type": "cafe", "name": "Café des Quais"},
		{"x": ox - 6.4, "type": "graines", "name": "Graineterie des Quais"}]
	_facade(ox, -12.0, 26.0, -16.0, 1.0, 0, Color(0.55, 0.52, 0.5), 11.0, 3)
	_facade(ox, 12.0, 22.0, -16.0, 1.0, 1, Color(0.72, 0.64, 0.5), 10.0, 4)
	_facade(ox, -8.0, 30.0, 16.0, -1.0, 1, Color(0.62, 0.7, 0.66), 9.0, 7)
	_facade(ox, 16.0, 16.0, 16.0, -1.0, 0, Color(0.5, 0.5, 0.55), 10.0, 2)
	# café fictif des quais (futur lieu de stockage) : devanture dans la façade sud (shops_plan)
	w.shops_plan = []
	for lx in [-18.0, -6.0, 6.0, 18.0]:
		w._lamp(ox + lx, -6.0)
		w._lamp(ox + lx, 6.0)
	_street_plate(w, "QUAIS · RÉPUBLIQUE", Vector3(ox + 2.0, 3.6, -15.93))
	if w.art_mode:
		for tx in [-12.0, 14.5]:
			for tz in [-4.8, 4.8]:
				w.art_prop("arbre_b", Vector3(ox + tx, 0.0, tz), tx + tz, {}, Vector3(0.4, 3.0, 0.4), 0.3)
		w.art_prop("colonne", Vector3(ox + 10.5, 0.0, -9.5), 0.0, {}, Vector3(1.1, 2.3, 1.1))
	_bus_stop("republique", ox, -14.0, -9.0, 0.0)
	_bus_stop("republique", ox, 10.0, 9.0, PI)
	_van("republique", ox, 8.0, -9.5, 0.0)
	_player_car("republique", ox)
	w.npcs["nora"] = w._make_npc("nora", Vector3(ox + 4.0, 0.0, 7.0))
	w.npc_home["nora"] = w.npcs["nora"].position
	_metro_entrance("republique", ox, 18.0, 14.0, -PI / 2.0)
	_bikes(ox + 13.0, 12.2, PI / 2.0, 4)
	_friend("ines", "Inès", Vector3(ox + 6.0, 0, -6.0), Color(0.75, 0.3, 0.45), PI)
	w.spots["nourrice_republique"] = {"point": Vector3(ox - 14.0, 1.4, 14.8), "dot": 0.8}
	# beaucoup de monde : c'est là que se trouve la clientèle
	var pc := [Color(0.8, 0.35, 0.3), Color(0.3, 0.45, 0.75), Color(0.8, 0.75, 0.35), Color(0.35, 0.65, 0.5), Color(0.6, 0.4, 0.65), Color(0.25, 0.25, 0.3)]
	for i in range(16):
		var side := -1.0 if i % 2 == 0 else 1.0
		_crowd(w, Vector3(ox - 20.0 + float(i) * 2.6, 0, side * 8.5 + sin(float(i)) * 1.4), pc[i % 6], float(i) * 0.7)
	_end("republique", n0)


# ---------- Sainte-Anne : place, terrasses, façades anciennes ----------

# ---------- boutique de vêtements de Sainte-Anne (pavillon visitable : comptoir, portants, cabine d'essayage) ----------

const SHOP_CX := 614.5        # centre du pavillon, en abscisse monde (Sainte-Anne : origine 600)
const SHOP_CZ := -8.0
const FIT_POS := Vector3(611.5, 0.05, -10.3)      # où le joueur se tient dans la cabine
const FIT_CAM := Vector3(611.5, 1.45, -6.7)       # caméra de la cabine : en face, dans la boutique, tout le corps visible


func _boutique_vetements(ox: float) -> void:
	var cx := SHOP_CX
	var cz := SHOP_CZ
	var wall := Color(0.9, 0.86, 0.78)
	var wood := Color(0.55, 0.4, 0.28)
	var dark := Color(0.2, 0.15, 0.12)
	var h := 3.7
	var hw := 4.5            # demi-largeur
	var hd := 4.0            # demi-profondeur
	var gl: StandardMaterial3D = w.glass_material(0.1)
	# parquet et plafond
	w.box(w, Vector3(cx, 0.02, cz), Vector3(hw * 2.0, 0.04, hd * 2.0), wood, false)
	w.box(w, Vector3(cx, h + 0.1, cz), Vector3(hw * 2.0 + 0.6, 0.2, hd * 2.0 + 0.6), Color(0.78, 0.74, 0.66), false)
	# murs nord, ouest, est (pleins) ; sud : allège, vitrines, porte
	w.box(w, Vector3(cx, h * 0.5, cz - hd), Vector3(hw * 2.0, h, 0.2), wall)
	w.box(w, Vector3(cx - hw, h * 0.5, cz), Vector3(0.2, h, hd * 2.0), wall)
	w.box(w, Vector3(cx + hw, h * 0.5, cz), Vector3(0.2, h, hd * 2.0), wall)
	var zs := cz + hd
	var door_l := cx - 1.9          # porte : 1,4 m de large
	w.add_poi("vetements", "sainte_anne", "Fil & Aiguille", "Vêtements et cabine d'essayage", "shop", Vector3(cx - 1.2, 0, cz + hd + 0.3), Rect2(cx - hw, cz - hd, hw * 2.0, hd * 2.0))
	var door_r := cx - 0.5
	for seg in [[cx - hw, door_l], [door_r, cx + hw]]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		var mx := (x0 + x1) * 0.5
		var wx := x1 - x0
		w.box(w, Vector3(mx, 0.45, zs), Vector3(wx, 0.9, 0.2), wall)                                           # allège
		var pane: MeshInstance3D = w.box(w, Vector3(mx, 1.95, zs), Vector3(wx - 0.1, 2.1, 0.04), Color.WHITE, true, 0.0, 1.0, gl)  # vitrine
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.box(w, Vector3(mx, h - 0.35, zs), Vector3(wx, 0.7, 0.2), wall)                                       # linteau
		for k in range(1, int(wx / 1.4)):
			w.box(w, Vector3(x0 + k * (wx / float(int(wx / 1.4))), 1.95, zs), Vector3(0.06, 2.1, 0.08), dark, false)   # meneaux
	w.box(w, Vector3((door_l + door_r) * 0.5, h - 0.2, zs), Vector3(door_r - door_l, 0.4, 0.2), wall)         # linteau de la porte
	w.box(w, Vector3(door_l - 0.03, 1.1, zs), Vector3(0.06, 2.2, 0.12), dark, false)
	w.box(w, Vector3(door_r + 0.03, 1.1, zs), Vector3(0.06, 2.2, 0.12), dark, false)
	# enseigne
	var sign: MeshInstance3D = w.box(w, Vector3(cx, h - 0.35, zs + 0.13), Vector3(hw * 2.0 + 0.2, 0.5, 0.06), Color(0.16, 0.2, 0.3), false)
	sign.name = "EnseigneVetements"
	var lb: Label3D = w.text3d(w, "FIL & AIGUILLE · VÊTEMENTS", Vector3(cx, h - 0.35, zs + 0.17), 0.0058, Color(0.97, 0.93, 0.82), false, 0)
	lb.name = "Enseigne"
	# portants le long du mur ouest (cintres et vêtements colorés)
	var cols := [Color(0.7, 0.2, 0.2), Color(0.25, 0.4, 0.6), Color(0.85, 0.75, 0.4), Color(0.25, 0.45, 0.35), Color(0.55, 0.3, 0.5), Color(0.8, 0.8, 0.78), Color(0.15, 0.15, 0.2)]
	var rx := cx - hw + 0.55
	w.cyl(w, Vector3(rx, 1.55, cz + 1.2), 0.02, 4.2, Color(0.7, 0.7, 0.72), 0.0, Vector3(PI / 2.0, 0, 0), 1.0, 0.3)
	for k in range(9):
		var hz := cz - 0.8 + k * 0.4
		w.box(w, Vector3(rx, 1.2, hz), Vector3(0.5, 0.75, 0.05), cols[k % cols.size()], false).rotation.y = PI / 2.0 + 0.12
	# étagères de pliés le long du mur est
	for lv in range(3):
		w.box(w, Vector3(cx + hw - 0.35, 0.55 + lv * 0.7, cz - 0.5), Vector3(0.5, 0.04, 4.8), wood)
		for k in range(5):
			w.box(w, Vector3(cx + hw - 0.35, 0.65 + lv * 0.7, cz - 2.5 + k * 0.95), Vector3(0.38, 0.16, 0.7), cols[(k + lv * 2) % cols.size()], false)
	# table centrale de pliés
	w.box(w, Vector3(cx + 0.3, 0.42, cz + 0.4), Vector3(1.8, 0.84, 1.0), wood)
	for k in range(4):
		w.box(w, Vector3(cx - 0.3 + k * 0.45, 0.94, cz + 0.4), Vector3(0.36, 0.2, 0.5), cols[(k + 1) % cols.size()], false)
	# mannequins (deux en vitrine, un près du comptoir)
	for mp in [Vector3(cx - 3.3, 0, zs - 0.8), Vector3(cx + 1.8, 0, zs - 0.8), Vector3(cx + 3.4, 0, zs - 0.8)]:
		var tone: Color = cols[int(mp.x) % cols.size()]
		w.cyl(w, mp + Vector3(0, 0.04, 0), 0.22, 0.08, dark)
		w.cyl(w, mp + Vector3(0, 0.55, 0), 0.03, 1.0, dark)
		w.box(w, mp + Vector3(0, 1.3, 0), Vector3(0.44, 0.6, 0.24), tone, false)
		w.ball(w, mp + Vector3(0, 1.75, 0), 0.11, Color(0.82, 0.78, 0.72))
	# comptoir + vendeur
	var ccx := cx + 2.4
	w.box(w, Vector3(ccx, 0.5, cz - 2.9), Vector3(2.6, 1.0, 0.8), wood)
	w.box(w, Vector3(ccx, 1.02, cz - 2.9), Vector3(2.7, 0.05, 0.9), Color(0.2, 0.2, 0.22), false)
	w.box(w, Vector3(ccx - 0.6, 1.1, cz - 2.9), Vector3(0.4, 0.06, 0.3), Color(0.1, 0.1, 0.1), false)         # caisse
	var seller := Node3D.new()
	seller.position = Vector3(ccx, 0.0, cz - 3.75)
	seller.rotation.y = PI
	w.add_child(seller)
	w.attach_person_model(seller, "crowd_5", "")
	w.spots["vetements"] = {"point": Vector3(ccx, 1.25, cz - 2.3), "dot": 0.85}
	# cabine d'essayage : alcôve au fond à gauche, rideaux ouverts, miroir au fond, tabouret
	var bx := FIT_POS.x
	var bz := FIT_POS.z
	w.box(w, Vector3(bx + 1.2, 1.2, bz), Vector3(0.1, 2.4, 2.8), Color(0.38, 0.3, 0.26))                          # cloison côté boutique
	w.box(w, Vector3(bx, 2.45, bz + 1.35), Vector3(2.5, 0.2, 0.2), Color(0.38, 0.3, 0.26), false)                # bandeau d'entrée
	w.box(w, Vector3(bx - 1.0, 1.15, bz + 1.35), Vector3(0.3, 2.3, 0.12), Color(0.5, 0.12, 0.2), false)          # rideau gauche
	w.box(w, Vector3(bx + 1.0, 1.15, bz + 1.35), Vector3(0.3, 2.3, 0.12), Color(0.5, 0.12, 0.2), false)          # rideau droit
	var mir: MeshInstance3D = w.box(w, Vector3(bx, 1.35, cz - hd + 0.13), Vector3(1.7, 2.3, 0.04), Color(0.78, 0.84, 0.9), false, 0.15)
	mir.name = "Miroir"
	w.box(w, Vector3(bx - 0.95, 0.25, bz - 0.9), Vector3(0.45, 0.5, 0.45), Color(0.45, 0.3, 0.2))                 # tabouret
	w.box(w, Vector3(bx, 0.03, bz), Vector3(2.0, 0.02, 2.4), Color(0.5, 0.12, 0.2), false)                         # tapis
	w.omni(Vector3(bx, 2.8, bz), Color(1.0, 0.92, 0.78), 1.0, 5.0)
	w.spots["cabine"] = {"point": Vector3(bx, 1.3, bz + 1.1), "dot": 0.8}
	# lumière générale
	w.omni(Vector3(cx, 3.2, cz + 0.5), Color(1.0, 0.9, 0.7), 1.3, 9.0)
	w.omni(Vector3(cx, 3.2, cz - 2.5), Color(1.0, 0.9, 0.7), 1.0, 8.0)
	# reflet de la vitrine sur le pavé (de nuit)
	var glow: MeshInstance3D = w.box(w, Vector3(cx, 0.045, zs + 1.3), Vector3(hw * 2.0, 0.004, 2.0), Color(1.0, 0.88, 0.62), false, 0.4, 0.1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.front_glows.append(glow)


func _sainte_anne() -> void:
	var ox := 600.0
	var n0 := _begin()
	var sh := _shared(Color(0.58, 0.54, 0.48), "pave", 1.6, Color(0.95, 0.92, 0.88))
	_ground(ox, Color(0.58, 0.54, 0.48), sh)
	_closing(ox, Color(0.46, 0.43, 0.4))
	var warm := [Color(0.82, 0.66, 0.46), Color(0.74, 0.55, 0.4), Color(0.85, 0.78, 0.6), Color(0.6, 0.45, 0.38)]
	w.facade_style = "sainte_anne"
	w.shops_plan = [{"x": ox - 14.0, "type": "cafe", "name": "Le Fumoir"}]
	var x := -22.0
	var i := 0
	while x < 22.0:
		var wd := 8.0 + float(i % 3) * 2.0
		_facade(ox, x + wd * 0.5, wd, -16.0, 1.0, 1, warm[i % 4], 8.0 + float(i % 2) * 2.0, i % 3)
		# colombages sur la façade
		for k in range(4):
			w.box(w, Vector3(ox + x + 1.0 + k * (wd / 4.0), 7.0, -15.78), Vector3(0.14, 3.2, 0.1), Color(0.2, 0.13, 0.08), false)
		w.box(w, Vector3(ox + x + wd * 0.5, 5.6, -15.78), Vector3(wd, 0.14, 0.1), Color(0.2, 0.13, 0.08), false)
		x += wd
		i += 1
	_facade(ox, -8.0, 26.0, 16.0, -1.0, 1, Color(0.8, 0.72, 0.58), 9.0, 5)
	_facade(ox, 16.0, 14.0, 16.0, -1.0, 1, Color(0.7, 0.55, 0.42), 10.0, 1)
	# grande façade d'église (volume fictif) au fond de la place
	var stone = w.surf(0, Color(0.62, 0.6, 0.56), 0.9, 0.95, 0.5)
	w.box(w, Vector3(ox, 6.0, -12.0), Vector3(9.0, 12.0, 3.0), Color.WHITE, true, 0.0, 1.0, stone)
	w.box(w, Vector3(ox - 3.0, 9.5, -12.0), Vector3(2.4, 19.0, 2.8), Color.WHITE, true, 0.0, 1.0, stone)
	w.box(w, Vector3(ox + 3.0, 9.5, -12.0), Vector3(2.4, 19.0, 2.8), Color.WHITE, true, 0.0, 1.0, stone)
	w.box(w, Vector3(ox, 3.0, -10.45), Vector3(2.4, 4.4, 0.2), Color(0.25, 0.17, 0.1), false)
	w.cyl(w, Vector3(ox, 9.0, -10.45), 1.0, 0.1, Color(0.9, 0.88, 0.8), 0.4, Vector3(PI / 2.0, 0, 0))
	w.omni(Vector3(ox, 5.0, -8.5), Color(1.0, 0.85, 0.55), 1.1, 9.0)
	# terrasses de café avec parasols
	var par := [Color(0.8, 0.25, 0.25), Color(0.25, 0.5, 0.7), Color(0.85, 0.7, 0.25)]
	for k in range(6):
		_table_set(ox, -18.0 + k * 3.4, 11.0 if k % 2 == 0 else 7.5, par[k % 3])
	for k in range(3):
		_table_set(ox, 8.0 + k * 3.6, 9.5, par[(k + 1) % 3])
	w.shops_plan = []
	# arbre central et pavage en cercle, lampadaires anciens
	w.cyl(w, Vector3(ox, 0.04, -2.0), 4.0, 0.08, Color(0.48, 0.44, 0.4), 0.0, Vector3.ZERO, 1.0, 0.8)
	if w.art_mode:
		w.art_prop("arbre_a", Vector3(ox, 0.0, -2.0), 0.0, {}, Vector3(0.5, 3.0, 0.5), 0.4)
	else:
		w.cyl(w, Vector3(ox, 1.4, -2.0), 0.35, 2.8, Color(0.3, 0.2, 0.12))
		w.ball(w, Vector3(ox, 4.0, -2.0), 2.6, Color(0.25, 0.5, 0.25))
	if w.art_mode:
		for mx in [-6.5, 6.5]:
			w.art_prop("massif", Vector3(ox + mx, 0.0, -2.0))
		w.art_prop("colonne", Vector3(ox + 10.0, 0.0, -4.0), 0.0, {}, Vector3(1.1, 2.3, 1.1))
	for lx in [-16.0, -5.0, 5.0, 16.0]:
		w._lamp(ox + lx, 3.0)
	_street_plate(w, "PLACE SAINTE-ANNE", Vector3(ox + 5.2, 3.2, -10.47))
	# habitués attablés
	var pc := [Color(0.5, 0.35, 0.3), Color(0.3, 0.4, 0.55), Color(0.55, 0.5, 0.3), Color(0.4, 0.5, 0.45)]
	for k in range(5):
		_crowd(w, Vector3(ox - 18.0 + k * 3.4 + 0.65, 0, (11.0 if k % 2 == 0 else 7.5)), pc[k % 4], PI * 0.5 + k)
	_metro_entrance("sainte_anne", ox, 0.0, 13.5, PI)
	_bikes(ox - 9.0, 14.6, PI / 2.0, 3)
	_player_car("sainte_anne", ox)
	_friend("nino", "Nino", Vector3(ox - 8.0, 0, 9.0), Color(0.9, 0.6, 0.15), 0.0)
	_boutique_vetements(ox)
	w.spots["nourrice_sainte_anne"] = {"point": Vector3(ox - 14.0, 1.4, 14.8), "dot": 0.8}
	_end("sainte_anne", n0)
