extends Node3D
const Inventory := preload("res://scripts/inventory.gd")
const Rennes := preload("res://scripts/rennes.gd")
const Transit := preload("res://scripts/transit.gd")
const Appartement := preload("res://scripts/appartement.gd")
# Décor de Kerdalu (quartier breton fictif) : granite, ardoise, pluie fine, lampadaires au sodium.
# Studio au centre, arrêt de bus à gauche, laverie Ker Écume en face à droite.

const NPC_NAMES := {"nora": "Nora", "theo": "Théo", "lena": "Léna", "yoann": "Yoann", "sam": "Sam", "ruben": "Ruben"}
const NPC_MODELS := {"lena": "crowd_1", "yoann": "crowd_4", "sam": "crowd_6", "ruben": "crowd_2"}
const NPC_TINTS := {"nora": Color(0.85, 0.35, 0.55), "theo": Color(0.3, 0.55, 0.85), "lena": Color(0.9, 0.55, 0.3), "yoann": Color(0.4, 0.7, 0.5), "sam": Color(0.7, 0.45, 0.8), "ruben": Color(0.55, 0.6, 0.3)}
const SLATE := Color(0.20, 0.22, 0.27)
const GRANITE := Color(0.50, 0.52, 0.56)
const SODIUM := Color(1.0, 0.75, 0.35)
const SHUTTERS := [Color(0.17, 0.32, 0.46), Color(0.22, 0.42, 0.34), Color(0.5, 0.18, 0.18), Color(0.35, 0.37, 0.4)]
const WINDOW_TINTS := [Color(1.0, 0.74, 0.38), Color(0.96, 0.84, 0.58), Color(1.0, 0.62, 0.32), Color(0.7, 0.84, 1.0)]

var spawn := Vector3(-1.3, 0.05, -5.2)
var npcs := {}      # clé d'offre -> Node3D
var markers := {}   # clé d'offre -> Node3D (losange au-dessus du PNJ)
var npc_home := {}  # position d'origine de chaque PNJ
var rng := RandomNumberGenerator.new()
var moon: DirectionalLight3D
var env: Environment
var omnis: Array = []
var rain: GPUParticles3D
# Abris de la pluie : emprise au sol (x, z) et hauteur des bâtiments et des pièces intérieures. Les gouttes
# qui traversent un toit y sont masquées (les collisions de particules n'existent pas en rendu Compatibility).
var rain_shelters: Array = []            # [Rect2, hauteur]
const RAIN_MAX_SHELTERS := 64
const ArtKit := preload("res://scripts/art_kit.gd")
const Art := preload("res://scripts/art_style.gd")
# modèles importés d'extérieur repeints au rendu cartoon (couleurs conservées, éclairage à paliers)
const ART_TOON_PROPS := ["abribus", "metro", "palmier", "terrasse", "arceau", "velo", "banc", "departs", "studio", "studio_porte", "laverie", "boutique_boulangerie", "boutique_epicerie", "boutique_cafe", "boutique_pharmacie", "boutique_librairie", "tente", "plant", "balcon_yanis", "carnet"]
# anciens modèles de véhicules -> modèles cartoon
const ART_VEHICLES := {"voiture": "veh_voiture", "fourgon": "veh_fourgon"}
var art_mode := true               # façades cartoon (modules assets/art) ; false = ancien décor en boîtes
var _ghost := false                # les boîtes posées sont invisibles (collision seule)
var _rain_mat: ShaderMaterial
var _rain_at := Vector3.INF
const RAIN_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform vec4 color : source_color = vec4(0.7, 0.8, 1.0, 0.4);
uniform int count = 0;
uniform vec4 rects[64];
uniform float tops[64];
void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	for (int i = 0; i < 64; i++) {
		if (i >= count) {
			break;
		}
		vec4 r = rects[i];
		if (w.x > r.x && w.x < r.z && w.z > r.y && w.z < r.w && w.y < tops[i]) {
			discard;
		}
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
"""
var _shader: Shader
var _hit_tweens := {}
var _hit_base := {}
var pickups := {}            # id -> {"node", "item", "qty", "name", "offset"}
var bed_point := Vector3(-2.4, 0.6, -5.6)
var map_pois: Array = []    # lieux de la carte : {"id", "zone", "name", "activity", "kind", "door": Vector3 (seuil de la porte, monde)}
var spots := {}              # id -> {"point", "dot"} : endroits où l'on peut interagir
var shutters: Node3D
var front_shutters: Node3D
var window_panes := {}          # abscisse -> vitrage cassable de la façade du studio
var broken_windows: Array = []
var front_glows: Array = []
var windows_total := 0           # fenêtres de façade posées
var windows_glass := 0           # dont vitrées (transparentes) : doit être égal au total
var curtain_panels: Array = []
var plant_node: Node3D
var door_pivot: Node3D
var door_body: StaticBody3D
var npc_knife := {}
var rennes: RefCounted
var zone := "gares"
var npc_tag := {}
var night := 1.0
var _sky_mat: ProceduralSkyMaterial
var _stars: Array = []


static func load_tex(path: String) -> Texture2D:
	# Charge une image déposée dans assets/ sans passer par l'import de l'éditeur.
	if not FileAccess.file_exists(path):
		return null
	# on lit les octets et on reconnaît le vrai format (une image WebP peut porter l'extension .jpg)
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 12:
		return null
	var img := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = img.load_webp_from_buffer(bytes)
	elif bytes[0] == 0x89 and bytes[1] == 0x50:
		err = img.load_png_from_buffer(bytes)
	else:
		err = img.load_jpg_from_buffer(bytes)
	if err != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


# ---------- helpers ----------

func _mat(color: Color, glow := 0.0, alpha := 1.0, rough := 0.85) -> Material:
	if art_mode and glow <= 0.0 and alpha >= 1.0:
		# décor en formes simples (mobilier, murs, objets) : rendu cartoon, couleur un peu ravivée
		return Art.toon(Color.from_hsv(color.h, clampf(color.s * 0.9 + 0.06, 0.0, 1.0), clampf(color.v * 0.72 + 0.12, 0.0, 1.0)))
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = alpha
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


var _tex_mats := {}


func tex_mat(name: String, meters := 2.0, tint := Color.WHITE, rough := 1.0) -> Material:
	# Matériau de sol texturé (assets/textures/sols/<nom>_albedo|_normal|_rough.jpg), projeté à plat en coordonnées monde (shaders/sol.gdshader) :
	# l'échelle (une image = `meters` mètres) reste la même partout, les dalles coupées en morceaux restent raccord.
	if art_mode:
		return _art_ground(name)
	var key := "%s|%.2f|%s" % [name, meters, tint.to_html()]
	if _tex_mats.has(key):
		return _tex_mats[key]
	var base := "res://assets/textures/sols/%s_" % name
	if not ResourceLoader.exists(base + "albedo.jpg"):
		return null
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sol.gdshader")
	m.set_shader_parameter("albedo_tex", load(base + "albedo.jpg"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("meters", meters)
	if ResourceLoader.exists(base + "normal.jpg"):
		m.set_shader_parameter("normal_tex", load(base + "normal.jpg"))
		m.set_shader_parameter("has_normal", true)
	if ResourceLoader.exists(base + "rough.jpg"):
		m.set_shader_parameter("rough_tex", load(base + "rough.jpg"))
		m.set_shader_parameter("has_rough", true)
	_tex_mats[key] = m
	return m


func _art_ground(name: String) -> ShaderMaterial:
	# Sols cartoon : bitume gris-violet, dallage décalé, bordures de granit, grandes dalles pour les esplanades.
	# Teintes un peu plus profondes que la palette : à plat sous le soleil, un sol clair brûle tout de suite.
	match name:
		"asphalte":
			return Art.ground(Art.color("bitume").darkened(0.3), 1)
		"granit_dalles":
			return Art.ground(Art.color("bordure").darkened(0.35), 2, Vector2(1.8, 1.8), 0.3)
		"esplanade", "calcaire":
			return Art.ground(Art.color("trottoir").darkened(0.38), 2, Vector2(1.8, 1.8), 0.28)
		_:
			return Art.ground(Art.color("trottoir").darkened(0.38), 0, Vector2(0.9, 0.45), 0.3)


func surf(kind: int, color: Color, tile := 1.0, rough := 0.9, dirt := 0.35) -> ShaderMaterial:
	if art_mode and (kind == 2 or kind == 3):
		return _art_ground("asphalte" if kind == 2 else "dalles")
	if art_mode and kind == 1:
		return Art.toon(color.lerp(Art.color("creme"), 0.45))                              # enduit des murs intérieurs
	if art_mode and kind == 0:
		return Art.toon(Art.color("pierre").lerp(color, 0.3).darkened(0.1))              # murs de pierre (bouts de rue, flancs)
	if art_mode and kind == 4:
		return Art.toon(Art.color("ardoise"))
	if _shader == null:
		_shader = load("res://shaders/surface.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("dirt", dirt)
	return m


func _add_solid(mi: MeshInstance3D, shape: Shape3D, offset := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = offset
	body.add_child(cs)
	mi.add_child(body)


func box(parent: Node, pos: Vector3, size: Vector3, color: Color, solid := true, glow := 0.0, alpha := 1.0, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat if mat != null else _mat(color, glow, alpha)
	mi.position = pos
	if _ghost:
		mi.visible = false          # collision seule : l'habillage visible vient des modules cartoon
	parent.add_child(mi)
	if solid:
		var bs := BoxShape3D.new()
		bs.size = size
		_add_solid(mi, bs)
	return mi


func cyl(parent: Node, pos: Vector3, radius: float, height: float, color: Color, glow := 0.0, rot := Vector3.ZERO, alpha := 1.0, rough := 0.85) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = _mat(color, glow, alpha, rough)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func capsule(parent: Node, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func ball(parent: Node, pos: Vector3, radius: float, color: Color, glow := 0.0, alpha := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.material_override = _mat(color, glow, alpha)
	mi.position = pos
	parent.add_child(mi)
	return mi


func text3d(parent: Node, text: String, pos: Vector3, px: float, color: Color, face_back := false, outline := 12) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.modulate = color
	l.outline_size = outline
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.position = pos
	if face_back:
		l.rotation.y = PI
	parent.add_child(l)
	return l


func omni(pos: Vector3, color: Color, energy: float, rng_m: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = color
	o.light_energy = energy
	o.omni_range = rng_m
	o.set_meta("base", energy)
	add_child(o)
	omnis.append(o)
	return o


func model(parent: Node, path: String, pos := Vector3.ZERO, yaw := 0.0, vis_end := 0.0) -> Node3D:
	# Modèle importé (glb de assets/props) : jamais fusionné par merge_static, garde ses matériaux, son verre et ses UV.
	if not ResourceLoader.exists(path):
		push_warning("modèle absent : " + path)
		return null
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	n.set_meta("prop", path)
	if art_mode and ART_TOON_PROPS.has(path.get_file().get_basename()):
		Art.toonify(n, {}, false, 0.012, 0.3 if path.ends_with("palmier.glb") else 0.0)
	if vis_end > 0.0:
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = vis_end
			(mi as MeshInstance3D).visibility_range_end_margin = 2.0
	return n


func repaint(n: Node, col: Color, prefix := "Peinture") -> void:
	# Change la teinte de carrosserie d'un véhicule importé (surfaces dont le matériau commence par `prefix`).
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m != null and m.resource_name.begins_with(prefix):
				var d := m.duplicate() as StandardMaterial3D
				d.albedo_color = col
				mi.set_surface_override_material(i, d)


var _shadow_mat: StandardMaterial3D


func contact_shadow(parent: Node, size: Vector2, pos := Vector3.ZERO, strength := 0.6) -> MeshInstance3D:
	# Ombre de contact douce posée au sol (sous un véhicule, un meuble) : un quad à dégradé radial, sans calcul d'ombre.
	if _shadow_mat == null:
		var gt := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(0, 0, 0, 1))
		gr.set_color(1, Color(0, 0, 0, 0))
		gr.add_point(0.55, Color(0, 0, 0, 0.75))
		gt.gradient = gr
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.albedo_texture = gt
		_shadow_mat.albedo_color = Color(0, 0, 0, 1)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var m := _shadow_mat.duplicate() as StandardMaterial3D
	m.albedo_color.a = strength
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, 0.012, 0)
	mi.name = "OmbreContact"
	parent.add_child(mi)
	return mi


func vehicle(parent: Node, path: String, pos: Vector3, yaw := 0.0, paint := Color(-1, 0, 0)) -> Node3D:
	# Véhicule importé + ombre de contact ; repeint si `paint` est donné.
	if not ResourceLoader.exists(path):
		return null
	var v := Node3D.new()
	v.position = pos
	v.rotation.y = yaw
	parent.add_child(v)
	var cartoon := art_mode and (ART_VEHICLES.has(path.get_file().get_basename()) or path.contains("/art/veh_"))
	if cartoon and ART_VEHICLES.has(path.get_file().get_basename()):
		path = "res://assets/art/%s.glb" % ART_VEHICLES[path.get_file().get_basename()]
	var m := model(v, path, Vector3.ZERO, 0.0, 90.0)
	if cartoon:
		# rendu cartoon avec contour ; la carrosserie prend la couleur demandée ; les gyrophares gardent leurs matériaux (le jeu les fait clignoter)
		var cp := paint
		if cp.r >= 0.0:
			cp = Color.from_hsv(paint.h, clampf(paint.s * 0.85 + 0.12, 0.0, 1.0), clampf(paint.v * 0.55 + 0.4, 0.0, 1.0))      # teintes d'origine ternes -> couleurs de dessin animé
		Art.toonify(m, {"Peinture": cp} if cp.r >= 0.0 else {}, true, 0.014)
		for gy in ["Gyro_rouge", "Gyro_bleu"]:
			var gn := m.find_child(gy, true, false) as MeshInstance3D
			if gn != null:
				gn.set_surface_override_material(0, null)
	elif paint.r >= 0.0:
		repaint(m, paint)
	var aabb := AABB()
	for c in m.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge((c as MeshInstance3D).get_aabb())
	contact_shadow(v, Vector2(aabb.size.x + 0.5, aabb.size.z + 0.4))
	return v


func slab(parent: Node, center: Vector3, size: Vector3, solid: bool, mat: Material, holes: Array) -> void:
	# Dalle (sol, trottoir) découpée autour de trémies rectangulaires (Rect2 en x/z du monde) : on la recompose en morceaux.
	var x0 := center.x - size.x * 0.5
	var x1 := center.x + size.x * 0.5
	var z0 := center.z - size.z * 0.5
	var z1 := center.z + size.z * 0.5
	var xs: Array = [x0, x1]
	var zs: Array = [z0, z1]
	var cut: Array = []
	for h in holes:
		var r: Rect2 = h
		if r.position.x < x1 and r.end.x > x0 and r.position.y < z1 and r.end.y > z0:
			cut.append(r)
			for v in [r.position.x, r.end.x]:
				if v > x0 and v < x1:
					xs.append(v)
			for v in [r.position.y, r.end.y]:
				if v > z0 and v < z1:
					zs.append(v)
	if cut.is_empty():
		box(parent, center, size, Color.WHITE, solid, 0.0, 1.0, mat)
		return
	xs.sort()
	zs.sort()
	for i in range(xs.size() - 1):
		for j in range(zs.size() - 1):
			var cx: float = (xs[i] + xs[i + 1]) * 0.5
			var cz: float = (zs[j] + zs[j + 1]) * 0.5
			var inside := false
			for r in cut:
				if (r as Rect2).has_point(Vector2(cx, cz)):
					inside = true
			if inside or xs[i + 1] - xs[i] < 0.001 or zs[j + 1] - zs[j] < 0.001:
				continue
			box(parent, Vector3(cx, center.y, cz), Vector3(xs[i + 1] - xs[i], size.y, zs[j + 1] - zs[j]), Color.WHITE, solid, 0.0, 1.0, mat)


func solid_box(pos: Vector3, size: Vector3, parent: Node = null) -> StaticBody3D:
	# Collision seule (le visuel vient d'un modèle importé).
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.position = pos
	(parent if parent != null else self).add_child(b)
	return b


func _pick(arr: Array) -> Color:
	return arr[rng.randi() % arr.size()]


# ---------- construction ----------

func build() -> void:
	if OS.get_cmdline_user_args().has("--art=0"):
		art_mode = false          # ancien décor en boîtes : comparaison de performance (--autotest=perf --art=0)
	for step in build_steps():
		step.call()


func build_steps() -> Array:
	# Étapes de construction, dans l'ordre : build() les enchaîne d'un coup, l'écran de chargement
	# en exécute une par image pour garder l'affichage fluide.
	var steps: Array = []
	steps.append(func():
		rng.seed = 35
		_environment()
		_ground()
		_buildings())
	steps.append(func():
		_studio()
		Appartement.build(self)
		_street_props()
		_laverie()
		_bus_stop()
		_rain()
		rennes = Rennes.new())
	for i in Rennes.STEP_COUNT:
		steps.append(func(): rennes.build_step(self, i))
	steps.append(func():
		npcs["laverie"] = _make_npc("laverie", Vector3(10.2, 0.0, 7.5))
		npcs["arret"] = _make_npc("arret", Vector3(-11.6, 0.0, 1.2))
		npcs["malo"] = _make_npc("malo", Vector3(19.4, 0.0, 6.8))
		for k in npcs:
			npc_home[k] = npcs[k].position
		_npc_bodies_to_layer2()
		merge_static(self))
	for zid in Transit.ZONES:
		steps.append(func():
			if rennes.roots.has(zid):
				merge_static(rennes.roots[zid]))
	steps.append(func():
		for z in rennes.roots:
			if not Transit.ZONES.has(z):
				merge_static(rennes.roots[z])
		GameSettings.video_changed.connect(apply_quality)
		apply_quality())
	return steps


const REFERRAL_SPOTS := {"lena": Vector3(606.0, 0.0, 5.0), "yoann": Vector3(207.0, 0.0, 5.0), "sam": Vector3(396.0, 0.0, 3.0), "ruben": Vector3(15.0, 0.0, 6.2)}


func ensure_referral(key: String) -> void:
	# Un client recommandé n'apparaît dans le quartier qu'une fois son contact reçu (pas de silhouette fantôme avant).
	if npcs.has(key) or not REFERRAL_SPOTS.has(key):
		return
	npcs[key] = _make_npc(key, REFERRAL_SPOTS[key])
	npc_home[key] = npcs[key].position
	_npc_bodies_to_layer2()


func _npc_bodies_to_layer2() -> void:
	# Les corps des PNJ sont sur la couche 2 : ils bloquent le joueur (son masque inclut 2) mais ni les rayons de visée
	# ni les balles (masque 1) : une personne qui passe entre toi et une station de métro ne t'empêche pas d'interagir.
	for k in actor_keys():
		var a := actor(k)
		if a == null:
			continue
		for c in a.get_children():
			if c is StaticBody3D:
				(c as StaticBody3D).collision_layer = 2
				(c as StaticBody3D).collision_mask = 0


func merge_static(root: Node3D) -> void:
	# Fusionne les décors sans collision (boîtes, cylindres, sphères) de même matériau en blocs de 16 m :
	# beaucoup moins d'appels de rendu, sans perdre le culling. Les nœuds nommés, translucides ou à enfants restent tels quels.
	var groups := {}
	for c in root.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.get_child_count() > 0 or not mi.visible or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or _stars.has(mi):
			continue
		if not (mi.name.begins_with("@") or mi.name.begins_with("MeshInstance3D")):
			continue
		var m := mi.mesh
		if not (m is BoxMesh or m is CylinderMesh or m is SphereMesh or m is CapsuleMesh):
			continue
		var mat := mi.material_override
		var key := ""
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			if sm.albedo_texture != null or sm.normal_texture != null:
				key = "t|%d" % sm.get_instance_id()       # matériau texturé : on ne fusionne qu'avec lui-même
			else:
				key = "s|%s|%s|%.2f|%.2f|%.2f" % [sm.albedo_color.to_html(), sm.emission.to_html() if sm.emission_enabled else "-", sm.emission_energy_multiplier if sm.emission_enabled else 0.0, sm.roughness, sm.metallic]
		elif mat is ShaderMaterial:
			key = "m|%d" % mat.get_instance_id()
		else:
			continue
		var cell := "%d|%d" % [floori(mi.position.x / 16.0), floori(mi.position.z / 16.0)]
		var gk := key + "|" + cell
		if not groups.has(gk):
			groups[gk] = {"mat": mat, "items": []}
		groups[gk]["items"].append(mi)
	var merged := 0
	for gk in groups:
		var items: Array = groups[gk]["items"]
		if items.size() < 3:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi in items:
			st.append_from(mi.mesh, 0, mi.transform)
		var am := st.commit()
		var out := MeshInstance3D.new()
		out.mesh = am
		out.material_override = groups[gk]["mat"]
		root.add_child(out)
		for mi in items:
			root.remove_child(mi)
			mi.queue_free()
		merged += items.size()
	if merged > 0:
		print("fusion décor : %d éléments regroupés (%s)" % [merged, root.name])


func apply_quality() -> void:
	# Réglages graphiques réels : ombres, brume, lueur, pluie.
	var q: Dictionary = GameSettings.quality_params()
	moon.shadow_enabled = q["dir_shadows"]
	# 2 tranches d'ombre au lieu de 4 en Moyen : le décor n'est dessiné que deux fois dans la carte des ombres
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if int(q.get("shadow_splits", 4)) >= 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	for o in omnis:
		o.shadow_enabled = q["omni_shadows"]
	env.fog_enabled = q["fog"]
	env.glow_enabled = q["glow"]
	rain.amount = maxi(1, int(q["rain"]))
	rain.emitting = int(q["rain"]) > 0


func _label_police(parent: Node) -> void:
	var l := text3d(parent, "POLICE", Vector3(0, 1.0, 0.99), 0.0035, Color(0.1, 0.2, 0.55), false, 0)
	var l2 := text3d(parent, "POLICE", Vector3(0, 1.0, -0.99), 0.0035, Color(0.1, 0.2, 0.55), false, 0)
	l2.rotation.y = PI


func actor(key: String) -> Node3D:
	# Tout personnage que le joueur peut frapper : clients, patrouille, amis, passants.
	if npcs.has(key):
		return npcs[key]
	if rennes != null and rennes.extras.has(key):
		return rennes.extras[key]
	return null


func actor_keys() -> Array:
	var out: Array = npcs.keys()
	if rennes != null:
		out.append_array(rennes.extras.keys())
	return out


func _tag_of(key: String) -> Label3D:
	if npc_tag.has(key):
		return npc_tag[key]
	var a := actor(key)
	if a != null:
		for c in a.get_children():
			if c is Label3D:
				return c
	return null


func _mount_in_hand(key: String, wp: Node3D) -> void:
	# L'arme suit la main droite du modèle animé (au lieu de flotter à côté du corps).
	var mot: NpcMotion = motion_of.get(key)
	if mot == null or mot.skeleton == null or wp.get_parent() is BoneAttachment3D:
		return
	var att := BoneAttachment3D.new()
	att.name = "Arme_" + wp.name
	att.bone_name = "hand_r"
	mot.skeleton.add_child(att)
	var vis := wp.visible
	if wp.get_parent() != null:
		wp.get_parent().remove_child(wp)
	att.add_child(wp)
	wp.position = Vector3(0.0, 0.06, 0.0)
	wp.rotation_degrees = Vector3(90, 0, 0)
	wp.visible = vis


func _weapon_of(key: String, gun: bool) -> Node3D:
	if npc_knife.has(key) and not gun:
		_mount_in_hand(key, npc_knife[key])
		return npc_knife[key]
	var a := actor(key)
	if a == null:
		return null
	var nm := "Pistolet" if gun else "Couteau"
	var wp: Node3D = _weapons.get(key + nm)
	if wp == null or not is_instance_valid(wp):
		wp = a.get_node_or_null(nm) as Node3D
	if wp == null:
		wp = Node3D.new()
		wp.name = nm
		wp.position = Vector3(0.4, 0.95, -0.35)
		a.add_child(wp)
		if gun:
			box(wp, Vector3(0, 0, -0.1), Vector3(0.05, 0.08, 0.26), Color(0.1, 0.1, 0.12), false)
			box(wp, Vector3(0, -0.07, 0.02), Vector3(0.05, 0.14, 0.06), Color(0.1, 0.1, 0.12), false)
		else:
			box(wp, Vector3(0, 0, -0.12), Vector3(0.025, 0.045, 0.28), Color(0.86, 0.88, 0.92), false)
			box(wp, Vector3(0, 0, 0.06), Vector3(0.04, 0.055, 0.1), Color(0.2, 0.12, 0.08), false)
		wp.visible = false
		_mount_in_hand(key, wp)
	_weapons[key + nm] = wp
	return wp


func _home_of(key: String) -> Vector3:
	if not npc_home.has(key):
		npc_home[key] = actor(key).position
	return npc_home[key]


func is_staggered(key: String) -> bool:
	if not _hit_tweens.has(key) or _hit_tweens[key] == null:
		return false
	var tw: Tween = _hit_tweens[key]
	return tw.is_valid() and tw.is_running()


func _nudge(key: String, offset: Vector3, roll: float, t_out: float, t_back: float) -> void:
	# Déplace un personnage d'un cran puis le ramène à sa position de départ (recul, élan).
	var n := actor(key)
	if n == null:
		return
	var base: Vector3 = n.position
	if is_staggered(key):
		(_hit_tweens[key] as Tween).kill()
		base = _hit_base[key]
	_hit_base[key] = base
	n.position = base
	n.rotation.z = 0.0
	var tw := create_tween()
	tw.tween_property(n, "position", base + offset, t_out)
	tw.parallel().tween_property(n, "rotation:z", roll, t_out)
	tw.tween_property(n, "position", base, t_back).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(n, "rotation:z", 0.0, t_back)
	_hit_tweens[key] = tw


func hit_npc(key: String, from: Vector3) -> void:
	# Réaction visuelle quand le joueur frappe quelqu'un : recul + secousse.
	var n := actor(key)
	if n == null:
		return
	var away: Vector3 = n.global_position - from
	away.y = 0.0
	_nudge(key, away.normalized() * 0.3, 0.3, 0.08, 0.35)
	var mot: NpcMotion = motion_of.get(key)
	if mot != null:
		mot.play_full("ual_hit")


func npc_lunge(key: String, toward: Vector3, gun := false) -> void:
	# Le personnage en colère se fend vers le joueur quand il frappe ou tire.
	var n := actor(key)
	if n == null:
		return
	var fwd: Vector3 = toward - n.global_position
	fwd.y = 0.0
	_nudge(key, fwd.normalized() * 0.22, -0.18, 0.08, 0.2)
	var mot: NpcMotion = motion_of.get(key)
	if mot != null:
		mot.play_full("ual_pistol_shoot" if gun else "ual_punch")


var ko := {}                         # clé -> true : passant au sol, inconscient (ni animation ni collision)


func set_ko(key: String, on: bool) -> void:
	# Passant KO : il tombe à plat (animation figée, plus de collision) ; on peut le porter. Réveillé, il se relève.
	var n := actor(key)
	if n == null:
		return
	var m: NpcMotion = motion_of.get(key)
	for c in n.get_children():
		if c is StaticBody3D:
			for cs in c.get_children():
				if cs is CollisionShape3D:
					(cs as CollisionShape3D).set_deferred("disabled", on)
	if _hit_tweens.has(key) and (_hit_tweens[key] as Tween).is_valid():
		(_hit_tweens[key] as Tween).kill()           # le recul du dernier coup ne le déplace plus
	if on:
		ko[key] = true
		if m != null:
			m.set_tick_enabled(false)
			if m.ap != null:
				m.ap.pause()
		lay_down(key, n.global_position)
	else:
		ko.erase(key)
		n.rotation = Vector3(0.0, n.rotation.y, 0.0)
		n.global_position.y = 0.0
		if m != null:
			m.set_tick_enabled(true)
			if m.ap != null and m.ap.assigned_animation != "":
				m.ap.play()


func lay_down(key: String, at: Vector3) -> void:
	# allongé au sol, dans l'axe où il regardait
	var n := actor(key)
	if n == null:
		return
	n.rotation = Vector3(-PI / 2.0, n.rotation.y, 0.0)
	n.global_position = Vector3(at.x, 0.16, at.z)


func set_angry(key: String, angry: bool, armed: bool, gun := false) -> void:
	var tag := _tag_of(key)
	if tag != null:
		tag.modulate = Color(1.0, 0.35, 0.3) if angry else Color(1, 1, 1)
	var wp := _weapon_of(key, gun)
	if wp != null:
		wp.visible = angry and (armed or gun)
	if not gun:
		var pistol: Node3D = _weapons.get(key + "Pistolet")
		if pistol != null:
			pistol.visible = false


func calm_npc(key: String) -> void:
	# Le personnage se calme et retourne à sa place (la patrouille reprend sa ronde).
	set_angry(key, false, false)
	set_angry(key, false, false, true)
	var n := actor(key)
	if n == null:
		return
	if is_staggered(key):
		(_hit_tweens[key] as Tween).kill()
	n.rotation.z = 0.0
	if key.begins_with("police") or key.begins_with("foule_") or key.begins_with("pieton_"):
		return                  # passants et patrouilles : le pilote de la vie de rue reprend depuis là où ils sont
	var tw := create_tween()
	tw.tween_property(n, "position", _home_of(key), 1.2)
	_hit_tweens[key] = tw
	_hit_base[key] = _home_of(key)


func set_door(open: bool) -> void:
	if door_pivot == null:
		return
	door_pivot.rotation.y = PI / 2.0 if open else 0.0
	if door_body != null:
		door_body.collision_layer = 1      # le battant garde sa collision, ouvert (replié contre le jambage) comme fermé


func add_poi(id: String, zone_id: String, pname: String, activity: String, kind: String, door: Vector3, inside := Rect2()) -> void:
	# inside : emprise intérieure (x, z monde) ; les étapes de mission ne se valident qu'à l'intérieur
	for p in map_pois:
		if p["id"] == id:
			return
	map_pois.append({"id": id, "zone": zone_id, "name": pname, "activity": activity, "kind": kind, "door": door, "inside": inside})
	if inside.size != Vector2.ZERO:
		add_rain_shelter(inside, 4.2)          # pièce visitable : pas de pluie sous son plafond


func poi(id: String) -> Dictionary:
	for p in map_pois:
		if p["id"] == id:
			return p
	return {}


func zone_id_at(pos: Vector3) -> String:
	return Transit.zone_at(pos)


func set_zone(id: String) -> void:
	zone = id
	rennes.show_zone(id)
	# pas de pluie à Montpellier
	rain.emitting = id != "montpellier" and int(GameSettings.quality_params()["rain"]) > 0
	if _sky_mat != null:
		set_time(_last_minutes)


func follow(pos: Vector3) -> void:
	# La pluie suit le joueur d'un quartier à l'autre.
	rain.global_position = Vector3(pos.x, 12.0, pos.z)
	if _rain_at == Vector3.INF or Vector2(pos.x - _rain_at.x, pos.z - _rain_at.z).length() > 4.0:
		_update_rain_shelters(pos)


func add_rain_shelter(r: Rect2, top: float) -> void:
	rain_shelters.append([r, top])
	_rain_at = Vector3.INF


func _update_rain_shelters(pos: Vector3) -> void:
	# Seuls les abris sous la zone de pluie (qui suit le joueur) sont transmis au shader, les plus proches d'abord.
	_rain_at = pos
	if _rain_mat == null:
		return
	var area := Rect2(pos.x - 32.0, pos.z - 12.0, 64.0, 24.0)
	var near: Array = []
	for s in rain_shelters:
		var r: Rect2 = s[0]
		if r.intersects(area):
			near.append([r.get_center().distance_squared_to(Vector2(pos.x, pos.z)), r, s[1]])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var rects := PackedVector4Array()
	var tops := PackedFloat32Array()
	rects.resize(RAIN_MAX_SHELTERS)
	tops.resize(RAIN_MAX_SHELTERS)
	var n := mini(near.size(), RAIN_MAX_SHELTERS)
	for i in range(n):
		var r2: Rect2 = near[i][1]
		rects[i] = Vector4(r2.position.x, r2.position.y, r2.end.x, r2.end.y)
		tops[i] = float(near[i][2])
	_rain_mat.set_shader_parameter("rects", rects)
	_rain_mat.set_shader_parameter("tops", tops)
	_rain_mat.set_shader_parameter("count", n)
	_rain_count = n


var _rain_count := 0


func rain_hidden_at(p: Vector3) -> bool:
	# Même règle que le shader de la pluie (tests).
	var mx: Variant = _rain_mat.get_shader_parameter("rects")
	var tp: Variant = _rain_mat.get_shader_parameter("tops")
	for i in range(_rain_count):
		var r: Vector4 = mx[i]
		if p.x > r.x and p.x < r.z and p.z > r.y and p.z < r.w and p.y < float(tp[i]):
			return true
	return false


func set_shutters(open: bool) -> void:
	shutters.visible = not open
	front_shutters.visible = not open
	for g in front_glows:
		g.visible = open


func is_window_broken(sx: float) -> bool:
	return broken_windows.has(sx)


func set_windows_broken(list: Array) -> void:
	# Restaure l'état (chargement) sans effet ni son.
	for sx in window_panes:
		_set_pane(sx, list.has(sx))
	broken_windows = list.duplicate()


func _set_pane(sx: float, broken: bool) -> void:
	var pane: MeshInstance3D = window_panes.get(sx)
	if pane == null:
		return
	pane.visible = not broken
	for c in pane.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 0 if broken else 1


func break_window(sx: float) -> bool:
	# Une balle brise la vitre : le verre disparaît, la collision aussi, des éclats retombent à l'intérieur.
	if broken_windows.has(sx) or not window_panes.has(sx):
		return false
	broken_windows.append(sx)
	_set_pane(sx, true)
	GameSettings.play_sfx("glass")
	var shards := CPUParticles3D.new()
	shards.amount = 46
	shards.one_shot = true
	shards.explosiveness = 0.95
	shards.lifetime = 1.4
	shards.direction = Vector3(0, 0.25, -1)
	shards.spread = 55.0
	shards.initial_velocity_min = 1.0
	shards.initial_velocity_max = 3.2
	shards.gravity = Vector3(0, -9.8, 0)
	shards.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	shards.emission_box_extents = Vector3(0.55, 0.65, 0.02)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 0.008)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.8, 0.92, 1.0, 0.7)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = sm
	shards.mesh = bm
	shards.position = Vector3(sx, 1.75, -1.1)
	add_child(shards)
	shards.emitting = true
	get_tree().create_timer(2.5).timeout.connect(shards.queue_free)
	return true


func set_curtains(closed: bool) -> void:
	for p in curtain_panels:
		var n: Node3D = p["node"]
		n.position.x = float(p["cx"]) if closed else float(p["ox"])
		n.scale.x = float(p["cw"]) if closed else float(p["ow"])


func _curtain_panel(pos: Vector3, open_x: float, closed_x: float, open_w: float, closed_w: float, h: float, col: Color) -> void:
	var n := Node3D.new()
	n.position = Vector3(open_x, pos.y, pos.z)
	add_child(n)
	box(n, Vector3.ZERO, Vector3(1.0, h, 0.06), col, false)
	n.scale.x = open_w
	curtain_panels.append({"node": n, "ox": open_x, "cx": closed_x, "ow": open_w, "cw": closed_w})


func _front_shutter(sx: float) -> void:
	# Volets intérieur et extérieur de la fenêtre côté rue, fermés tant que le joueur n'a pas ouvert.
	var wood := Color(0.33, 0.3, 0.27)
	var slat := Color(0.2, 0.18, 0.16)
	box(front_shutters, Vector3(sx, 1.7, -0.86), Vector3(1.34, 1.64, 0.05), wood, false)
	box(front_shutters, Vector3(sx, 1.7, -1.22), Vector3(1.3, 1.6, 0.04), wood, false)
	for i in range(7):
		box(front_shutters, Vector3(sx, 1.0 + i * 0.25, -0.82), Vector3(1.28, 0.03, 0.03), slat, false)
		box(front_shutters, Vector3(sx, 1.0 + i * 0.25, -1.25), Vector3(1.24, 0.03, 0.03), slat, false)


func set_plant(visible_plant: bool) -> void:
	plant_node.visible = visible_plant


func set_picked(ids: Array) -> void:
	for id in pickups:
		(pickups[id]["node"] as Node3D).visible = not ids.has(id)


static func night_factor(minutes: float) -> float:
	var h := fposmod(minutes, 1440.0) / 60.0
	if h >= 20.0 or h < 5.5:
		return 1.0
	if h < 7.0:
		return 1.0 - (h - 5.5) / 1.5
	if h < 18.0:
		return 0.0
	return (h - 18.0) / 2.0


var _last_minutes := 600.0


func set_time(minutes: float) -> void:
	_last_minutes = minutes
	# Lumière du jour ou de la nuit selon l'heure (20 h à 5 h 30 : nuit complète).
	night = night_factor(minutes)
	var n := night
	_sky_mat.sky_top_color = Color(0.32, 0.52, 0.85).lerp(Color(0.012, 0.02, 0.06), n)
	_sky_mat.sky_horizon_color = Color(0.7, 0.8, 0.9).lerp(Color(0.09, 0.13, 0.23), n)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color
	_sky_mat.ground_bottom_color = Color(0.3, 0.33, 0.38).lerp(Color(0.02, 0.03, 0.06), n)
	env.ambient_light_color = Color(0.72, 0.77, 0.88).lerp(Color(0.36, 0.43, 0.62), n)
	# jour : soleil franc et ambiante modérée (les ombres et les intérieurs gardent du relief), brume légère
	env.ambient_light_energy = lerpf(0.5, 0.5, n)
	env.fog_light_color = Color(0.62, 0.7, 0.8).lerp(Color(0.12, 0.16, 0.26), n)
	env.fog_density = lerpf(0.005, 0.011, n)
	moon.light_color = Color(1.0, 0.95, 0.85).lerp(Color(0.5, 0.6, 0.95), n)
	moon.light_energy = lerpf(1.55, 0.42, n)
	if zone == "montpellier":
		# le Sud : soleil plus chaud et plus fort, ciel plus profond, presque pas de brume
		moon.light_color = Color(1.0, 0.9, 0.74).lerp(Color(0.55, 0.62, 0.95), n)
		moon.light_energy = lerpf(1.9, 0.45, n)
		env.fog_density = lerpf(0.0015, 0.008, n)
		env.ambient_light_color = Color(0.85, 0.82, 0.78).lerp(Color(0.36, 0.43, 0.62), n)
		_sky_mat.sky_top_color = Color(0.18, 0.42, 0.85).lerp(Color(0.012, 0.02, 0.06), n)
	if art_mode:
		# rendu cartoon : soleil plus doux (les aplats clairs brûlent vite), ambiante plus haute pour garder les couleurs
		var j: Dictionary = Art.PROFILES["jour"]
		var nu: Dictionary = Art.PROFILES["nuit"]
		moon.light_energy = lerpf(float(j["sun_energy"]) * (1.2 if zone == "montpellier" else 1.0), float(nu["sun_energy"]) + 0.15, n)
		env.ambient_light_energy = lerpf(float(j["ambient_energy"]), float(nu["ambient_energy"]) + 0.1, n)
		env.tonemap_exposure = lerpf(float(j["exposure"]), float(nu["exposure"]), n)
		# fenêtres allumées (« Interieur ») : elles brillent la nuit
		var wg := lerpf(0.12, 1.6, n)
		for gm in Art.glow_mats:
			if is_instance_valid(gm):
				(gm as ShaderMaterial).set_shader_parameter("emission_energy", wg)
	for o in omnis:
		var day := 1.0 if o.has_meta("day") else 0.3      # néons d'un commerce ouvert : allumés aussi le jour
		o.light_energy = float(o.get_meta("base")) * lerpf(day, 1.0, n)
	for st in _stars:
		st.visible = n > 0.5


func _environment() -> void:
	env = Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.012, 0.02, 0.06)
	sky_mat.sky_horizon_color = Color(0.09, 0.13, 0.23)
	sky_mat.ground_horizon_color = Color(0.09, 0.13, 0.23)
	sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.06)
	sky_mat.sky_curve = 0.22
	var sky := Sky.new()
	sky.sky_material = sky_mat
	_sky_mat = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.43, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.16, 0.26)
	env.fog_density = 0.011
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.95
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.5, 0.6, 0.95)
	moon.light_energy = 0.42
	moon.rotation_degrees = Vector3(-55, 35, 0)
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
	# lune et étoiles (hors brume)
	var lune := ball(self, Vector3(-40, 70, -50), 4.0, Color(0.9, 0.94, 1.0), 1.6)
	(lune.material_override as StandardMaterial3D).disable_fog = true
	_stars.append(lune)
	for i in range(70):
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.25, 1.0), rng.randf_range(-1, 1)).normalized() * 160.0
		var st := ball(self, d, rng.randf_range(0.2, 0.45), Color(0.9, 0.93, 1.0), 1.4)
		(st.material_override as StandardMaterial3D).disable_fog = true
		_stars.append(st)


func _rain() -> void:
	rain = GPUParticles3D.new()
	rain.lifetime = 1.0
	rain.amount = 1200
	rain.visibility_aabb = AABB(Vector3(-30, -14, -6), Vector3(60, 16, 18))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26, 0.2, 5.0)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 1.5
	pm.initial_velocity_min = 13.0
	pm.initial_velocity_max = 16.0
	pm.gravity = Vector3(0, -6, 0)
	rain.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.008, 0.5, 0.008)
	var sh := Shader.new()
	sh.code = RAIN_SHADER
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = sh
	bm.material = _rain_mat
	rain.draw_pass_1 = bm
	rain.position = Vector3(0, 12, 4.0)
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)


func _ground() -> void:
	var holes := [Rennes.metro_hole("gares")]
	var asph := tex_mat("asphalte", 5.0, Color(0.78, 0.78, 0.82), 1.0)
	slab(self, Vector3(0, -0.2, 4), Vector3(120, 0.4, 80), true, asph if asph != null else surf(2, Color(0.15, 0.15, 0.17), 1.0, 0.8, 0.0), holes)
	var pav: Material = tex_mat("esplanade", 2.0, Color(0.82, 0.82, 0.84))
	if pav == null:
		pav = surf(3, Color(0.42, 0.42, 0.45), 1.0, 0.9, 0.0)
	slab(self, Vector3(0, 0.02, 0.75), Vector3(52, 0.04, 3.5), false, pav, holes)
	box(self, Vector3(0, 0.02, 7.75), Vector3(52, 0.04, 2.5), Color.WHITE, false, 0.0, 1.0, pav)
	var curb: Material = tex_mat("granit_dalles", 1.2, Color(1.25, 1.25, 1.28))
	if curb == null:
		curb = surf(0, Color(0.6, 0.6, 0.63), 1.0, 0.9, 0.0)
	box(self, Vector3(0, 0.03, 2.5), Vector3(52, 0.06, 0.14), Color.WHITE, false, 0.0, 1.0, curb)
	box(self, Vector3(0, 0.03, 6.5), Vector3(52, 0.06, 0.14), Color.WHITE, false, 0.0, 1.0, curb)
	var x := -21.0
	while x < 21.0:
		box(self, Vector3(x, 0.012, 4.5), Vector3(1.6, 0.02, 0.15), Color(0.8, 0.8, 0.75), false, 0.0, 1.0)
		x += 3.0
	# détails de chaussée : passage piéton, plaques d'égout, avaloirs le long du caniveau, ligne de rive
	for k in range(8):
		box(self, Vector3(-3.5 + k * 0.7, 0.014, 4.5), Vector3(0.4, 0.02, 3.6), Color(0.88, 0.88, 0.84), false)
	for mx in [-14.0, 9.0, 16.0]:
		cyl(self, Vector3(mx, 0.016, 4.2), 0.34, 0.02, Color(0.1, 0.1, 0.11), 0.0, Vector3.ZERO, 1.0, 0.5)
		cyl(self, Vector3(mx, 0.02, 4.2), 0.26, 0.012, Color(0.2, 0.2, 0.22), 0.0, Vector3.ZERO, 1.0, 0.4)
	for dx in [-17.0, -6.5, 6.5, 17.5]:
		box(self, Vector3(dx, 0.02, 2.72), Vector3(0.6, 0.015, 0.18), Color(0.07, 0.07, 0.08), false)
		box(self, Vector3(dx + 0.5, 0.02, 6.28), Vector3(0.6, 0.015, 0.18), Color(0.07, 0.07, 0.08), false)
	for lz in [2.75, 6.25]:
		box(self, Vector3(0, 0.012, lz), Vector3(52, 0.015, 0.1), Color(0.8, 0.8, 0.72), false)
	# flaques qui reflètent les lampadaires
	for i in range(9):
		var pr := rng.randf_range(0.5, 1.4)
		var pz := rng.randf_range(3.0, 6.2)
		var px := -18.0 + i * 4.6 + rng.randf_range(-1.0, 1.0)
		var pud := cyl(self, Vector3(px, 0.014, pz), pr, 0.004, Color(0.03, 0.05, 0.09), 0.0, Vector3.ZERO, 1.0, 0.04)
		pud.scale = Vector3(1.6, 1.0, 1.0)


const OPEN_W := 1.3          # largeur des ouvertures de façade
const SHOP_W := 2.4          # largeur d'une vitrine de commerce

# Vocabulaire de façade par quartier : volets, garde-corps, couleur des menuiseries et des enseignes, part de commerces.
const STYLES := {
	"gares": {"shutters": 0.12, "shop": 0.22, "rail": "barre", "frame": Color(0.22, 0.24, 0.27), "sign": Color(0.1, 0.12, 0.16), "awning": Color(0.15, 0.3, 0.45)},
	"cdg": {"shutters": 0.0, "shop": 0.25, "rail": "verre", "frame": Color(0.3, 0.32, 0.34), "sign": Color(0.16, 0.16, 0.18), "awning": Color(0.55, 0.2, 0.18)},
	"republique": {"shutters": 0.35, "shop": 0.3, "rail": "balcon", "frame": Color(0.12, 0.2, 0.17), "sign": Color(0.08, 0.18, 0.15), "awning": Color(0.12, 0.3, 0.22)},
	"sainte_anne": {"shutters": 0.7, "shop": 0.4, "rail": "", "frame": Color(0.2, 0.12, 0.08), "sign": Color(0.28, 0.08, 0.06), "awning": Color(0.55, 0.12, 0.1)},
	"montpellier": {"shutters": 0.85, "shop": 0.35, "rail": "balcon", "frame": Color(0.6, 0.55, 0.45), "sign": Color(0.15, 0.35, 0.4), "awning": Color(0.85, 0.75, 0.55)},
}
const SHOP_TYPES := ["epicerie", "boulangerie", "cafe", "librairie", "pharmacie"]
const SHOP_NAMES := {
	"epicerie": ["Épicerie du Coin", "Le Panier", "Proxi Goélands", "Alimentation Kerdalu"],
	"boulangerie": ["Le Fournil", "Au Pain d'Avoine", "Maison Kerbrat"],
	"cafe": ["Le Ty Zef", "Bar des Lices", "L'Escale"],
	"librairie": ["Librairie La Marge", "Le Livre Ouvert"],
	"pharmacie": ["Pharmacie de la Gare", "Pharmacie du Centre"],
}
var facade_style := "gares":
	set(v):
		facade_style = v
		_zone_shops.clear()          # chaque quartier tire ses propres commerces, sans doublon
var _zone_shops: Array = []
var shops_plan: Array = []          # [{"x": abscisse monde, "type", "name"}] : commerces voulus à un endroit précis
const SHELL_T := 2.2         # épaisseur de la façade creusée : profondeur des pièces visibles derrière les vitres


func _window(x: float, y: float, face_z: float, normal: float, lit: bool, shutters: bool, hollow := true) -> void:
	windows_total += 1
	var z := face_z + normal * 0.04
	var frame := Color(0.86, 0.84, 0.78)
	if hollow:
		# Vraie ouverture : cadre en barres, vitrage transparent, pièce visible derrière.
		var zf := face_z - normal * 0.05
		for k in [-1.0, 1.0]:
			box(self, Vector3(x + k * 0.62, y, zf), Vector3(0.06, 1.5, 0.16), frame, false)
		box(self, Vector3(x, y + 0.72, zf), Vector3(1.3, 0.06, 0.16), frame, false)
		box(self, Vector3(x, y - 0.72, zf), Vector3(1.3, 0.06, 0.16), frame, false)
		box(self, Vector3(x, y, zf), Vector3(0.04, 1.5, 0.1), frame, false)
		box(self, Vector3(x, y + 0.2, zf), Vector3(1.3, 0.04, 0.1), frame, false)
		var pane := box(self, Vector3(x, y, zf), Vector3(1.24, 1.44, 0.05), Color.WHITE, true, 0.0, 1.0, glass_material(0.1))
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		windows_glass += 1
		_window_interior(x, y, face_z, normal, lit)
	else:
		box(self, Vector3(x, y, z), Vector3(1.3, 1.6, 0.08), frame, false)
		# Fenêtre d'étage non ouverte sur une pièce : fond de pièce (allumé ou sombre) derrière un vrai vitrage transparent.
		var glass_col := _pick(WINDOW_TINTS) if lit else Color(0.05, 0.08, 0.14)
		var back := box(self, Vector3(x, y, z), Vector3(1.04, 1.34, 0.03), glass_col, false, 0.75 if lit else 0.0, 1.0)
		if not lit:
			back.material_override = _mat(glass_col, 0.0, 1.0, 0.1)
		var glass := box(self, Vector3(x, y, z + normal * 0.045), Vector3(1.1, 1.4, 0.02), Color.WHITE, false, 0.0, 1.0, glass_material(0.12))
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		windows_glass += 1
		box(self, Vector3(x, y, z + normal * 0.06), Vector3(0.06, 1.34, 0.04), frame, false)
		box(self, Vector3(x, y + 0.1, z + normal * 0.06), Vector3(1.04, 0.06, 0.04), frame, false)
	box(self, Vector3(x, y - 0.86, z + normal * 0.08), Vector3(1.6, 0.1, 0.26), Color(0.55, 0.55, 0.58), false)
	if shutters:
		var sc := _pick(SHUTTERS)
		box(self, Vector3(x - 0.95, y, z + normal * 0.04), Vector3(0.52, 1.6, 0.06), sc, false)
		box(self, Vector3(x + 0.95, y, z + normal * 0.04), Vector3(0.52, 1.6, 0.06), sc, false)


func _window_interior(x: float, y: float, face_z: float, normal: float, lit: bool) -> void:
	# Fond de la pièce visible par l'ouverture : mur, un meuble ou des étagères, et un plafonnier si c'est allumé.
	var zb := face_z - normal * (SHELL_T + 0.03)
	var tint := _pick(WINDOW_TINTS) if lit else Color(0.16, 0.18, 0.24)
	box(self, Vector3(x, y, zb), Vector3(OPEN_W, 1.5, 0.04), tint, false, 0.2 if lit else 0.0)
	var zi := face_z - normal * (SHELL_T - 0.3)
	var ground := y < 3.0
	match rng.randi() % 3:
		0:   # étagères chargées
			for k in range(3):
				box(self, Vector3(x, y - 0.45 + k * 0.42, zb + normal * 0.18), Vector3(1.1, 0.04, 0.3), Color(0.38, 0.27, 0.17), false)
				for j in range(4):
					var col := Color.from_hsv(rng.randf(), 0.5, 0.75)
					box(self, Vector3(x - 0.42 + j * 0.28, y - 0.35 + k * 0.42, zb + normal * 0.18), Vector3(0.18, 0.2, 0.2), col, false)
		1:   # comptoir et lampe
			box(self, Vector3(x, y - 0.5 if ground else y - 0.55, zi), Vector3(1.1, 0.5, 0.45), Color(0.45, 0.32, 0.2), false)
			box(self, Vector3(x + 0.3, y - 0.2, zi), Vector3(0.1, 0.1, 0.1), Color(1.0, 0.85, 0.5), false, 1.2 if lit else 0.0)
		_:   # rideau et plante
			box(self, Vector3(x - 0.38, y, zi), Vector3(0.4, 1.4, 0.06), Color(0.72, 0.62, 0.5), false)
			cyl(self, Vector3(x + 0.35, y - 0.4, zi), 0.14, 0.4, Color(0.55, 0.3, 0.2))
			ball(self, Vector3(x + 0.35, y - 0.05, zi), 0.2, Color(0.2, 0.5, 0.25))
	if lit:
		box(self, Vector3(x, y + 0.7, face_z - normal * 1.0), Vector3(0.5, 0.04, 0.5), Color(1.0, 0.85, 0.55), false, 2.0)


func _shell_row(cx: float, w: float, y0: float, y1: float, ys: float, ye: float, xs: Array, face_z: float, normal: float, mat: Material) -> void:
	# Une rangée de la façade : piliers pleins, allèges et linteaux autour des ouvertures.
	# xs = centres (largeur OPEN_W, hauteur ys-ye) ou [centre, largeur, bas, haut] pour une vitrine.
	var zc := face_z - normal * SHELL_T * 0.5
	var left := cx - w * 0.5
	var right := cx + w * 0.5
	for e in xs:
		var xo: float = e[0] if e is Array else e
		var ow: float = e[1] if e is Array else OPEN_W
		var oys: float = e[2] if e is Array else ys
		var oye: float = e[3] if e is Array else ye
		var pw: float = (xo - ow * 0.5) - left
		if pw > 0.01:
			box(self, Vector3(left + pw * 0.5, (y0 + y1) * 0.5, zc), Vector3(pw, y1 - y0, SHELL_T), Color.WHITE, true, 0.0, 1.0, mat)
		if oys - y0 > 0.01:
			box(self, Vector3(xo, (y0 + oys) * 0.5, zc), Vector3(ow, oys - y0, SHELL_T), Color.WHITE, true, 0.0, 1.0, mat)
		if y1 - oye > 0.01:
			box(self, Vector3(xo, (oye + y1) * 0.5, zc), Vector3(ow, y1 - oye, SHELL_T), Color.WHITE, true, 0.0, 1.0, mat)
		left = xo + ow * 0.5
	if right - left > 0.01:
		box(self, Vector3((left + right) * 0.5, (y0 + y1) * 0.5, zc), Vector3(right - left, y1 - y0, SHELL_T), Color.WHITE, true, 0.0, 1.0, mat)


func glass_material(alpha := 0.12) -> StandardMaterial3D:
	# Verre : teinte légère, reflet discret, on lit ce qu'il y a derrière.
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.86, 0.94, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic_specular = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _back_window() -> void:
	# Fenêtre en face du bureau : vrai vitrage transparent (légère teinte, reflets discrets) dans un cadre à croisillon.
	var frame := Color(0.92, 0.9, 0.86)
	var y := 1.7
	for k in [-1.0, 1.0]:
		box(self, Vector3(k * 0.72, y, -7.0), Vector3(0.06, 1.3, 0.14), frame, false)
	box(self, Vector3(0, 2.35 - 0.03, -7.0), Vector3(1.5, 0.06, 0.14), frame, false)
	box(self, Vector3(0, 1.05 + 0.03, -7.0), Vector3(1.5, 0.06, 0.14), frame, false)
	box(self, Vector3(0, y, -7.0), Vector3(0.04, 1.3, 0.1), frame, false)
	box(self, Vector3(0, y + 0.2, -7.0), Vector3(1.5, 0.04, 0.1), frame, false)
	var pane := box(self, Vector3(0, y, -7.0), Vector3(1.4, 1.24, 0.04), Color.WHITE, true, 0.0, 1.0, glass_material(0.1))
	pane.name = "VitrageBureau"
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(self, Vector3(0, 1.06, -6.86), Vector3(1.7, 0.04, 0.22), Color(0.45, 0.32, 0.2), false)        # tablette intérieure
	box(self, Vector3(0, 1.03, -7.18), Vector3(1.7, 0.06, 0.24), Color(0.58, 0.58, 0.6), false)        # appui extérieur
	_backyard()


func _backyard() -> void:
	# Ce qu'on voit par la fenêtre du fond : une cour, un mur bas, deux arbres et l'immeuble d'en face.
	var wall := surf(0, Color(0.6, 0.58, 0.55), 1.0, 0.95, 0.4)
	box(self, Vector3(0, 0.9, -10.5), Vector3(16.0, 1.8, 0.3), Color.WHITE, true, 0.0, 1.0, wall)
	for tx in [-3.4, 3.2]:
		if art_mode:
			art_prop("arbre_b", Vector3(tx, 0.0, -9.0), tx)
			continue
		cyl(self, Vector3(tx, 1.1, -9.0), 0.12, 2.2, Color(0.32, 0.22, 0.14))
		ball(self, Vector3(tx, 3.0, -9.0), 1.1, Color(0.22, 0.45, 0.24))
		ball(self, Vector3(tx + 0.5, 2.5, -9.4), 0.8, Color(0.26, 0.5, 0.28))
	_block(0.0, -22.0, 36.0, 8.0, 13.0, 1, Color(0.72, 0.68, 0.6), -18.0, 1.0, 2)


func _studio_window(sx: float) -> void:
	# Fenêtre du studio : cadre, croisillon, vitrage séparé, appui extérieur et tablette intérieure.
	var frame := Color(0.9, 0.88, 0.82)
	var y := 1.75
	box(self, Vector3(sx - 0.6, y, -1.1), Vector3(0.05, 1.4, 0.14), frame, false)
	box(self, Vector3(sx + 0.6, y, -1.1), Vector3(0.05, 1.4, 0.14), frame, false)
	box(self, Vector3(sx, 2.43, -1.1), Vector3(1.24, 0.05, 0.14), frame, false)
	box(self, Vector3(sx, 1.07, -1.1), Vector3(1.24, 0.05, 0.14), frame, false)
	box(self, Vector3(sx, y, -1.1), Vector3(0.04, 1.4, 0.1), frame, false)
	box(self, Vector3(sx, y + 0.2, -1.1), Vector3(1.24, 0.04, 0.1), frame, false)
	var pane := box(self, Vector3(sx, y, -1.1), Vector3(1.18, 1.34, 0.05), Color.WHITE, true, 0.0, 1.0, glass_material())
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.set_meta("glass_x", sx)
	window_panes[sx] = pane
	box(self, Vector3(sx, 1.02, -0.9), Vector3(1.5, 0.06, 0.3), Color(0.58, 0.58, 0.6), false)
	box(self, Vector3(sx, 1.06, -1.27), Vector3(1.4, 0.04, 0.24), Color(0.45, 0.32, 0.2), false)
	for k in [-1.0, 1.0]:
		box(self, Vector3(sx + k * 0.95, y, -0.95), Vector3(0.52, 1.6, 0.05), Color(0.17, 0.32, 0.46), false)


func _block(cx: float, cz: float, w: float, d: float, h: float, kind: int, color: Color, face_z: float, normal: float, door_slot := 2) -> void:
	if art_mode:
		_block_art(cx, cz, w, d, h, face_z, normal, door_slot)
		return
	add_rain_shelter(Rect2(cx - w * 0.5, cz - d * 0.5, w, d), h)      # pièces derrière les vitres : pas de pluie dedans
	var wall := surf(kind, color, 0.9, 0.95, 0.4)
	var bd := d - SHELL_T
	var st: Dictionary = STYLES.get(facade_style, STYLES["gares"])
	var ground_xs: Array = []
	var upper_xs: Array = []
	var shops := {}                 # abscisse -> [type, nom]
	var sx := cx - w * 0.5 + 1.6
	var sk := 0
	while sx < cx + w * 0.5 - 1.0:
		if sk != door_slot:
			var plan := _planned_shop(sx)
			if not plan.is_empty():
				shops[sx] = plan
			elif rng.randf() < float(st["shop"]) and sx - SHOP_W * 0.5 > cx - w * 0.5 + 0.25 and sx + SHOP_W * 0.5 < cx + w * 0.5 - 0.25 					and not shops.has(sx - 3.0):
				var t: String = SHOP_TYPES[rng.randi() % SHOP_TYPES.size()]
				var nm: String = SHOP_NAMES[t][rng.randi() % SHOP_NAMES[t].size()]
				if not _zone_shops.has(nm) and not (t == "pharmacie" and _zone_shops.has("pharmacie")):
					shops[sx] = [t, nm]
					_zone_shops.append(nm)
					_zone_shops.append(t)
			ground_xs.append([sx, SHOP_W, 0.0, 2.6] if shops.has(sx) else sx)
		upper_xs.append(sx)
		sx += 3.0
		sk += 1
	for x in shops:
		if shops[x][0] != "graines":
			_add_storefront(str(shops[x][0]), str(shops[x][1]), x, face_z, normal)
	_block_core(cx, w, d, h, face_z, normal, wall, shops)
	_shell_row(cx, w, 0.0, 3.4, 1.05, 2.55, ground_xs, face_z, normal, wall)
	# étages : une rangée de fenêtres tous les 3,1 m jusqu'au toit
	var floors: Array = []
	var fy := 3.4
	while fy + 2.4 < h:
		var top := fy + 3.1 if fy + 3.1 + 2.4 < h else h
		_shell_row(cx, w, fy, top, fy + 0.75, fy + 2.25, upper_xs, face_z, normal, wall)
		floors.append(fy + 1.5)
		fy = top
	if fy < h - 0.01:
		box(self, Vector3(cx, (fy + h) * 0.5, face_z - normal * SHELL_T * 0.5), Vector3(w, h - fy, SHELL_T), Color.WHITE, true, 0.0, 1.0, wall)
	# soubassement et corniche
	box(self, Vector3(cx, 0.35, face_z + normal * 0.06), Vector3(w + 0.1, 0.7, 0.14), Color(0.3, 0.31, 0.34), false)
	box(self, Vector3(cx, 3.35, face_z + normal * 0.1), Vector3(w + 0.1, 0.16, 0.24), Color(0.62, 0.62, 0.64), false)
	box(self, Vector3(cx, h - 0.1, face_z + normal * 0.12), Vector3(w + 0.1, 0.22, 0.28), Color(0.62, 0.62, 0.64), false)
	# toit d'ardoise à deux pentes + cheminées
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(d + 0.8, 2.4, w + 0.4)
	roof.mesh = pm
	roof.material_override = surf(4, Color(0.2, 0.23, 0.29), 1.0, 0.45, 0.0)
	roof.position = Vector3(cx, h + 1.2, cz)
	roof.rotation.y = PI / 2.0
	add_child(roof)
	for i in range(2):
		var chx := cx + rng.randf_range(-w * 0.35, w * 0.35)
		box(self, Vector3(chx, h + 1.8, cz + rng.randf_range(-0.8, 0.8)), Vector3(0.7, 1.8, 0.7), Color.WHITE, false, 0.0, 1.0, surf(0, Color(0.45, 0.28, 0.24), 1.0, 0.95, 0.0))
	# fenêtres, porte, commerces
	var slot := 0
	var x := cx - w * 0.5 + 1.6
	var shut := float(st["shutters"])
	while x < cx + w * 0.5 - 1.0:
		if slot == door_slot:
			_door(x, face_z, normal)
		elif shops.has(x):
			_shopfront(x, face_z, normal, shops[x][0], shops[x][1], st)
		else:
			_window(x, 1.8, face_z, normal, rng.randf() < 0.45, rng.randf() < shut)
		for k in floors.size():
			var wy: float = floors[k]
			_window(x, wy, face_z, normal, rng.randf() < 0.5, rng.randf() < shut)
			_window_rail(x, wy, face_z, normal, str(st["rail"]), k)
		x += 3.0
		slot += 1
	# balcon filant au premier étage (République, Montpellier)
	if str(st["rail"]) == "balcon" and floors.size() > 0:
		var by: float = floors[0] - 0.75
		box(self, Vector3(cx, by - 0.06, face_z + normal * 0.35), Vector3(w - 1.0, 0.12, 0.7), Color(0.62, 0.6, 0.56), false)
		box(self, Vector3(cx, by + 0.95, face_z + normal * 0.68), Vector3(w - 1.0, 0.04, 0.04), Color(0.08, 0.08, 0.09), false)
		var bx := cx - (w - 1.0) * 0.5
		while bx <= cx + (w - 1.0) * 0.5:
			box(self, Vector3(bx, by + 0.47, face_z + normal * 0.68), Vector3(0.02, 0.95, 0.02), Color(0.08, 0.08, 0.09), false)
			bx += 0.14
	# descentes d'eau pluviale aux deux bouts, gouttière, et regard au pied
	for ex in [cx - w * 0.5 + 0.22, cx + w * 0.5 - 0.22]:
		var dz := face_z + normal * 0.09
		var pipe := cyl(self, Vector3(ex, (h - 0.2) * 0.5, dz), 0.045, h - 0.2, Color(0.5, 0.52, 0.55), 0.0, Vector3.ZERO, 1.0, 0.4)
		pipe.name = "Descente"
		cyl(self, Vector3(ex, 0.15, dz + normal * 0.05), 0.05, 0.25, Color(0.42, 0.44, 0.47), 0.0, Vector3(normal * 0.6, 0, 0), 1.0, 0.4)
		box(self, Vector3(ex, 0.026, dz + normal * 0.35), Vector3(0.3, 0.012, 0.3), Color(0.08, 0.08, 0.09), false)
	box(self, Vector3(cx, h - 0.05, face_z + normal * 0.2), Vector3(w + 0.1, 0.12, 0.14), Color(0.5, 0.52, 0.55), false)


# ------------------------------------------------------------------ façades cartoon (modules assets/art/fac_*.glb)
# Par quartier : couleurs de mur possibles, de volets, de menuiserie, de toit (identifiants de Art.PALETTE).
const ART_ZONES := {
	"gares": {"mur": ["creme", "peche", "ciel", "sauge"], "volet": ["marine", "sarcelle", "bordeaux"], "cadre": "blanc_casse", "toit": "ardoise"},
	"cdg": {"mur": ["ivoire", "ciel", "pierre", "rose_poudre"], "volet": ["anthracite", "marine", "sarcelle"], "cadre": "anthracite", "toit": "zinc"},
	"republique": {"mur": ["sauge", "creme", "moutarde", "ivoire"], "volet": ["sapin", "marine", "bordeaux"], "cadre": "blanc_casse", "toit": "ardoise"},
	"sainte_anne": {"mur": ["brique", "terracotta", "moutarde", "peche"], "volet": ["sapin", "bordeaux", "anthracite"], "cadre": "bois_fonce", "toit": "tuile"},
	"montpellier": {"mur": ["peche", "moutarde", "terracotta", "rose_poudre", "creme"], "volet": ["sarcelle", "sapin", "marine"], "cadre": "blanc_casse", "toit": "tuile"},
}
# enseigne, store (palette) selon le métier
const ART_SHOPS := {
	"epicerie": ["sapin", "terracotta"], "boulangerie": ["bordeaux", "moutarde"], "cafe": ["marine", "bordeaux"],
	"librairie": ["sarcelle", "anthracite"], "pharmacie": ["sapin", "blanc_casse"], "graines": ["sapin", "sapin"],
}


func _atf(x: float, y: float, face_z: float, normal: float, s := Vector3.ONE) -> Transform3D:
	# Module face à la rue : yaw 0 si la rue est du côté +Z, demi-tour sinon.
	var b := Basis(Vector3.UP, 0.0 if normal > 0.0 else PI) * Basis.from_scale(s)
	return Transform3D(b, Vector3(x, y, face_z))


func _art_fill(batch, x0: float, x1: float, y: float, h: float, face_z: float, normal: float, roles: Dictionary, ground: bool) -> void:
	# Mur plein entre deux abscisses (bouts de façade que les modules de 3 m ne couvrent pas).
	if x1 - x0 < 0.02:
		return
	var nominal := 3.4 if ground else 3.1
	batch.add("fac_rdc_plein" if ground else "fac_etage_plein", _atf((x0 + x1) * 0.5, y, face_z, normal, Vector3((x1 - x0) / 3.0, h / nominal, 1.0)), roles)


func _block_art(cx: float, cz: float, w: float, d: float, h: float, face_z: float, normal: float, door_slot: int) -> void:
	add_rain_shelter(Rect2(cx - w * 0.5, cz - d * 0.5, w, d), h)
	var az: Dictionary = ART_ZONES.get(facade_style, ART_ZONES["gares"])
	var murs: Array = az["mur"]
	var mur_id: String = murs[rng.randi() % murs.size()]
	var volets: Array = az["volet"]
	var base := {"Mur": mur_id, "Cadre": az["cadre"], "Toit": az["toit"]}
	var st: Dictionary = STYLES.get(facade_style, STYLES["gares"])
	var left := cx - w * 0.5
	var right := cx + w * 0.5
	# 1. répartition des commerces (même règle que l'ancien décor)
	var ground_xs: Array = []
	var upper_xs: Array = []
	var shops := {}
	var sx := left + 1.6
	var sk := 0
	while sx < right - 1.0:
		if sk != door_slot:
			var plan := _planned_shop(sx)
			if not plan.is_empty():
				shops[sx] = plan
			elif rng.randf() < float(st["shop"]) and sx - SHOP_W * 0.5 > left + 0.25 and sx + SHOP_W * 0.5 < right - 0.25 and not shops.has(sx - 3.0):
				var t: String = SHOP_TYPES[rng.randi() % SHOP_TYPES.size()]
				var nm: String = SHOP_NAMES[t][rng.randi() % SHOP_NAMES[t].size()]
				if not _zone_shops.has(nm) and not (t == "pharmacie" and _zone_shops.has("pharmacie")):
					shops[sx] = [t, nm]
					_zone_shops.append(nm)
					_zone_shops.append(t)
			ground_xs.append([sx, SHOP_W, 0.0, 2.6] if shops.has(sx) else sx)
		upper_xs.append(sx)
		sx += 3.0
		sk += 1
	for x in shops:
		if shops[x][0] != "graines":
			_add_storefront(str(shops[x][0]), str(shops[x][1]), x, face_z, normal)
	# 2. volume plein (visible sur les flancs, en couleur de façade) et coque de collision invisible côté rue
	var wall := Art.toon(Art.color(mur_id))
	_block_core(cx, w, d, h, face_z, normal, wall, shops)
	_ghost = true
	_shell_row(cx, w, 0.0, 3.4, 1.05, 2.55, ground_xs, face_z, normal, wall)
	var floors: Array = []            # [bas, haut] de chaque étage
	var fy := 3.4
	while fy + 2.4 < h:
		var top := fy + 3.1 if fy + 3.1 + 2.4 < h else h
		_shell_row(cx, w, fy, top, fy + 0.75, fy + 2.25, upper_xs, face_z, normal, wall)
		floors.append([fy, top])
		fy = top
	if fy < h - 0.01:
		box(self, Vector3(cx, (fy + h) * 0.5, face_z - normal * SHELL_T * 0.5), Vector3(w, h - fy, SHELL_T), Color.WHITE, true, 0.0, 1.0, wall)
	_ghost = false
	# 3. habillage : un module par travée, fusionnés par matériau
	var batch = ArtKit.Batch.new()
	var chimney_slot := rng.randi() % maxi(1, upper_xs.size())
	var slot := 0
	var x := left + 1.6
	var last_end := left + 0.1
	_art_fill(batch, left, left + 0.1, 0.0, 3.4, face_z, normal, base, true)
	for fl in floors:
		_art_fill(batch, left, left + 0.1, fl[0], fl[1] - fl[0], face_z, normal, base, false)
	while x < right - 1.0:
		var roles := base.duplicate()
		var shut: String = volets[rng.randi() % volets.size()]
		roles["Volet"] = shut
		# rez-de-chaussée
		if slot == door_slot:
			batch.add("fac_rdc_porte", _atf(x, 0.0, face_z, normal), roles)
			omni(Vector3(x, 2.5, face_z + normal * 0.7), Color(1.0, 0.85, 0.55), 0.35, 3.0)
		elif shops.has(x):
			batch.add("fac_rdc_vitrine_ouverte", _atf(x, 0.0, face_z, normal), roles)
			_shopfront(x, face_z, normal, shops[x][0], shops[x][1], st)
		else:
			var gr := roles.duplicate()
			gr["Interieur"] = "allume" if rng.randf() < 0.45 else "eteint"
			batch.add("fac_rdc_fenetre", _atf(x, 0.0, face_z, normal), gr)
			windows_total += 1
			windows_glass += 1
			_ghost = true
			box(self, Vector3(x, 1.8, face_z - normal * 0.05), Vector3(1.1, 1.5, 0.1), Color.WHITE, true)
			_ghost = false
		# étages
		for k in floors.size():
			var f0: float = floors[k][0]
			var f1: float = floors[k][1]
			var fr := roles.duplicate()
			fr["Interieur"] = "allume" if rng.randf() < 0.5 else "eteint"
			var mod := "fac_etage_fenetre"
			if str(st["rail"]) == "balcon" and k == 0:
				mod = "fac_etage_balcon"
			elif rng.randf() < 0.28:
				mod = "fac_etage_fenetre_nu"
			elif rng.randf() < 0.15:
				mod = "fac_etage_fenetre_pot"
				fr["Fleur"] = ["fleur_rose", "fleur_jaune", "fleur_rouge"][rng.randi() % 3]
			var span := f1 - f0
			batch.add(mod, _atf(x, f0, face_z, normal, Vector3(1.0, minf(1.0, span / 3.1), 1.0)), fr)
			if span > 3.1 + 0.01:
				_art_fill(batch, x - 1.5, x + 1.5, f0 + 3.1, span - 3.1, face_z, normal, base, false)
			windows_total += 1
			windows_glass += 1
		# corniche et toit
		var rz := (d + 0.4) / 6.8
		batch.add("fac_corniche", _atf(x, h - 0.28, face_z, normal), base)
		var rmod := "fac_toit"
		if slot == chimney_slot:
			rmod = "fac_toit_cheminee"
		elif slot > 0 and (slot + int(absf(cx))) % 4 == 2:
			rmod = "fac_toit_lucarne"
		batch.add(rmod, _atf(x, h, face_z, normal, Vector3(1.0, 1.0, rz)), base)
		last_end = x + 1.5
		x += 3.0
		slot += 1
	# bouts de façade et de toit non couverts
	if right - last_end > 0.02:
		_art_fill(batch, last_end, right, 0.0, 3.4, face_z, normal, base, true)
		for fl in floors:
			_art_fill(batch, last_end, right, fl[0], fl[1] - fl[0], face_z, normal, base, false)
	batch.commit(self)
	# descentes d'eau pluviale aux deux bouts et regard au pied
	var metal := Art.toon(Art.color("metal_clair"))
	for ex in [left + 0.22, right - 0.22]:
		var dz := face_z + normal * 0.09
		var pipe := cyl(self, Vector3(ex, (h - 0.2) * 0.5, dz), 0.045, h - 0.2, Color.WHITE)
		pipe.material_override = metal
		pipe.name = "Descente"
		box(self, Vector3(ex, 0.026, dz + normal * 0.35), Vector3(0.3, 0.012, 0.3), Color.WHITE, false, 0.0, 1.0, Art.toon(Art.color("anthracite")))


func _shopfront_art(x: float, face_z: float, normal: float, type: String, sname: String) -> void:
	# Devanture cartoon : la menuiserie et le vitrage sont dans le module ; reste l'enseigne, le store et la collision de la vitre.
	var cols: Array = ART_SHOPS.get(type, ART_SHOPS["epicerie"])
	var z := face_z - normal * 0.05
	_ghost = true
	box(self, Vector3(x, 1.45, z), Vector3(SHOP_W - 0.12, 2.2, 0.06), Color.WHITE, true)
	_ghost = false
	var sz := face_z + normal * 0.06
	box(self, Vector3(x, 2.98, sz), Vector3(SHOP_W + 0.3, 0.46, 0.1), Color.WHITE, false, 0.0, 1.0, Art.toon(Art.color(cols[0])))
	var px := minf(0.0058, (SHOP_W + 0.1) / (float(sname.length()) * 36.0))
	var lb := text3d(self, sname.to_upper(), Vector3(x, 2.98, sz + normal * 0.06), px, Art.color("creme"), normal < 0.0, 0)
	lb.name = "Enseigne"
	if type in ["cafe", "boulangerie", "epicerie"]:
		var am := Art.toon(Art.color(cols[1]))
		var aw := box(self, Vector3(x, 2.5, face_z + normal * 0.55), Vector3(SHOP_W + 0.2, 0.05, 1.05), Color.WHITE, false, 0.0, 1.0, am)
		add_rain_shelter(Rect2(x - SHOP_W * 0.5 - 0.1, minf(face_z, face_z + normal * 1.05), SHOP_W + 0.2, 1.05), 2.3)
		aw.rotation.x = -0.32 * normal
		box(self, Vector3(x, 2.33, face_z + normal * 1.04), Vector3(SHOP_W + 0.2, 0.2, 0.03), Color.WHITE, false, 0.0, 1.0, Art.toon(Art.color(cols[1]).darkened(0.18)))
	if type == "pharmacie":
		var cz := face_z + normal * 0.45
		var green := Art.toon(Art.color("sapin").lightened(0.25), {"emission_color": Color("#59F08A"), "emission_energy": 0.9})
		box(self, Vector3(x - SHOP_W * 0.5 - 0.1, 3.3, face_z + normal * 0.2), Vector3(0.05, 0.05, 0.4), Color.WHITE, false, 0.0, 1.0, Art.toon(Art.color("anthracite")))
		box(self, Vector3(x - SHOP_W * 0.5 - 0.1, 3.3, cz), Vector3(0.1, 0.5, 0.16), Color.WHITE, false, 0.0, 1.0, green)
		box(self, Vector3(x - SHOP_W * 0.5 - 0.1, 3.3, cz), Vector3(0.1, 0.16, 0.5), Color.WHITE, false, 0.0, 1.0, green)
	var glow := box(self, Vector3(x, 0.045, face_z + normal * 1.0), Vector3(SHOP_W, 0.004, 1.6), Color(1.0, 0.88, 0.62), false, 0.4, 0.1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front_glows.append(glow)



const SEED_ROOM_D := 3.0     # profondeur ajoutée derrière la vitrine de la graineterie (boutique visitable)


func _block_core(cx: float, w: float, d: float, h: float, face_z: float, normal: float, wall: Material, shops: Dictionary) -> void:
	# Volume plein derrière la façade. Une graineterie y creuse sa boutique (largeur de la vitrine, SEED_ROOM_D de plus).
	var bd := d - SHELL_T
	var gx := INF
	for sx in shops:
		if shops[sx][0] == "graines":
			gx = sx
	var room := minf(SEED_ROOM_D, bd - 0.3)
	if gx == INF or room < 1.5:
		box(self, Vector3(cx, h * 0.5, face_z - normal * (SHELL_T + bd * 0.5)), Vector3(w, h, bd), Color.WHITE, true, 0.0, 1.0, wall)
		return
	var x0 := gx - SHOP_W * 0.5
	var x1 := gx + SHOP_W * 0.5
	var l := cx - w * 0.5
	var r := cx + w * 0.5
	box(self, Vector3((l + x0) * 0.5, h * 0.5, face_z - normal * (SHELL_T + bd * 0.5)), Vector3(x0 - l, h, bd), Color.WHITE, true, 0.0, 1.0, wall)
	box(self, Vector3((x1 + r) * 0.5, h * 0.5, face_z - normal * (SHELL_T + bd * 0.5)), Vector3(r - x1, h, bd), Color.WHITE, true, 0.0, 1.0, wall)
	var back := bd - room
	box(self, Vector3(gx, h * 0.5, face_z - normal * (SHELL_T + room + back * 0.5)), Vector3(SHOP_W, h, back), Color.WHITE, true, 0.0, 1.0, wall)
	box(self, Vector3(gx, (2.8 + h) * 0.5, face_z - normal * (SHELL_T + room * 0.5)), Vector3(SHOP_W, h - 2.8, room), Color.WHITE, true, 0.0, 1.0, wall)


func _seed_shop_front(x: float, face_z: float, normal: float, sname: String, st: Dictionary) -> void:
	# Graineterie visitable : vitrine à gauche, porte ouverte de 1,35 m à droite, boutique de 2,4 × 5,2 m,
	# étagères de sachets, comptoir au fond, vendeur derrière. Le point d'interaction est le comptoir (à l'intérieur).
	var fr: Color = st["frame"]
	var z := face_z - normal * 0.05
	var depth := SHELL_T + SEED_ROOM_D
	var inner := func(dz: float) -> float: return face_z - normal * dz
	# menuiserie : montants, linteau, vitrine (gauche, avec collision) et porte ouverte (droite)
	var gl0 := x - SHOP_W * 0.5 + 0.06
	var gl1 := x - 0.2
	if not art_mode:
		for k in [-1.0, 1.0]:
			box(self, Vector3(x + k * (SHOP_W * 0.5 - 0.04), 1.3, z), Vector3(0.08, 2.6, 0.14), fr, false)
		box(self, Vector3(x, 2.56, z), Vector3(SHOP_W, 0.08, 0.14), fr, false)
		box(self, Vector3((gl0 + gl1) * 0.5, 0.17, z), Vector3(gl1 - gl0, 0.34, 0.16), fr, false)                 # soubassement de la vitrine
		box(self, Vector3(gl1, 1.3, z), Vector3(0.06, 2.6, 0.12), fr, false)                                         # montant de la porte
	var pane := box(self, Vector3((gl0 + gl1) * 0.5, 1.45, z), Vector3(gl1 - gl0, 2.2, 0.03), Color.WHITE, true, 0.0, 1.0, glass_material(0.08))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# battant vitré ouvert, rabattu contre le mur intérieur droit (pas de collision)
	var hinge_x := x + SHOP_W * 0.5 - 0.1
	var leaf := box(self, Vector3(hinge_x - 0.03, 1.15, inner.call(0.75)), Vector3(0.04, 2.2, 1.25), Color.WHITE, false, 0.0, 1.0, glass_material(0.1))
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(self, Vector3(hinge_x - 0.03, 2.28, inner.call(0.75)), Vector3(0.06, 0.06, 1.25), fr, false)
	box(self, Vector3(hinge_x - 0.03, 0.04, inner.call(0.75)), Vector3(0.06, 0.06, 1.25), fr, false)
	# intérieur : sol, murs clairs, plafond, lumière
	var room_c: float = inner.call(depth * 0.5)
	box(self, Vector3(x, 0.05, room_c), Vector3(SHOP_W - 0.02, 0.02, depth - 0.1), Color(0.55, 0.42, 0.3), false)
	box(self, Vector3(x - SHOP_W * 0.5 + 0.02, 1.4, room_c), Vector3(0.04, 2.8, depth - 0.1), Color(0.86, 0.84, 0.76), false)
	box(self, Vector3(x + SHOP_W * 0.5 - 0.02, 1.4, room_c), Vector3(0.04, 2.8, depth - 0.1), Color(0.86, 0.84, 0.76), false)
	box(self, Vector3(x, 1.4, inner.call(depth - 0.02)), Vector3(SHOP_W, 2.8, 0.04), Color(0.62, 0.74, 0.55), false)
	box(self, Vector3(x, 2.79, room_c), Vector3(SHOP_W, 0.02, depth), Color(0.92, 0.9, 0.85), false)
	box(self, Vector3(x, 2.76, inner.call(depth * 0.5)), Vector3(0.25, 0.03, 2.4), Color(1.0, 0.97, 0.88), false, 1.2)
	omni(Vector3(x, 2.45, inner.call(1.6)), Color(1.0, 0.94, 0.82), 1.1, 5.0).set_meta("day", true)
	omni(Vector3(x, 2.45, inner.call(3.9)), Color(1.0, 0.94, 0.82), 1.1, 5.0).set_meta("day", true)
	# étagères de sachets le long du mur gauche (collision basse : on ne traverse pas les rayonnages)
	var shelf_x := x - SHOP_W * 0.5 + 0.22
	solid_box(Vector3(shelf_x, 0.9, inner.call(2.5)), Vector3(0.36, 1.8, 2.9))
	for k in range(4):
		var yy := 0.35 + k * 0.45
		box(self, Vector3(shelf_x, yy, inner.call(2.5)), Vector3(0.36, 0.03, 2.9), Color(0.5, 0.36, 0.22), false)
		for j in range(9):
			var pc: Color = [Color(0.85, 0.35, 0.3), Color(0.35, 0.6, 0.3), Color(0.9, 0.75, 0.3), Color(0.4, 0.5, 0.8), Color(0.7, 0.45, 0.7)][(j + k) % 5]
			box(self, Vector3(shelf_x + 0.05, yy + 0.12, inner.call(1.25 + j * 0.3)), Vector3(0.04, 0.2, 0.14), pc, false)
	box(self, Vector3(shelf_x, 1.85, inner.call(2.5)), Vector3(0.38, 0.06, 2.95), Color(0.45, 0.32, 0.2), false)
	# comptoir au fond (laisse un passage côté droit pour le vendeur)
	var cz: float = inner.call(depth - 1.25)
	box(self, Vector3(x - 0.25, 0.5, cz), Vector3(1.5, 1.0, 0.5), Color(0.48, 0.34, 0.22))
	box(self, Vector3(x - 0.25, 1.02, cz), Vector3(1.6, 0.05, 0.6), Color(0.72, 0.6, 0.42), false)
	box(self, Vector3(x - 0.55, 1.12, cz), Vector3(0.3, 0.15, 0.22), Color(0.2, 0.2, 0.22), false)            # caisse
	for j in range(5):
		box(self, Vector3(x - 0.15 + j * 0.09, 1.1, cz + normal * 0.1), Vector3(0.06, 0.12, 0.02), Color(0.35, 0.6, 0.3).lightened(j * 0.08), false)
	box(self, Vector3(x + SHOP_W * 0.5 - 0.15, 0.5, cz), Vector3(0.1, 1.0, 0.5), Color(0.48, 0.34, 0.22))      # battant du comptoir
	var seller := Node3D.new()
	seller.position = Vector3(x - 0.3, 0.0, inner.call(depth - 0.55))
	seller.rotation.y = PI if normal > 0.0 else 0.0        # face aux clients (les modèles regardent -Z)
	add_child(seller)
	attach_person_model(seller, "crowd_2", "")
	spots["graineterie"] = {"point": Vector3(x - 0.25, 1.15, cz + normal * 0.2), "dot": 0.85}
	add_poi("graineterie", Transit.zone_at(Vector3(x, 0.5, face_z + normal * 0.5)), sname, "Graines de culture : classiques et variétés", "shop", Vector3(x + 0.48, 0, face_z + normal * 0.3),
		Rect2(x - SHOP_W * 0.5, minf(face_z, face_z - normal * depth), SHOP_W, depth))
	# enseigne
	var sz := face_z + normal * 0.06
	box(self, Vector3(x, 2.98, sz), Vector3(SHOP_W + 0.3, 0.46, 0.08), st["sign"], false, 0.0, 1.0, Art.toon(Art.color("sapin")) if art_mode else null)
	var px := minf(0.0058, (SHOP_W + 0.1) / (float(sname.length()) * 36.0))
	var lb := text3d(self, sname.to_upper(), Vector3(x, 2.98, sz + normal * 0.045), px, Color(0.97, 0.93, 0.82), normal < 0.0, 0)
	lb.name = "Enseigne"
	var glow := box(self, Vector3(x, 0.045, face_z + normal * 1.0), Vector3(SHOP_W, 0.004, 1.6), Color(1.0, 0.88, 0.62), false, 0.4, 0.1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front_glows.append(glow)


var _grow_nodes := {}               # « bac2 », « bac3 », « placard » -> Node3D (créés à l'achat)
const EXTRA_BACS := [Vector3(-2.45, 0.0, -4.05), Vector3(-2.5, 0.0, -2.15)]
const PLACARD_POS := Vector3(2.45, 0.0, -1.85)


var _concert_poster: MeshInstance3D


func set_concert_poster(on: bool) -> void:
	# Affiche du concert de Charles-de-Gaulle sur la façade de la rue de Gares, la veille et le jour même.
	if _concert_poster == null:
		if not on:
			return
		var tex: Texture2D = load("res://assets/props/abribus_affiche_concert.webp") if ResourceLoader.exists("res://assets/props/abribus_affiche_concert.webp") else null
		_concert_poster = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.8, 1.15)
		_concert_poster.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		if tex == null:
			m.albedo_color = Color(0.9, 0.3, 0.4)
		_concert_poster.material_override = m
		_concert_poster.position = Vector3(-4.2, 1.7, -1.02)
		add_child(_concert_poster)
	_concert_poster.visible = on


func grow_visuals(bacs: int, placard: bool) -> void:
	# Bacs supplémentaires et placard de culture du studio : posés (avec leur collision) une fois achetés.
	spots["bacs_studio"] = {"point": Vector3(-2.3, 0.9, -3.1), "dot": 0.8}
	spots["placard"] = {"point": Vector3(2.12, 1.2, -1.85), "dot": 0.85}
	for i in range(EXTRA_BACS.size()):
		var key := "bac%d" % (i + 2)
		if bacs >= i + 2 and not _grow_nodes.has(key):
			var n := Node3D.new()
			n.position = EXTRA_BACS[i]
			n.rotation.y = -PI / 2.0
			add_child(n)
			if model(n, "res://assets/props/tente.glb") != null:
				model(n, "res://assets/props/plant.glb", Vector3(0, 0.43, 0), 0.4)
			else:
				_old_tent(n)
			solid_box(EXTRA_BACS[i] + Vector3(0, 0.8, 0), Vector3(0.7, 1.6, 0.7))
			_grow_nodes[key] = n
	if placard and not _grow_nodes.has("placard"):
		var p := Node3D.new()
		p.position = PLACARD_POS
		add_child(p)
		box(p, Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.8), Color(0.82, 0.8, 0.76), false)          # caisson
		box(p, Vector3(-0.31, 1.0, 0), Vector3(0.03, 1.9, 0.76), Color(0.7, 0.68, 0.64), false)      # porte
		box(p, Vector3(-0.33, 1.0, 0.3), Vector3(0.03, 0.2, 0.04), Color(0.2, 0.2, 0.2), false)      # poignée
		box(p, Vector3(0, 2.05, 0), Vector3(0.2, 0.1, 0.2), Color(0.3, 0.3, 0.32), false)            # aération
		solid_box(PLACARD_POS + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.8))
		_grow_nodes["placard"] = p


var storefronts: Array = []          # devantures du quartier : [{"id", "type", "name", "zone", "point", "door"}] (cibles des contrats)


func _add_storefront(t: String, nm: String, x: float, face_z: float, normal: float) -> void:
	# Chaque devanture devient un point d'interaction, actif seulement quand un contrat la vise.
	var p := Vector3(x, 1.2, face_z + normal * 0.25)
	var id := "vitrine_%d" % storefronts.size()
	storefronts.append({"id": id, "type": t, "name": nm, "zone": Transit.zone_at(Vector3(x, 0.5, face_z + normal * 0.5)), "point": p,
		"door": Vector3(x, 0.0, face_z + normal * 0.8)})
	spots[id] = {"point": p, "dot": 0.9}


func _planned_shop(x: float) -> Array:
	# un commerce prévu n'est posé qu'une fois (deux façades d'une même rue couvrent souvent la même abscisse)
	for p in shops_plan:
		if absf(float(p["x"]) - x) < 1.55 and not bool(p.get("used", false)):
			p["used"] = true
			return [p["type"], p["name"]]
	return []


func _window_rail(x: float, y: float, face_z: float, normal: float, kind: String, floor_i: int) -> void:
	# garde-corps des fenêtres d'étage : barre d'appui (Gares), verre (Charles-de-Gaulle)
	var z := face_z + normal * 0.07
	if kind == "barre":
		box(self, Vector3(x, y - 0.25, z), Vector3(1.3, 0.035, 0.035), Color(0.15, 0.16, 0.18), false)
		box(self, Vector3(x, y - 0.55, z), Vector3(1.3, 0.025, 0.025), Color(0.15, 0.16, 0.18), false)
	elif kind == "verre" and floor_i % 2 == 0:
		var g := box(self, Vector3(x, y - 0.4, z + normal * 0.03), Vector3(1.3, 0.75, 0.02), Color.WHITE, false, 0.0, 1.0, glass_material(0.22))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		box(self, Vector3(x, y - 0.02, z + normal * 0.03), Vector3(1.32, 0.04, 0.05), Color(0.6, 0.62, 0.64), false)


# Vendeur derrière son comptoir (position dans le repère du modèle : x en travers, z négatif vers le fond) et personnage.
const SHOP_SELLERS := {
	"cafe": [0.55, -1.9, "crowd_4"], "pharmacie": [0.2, -1.6, "crowd_5"], "boulangerie": [-0.1, -1.45, "crowd_1"], "epicerie": [0.6, -1.05, "crowd_6"],
}


func _shop_interior(type: String, x: float, oz: float, normal: float, yaw: float) -> void:
	# Intérieur vivant : deux lumières chaudes sous le plafond (jour seulement, comme la graineterie) et le vendeur à son comptoir.
	var cy := cos(yaw)
	var sy := sin(yaw)
	for lz in [-0.8, -1.6]:
		omni(Vector3(x + lz * sy, 2.3, oz + lz * cy), Color(1.0, 0.94, 0.82), 1.1, 4.0).set_meta("day", true)
	if SHOP_SELLERS.has(type):
		var s: Array = SHOP_SELLERS[type]
		var seller := Node3D.new()
		seller.position = Vector3(x + float(s[0]) * cy + float(s[1]) * sy, 0.045, oz - float(s[0]) * sy + float(s[1]) * cy)
		seller.rotation.y = PI if normal > 0.0 else 0.0        # face aux clients (les modèles regardent -Z)
		add_child(seller)
		attach_person_model(seller, str(s[2]), "")


func _shopfront(x: float, face_z: float, normal: float, type: String, sname: String, st: Dictionary) -> void:
	# Devanture : intérieur modélisé (premiers mètres), menuiserie, vitrage, enseigne lisible, store pour les métiers de bouche.
	if type == "graines":
		_seed_shop_front(x, face_z, normal, sname, st)
		return
	var yaw := 0.0 if normal > 0.0 else PI
	var model_type := "epicerie" if type == "graines" else type          # la graineterie réutilise l'intérieur de l'épicerie (étagères)
	var kit := model(self, "res://assets/props/boutique_%s.glb" % model_type, Vector3(x, 0.045, face_z - normal * 0.1), yaw, 32.0)   # le sol du kit (+0,5 cm) doit dépasser le dessus des pavés (4 cm) : sinon ils transparaissent dans la boutique
	if kit != null:
		for c in kit.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # à l'intérieur : pas de soleil
	_shop_interior(type, x, face_z - normal * 0.1, normal, yaw)
	if art_mode:
		_shopfront_art(x, face_z, normal, type, sname)
		return
	var fr: Color = st["frame"]
	var z := face_z - normal * 0.05
	for k in [-1.0, 1.0]:
		box(self, Vector3(x + k * (SHOP_W * 0.5 - 0.04), 1.3, z), Vector3(0.08, 2.6, 0.14), fr, false)
	box(self, Vector3(x, 2.56, z), Vector3(SHOP_W, 0.08, 0.14), fr, false)
	box(self, Vector3(x, 0.17, z), Vector3(SHOP_W, 0.34, 0.16), fr, false)                   # soubassement
	box(self, Vector3(x + 0.45, 1.45, z), Vector3(0.05, 2.2, 0.1), fr, false)              # montant de la porte
	box(self, Vector3(x + 0.85, 1.05, z + normal * 0.06), Vector3(0.03, 0.4, 0.03), Color(0.75, 0.75, 0.78), false)   # poignée
	var pane := box(self, Vector3(x, 1.45, z), Vector3(SHOP_W - 0.12, 2.2, 0.03), Color.WHITE, true, 0.0, 1.0, glass_material(0.08))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# enseigne en bandeau sur le linteau, texte à sa taille
	var sz := face_z + normal * 0.06
	box(self, Vector3(x, 2.98, sz), Vector3(SHOP_W + 0.3, 0.46, 0.08), st["sign"], false)
	var px := minf(0.0058, (SHOP_W + 0.1) / (float(sname.length()) * 36.0))
	var lb := text3d(self, sname.to_upper(), Vector3(x, 2.98, sz + normal * 0.045), px, Color(0.97, 0.93, 0.82), normal < 0.0, 0)
	lb.name = "Enseigne"
	if type in ["cafe", "boulangerie", "epicerie"]:
		var aw := box(self, Vector3(x, 2.5, face_z + normal * 0.55), Vector3(SHOP_W + 0.2, 0.04, 1.05), st["awning"], false)
		add_rain_shelter(Rect2(x - SHOP_W * 0.5 - 0.1, minf(face_z, face_z + normal * 1.05), SHOP_W + 0.2, 1.05), 2.3)   # sous le store
		aw.rotation.x = -0.32 * normal
		box(self, Vector3(x, 2.33, face_z + normal * 1.04), Vector3(SHOP_W + 0.2, 0.18, 0.02), (st["awning"] as Color).darkened(0.15), false)
	if type == "pharmacie":
		var cz := face_z + normal * 0.45
		box(self, Vector3(x - SHOP_W * 0.5 - 0.1, 3.3, face_z + normal * 0.2), Vector3(0.05, 0.05, 0.4), Color(0.2, 0.2, 0.2), false)
		box(self, Vector3(x - SHOP_W * 0.5 - 0.1, 3.3, cz), Vector3(0.08, 0.5, 0.16), Color(0.1, 0.85, 0.35), false, 1.5)
		box(self, Vector3(x - SHOP_W * 0.5 - 0.1, 3.3, cz), Vector3(0.08, 0.16, 0.5), Color(0.1, 0.85, 0.35), false, 1.5)
	# lumière de la vitrine sur le trottoir (de nuit)
	var glow := box(self, Vector3(x, 0.045, face_z + normal * 1.0), Vector3(SHOP_W, 0.004, 1.6), Color(1.0, 0.88, 0.62), false, 0.4, 0.1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front_glows.append(glow)


func _door(x: float, face_z: float, normal: float) -> void:
	var z := face_z + normal * 0.05
	var col := _pick(SHUTTERS)
	box(self, Vector3(x, 1.15, z), Vector3(1.5, 2.3, 0.1), Color(0.8, 0.78, 0.72), false)
	box(self, Vector3(x, 1.1, z + normal * 0.05), Vector3(1.2, 2.2, 0.08), col, false)
	box(self, Vector3(x, 1.95, z + normal * 0.1), Vector3(0.8, 0.3, 0.03), Color(1.0, 0.85, 0.5), false, 0.9)
	box(self, Vector3(x + 0.4, 1.1, z + normal * 0.11), Vector3(0.07, 0.07, 0.07), Color(0.85, 0.7, 0.3), false)
	box(self, Vector3(x, 0.06, z + normal * 0.3), Vector3(1.7, 0.12, 0.5), Color(0.5, 0.5, 0.53), false)
	box(self, Vector3(x, 2.55, z + normal * 0.2), Vector3(0.5, 0.12, 0.3), Color(0.22, 0.22, 0.25), false)
	omni(Vector3(x, 2.5, face_z + normal * 0.7), Color(1.0, 0.85, 0.55), 0.35, 3.0)


func _buildings() -> void:
	facade_style = "gares"
	_block(-12.6, -5.0, 18.8, 8.0, 7.5, 0, GRANITE, -1.0, 1.0, 1)
	_block(12.6, -5.0, 18.8, 8.0, 7.5, 1, Color(0.78, 0.7, 0.55), -1.0, 1.0, 3)
	_block(-8.25, 13.0, 27.5, 8.0, 7.5, 0, Color(0.46, 0.49, 0.55), 9.0, -1.0, 4)
	_block(19.5, 13.0, 5.0, 8.0, 7.5, 1, Color(0.7, 0.74, 0.7), 9.0, -1.0, 0)
	# bouts de rue fermés
	var end := surf(0, GRANITE, 0.9, 0.95, 0.4)
	box(self, Vector3(-24, 4, 4), Vector3(4, 8, 10), Color.WHITE, true, 0.0, 1.0, end)
	box(self, Vector3(24, 4, 4), Vector3(4, 8, 10), Color.WHITE, true, 0.0, 1.0, end)


func _studio() -> void:
	var plaster := surf(1, Color(0.84, 0.78, 0.68), 1.0, 0.95, 0.25)
	var h := 3.2
	# Intérieur (parquet, doublages, plinthes, mobilier, objets) : modèle tools/blender/props/build_studio.py
	var interior := model(self, "res://assets/props/studio.glb", Vector3.ZERO, 0.0, 45.0)
	if interior != null:
		interior.name = "StudioInterieur"
	box(self, Vector3(-3.1, 1.6, -4.05), Vector3(0.2, h, 5.9), Color.WHITE, true, 0.0, 1.0, plaster)
	box(self, Vector3(3.1, 1.6, -4.05), Vector3(0.2, h, 5.9), Color.WHITE, true, 0.0, 1.0, plaster)
	# Mur du fond percé de la fenêtre sur cour (ouverture de 1,5 m, de 1,05 m à 2,35 m) : piliers, allège et linteau.
	for bx in [-1.975, 1.975]:
		box(self, Vector3(bx, 1.6, -7.0), Vector3(2.45, h, 0.2), Color.WHITE, true, 0.0, 1.0, plaster)
	box(self, Vector3(0, 0.525, -7.0), Vector3(1.5, 1.05, 0.2), Color.WHITE, true, 0.0, 1.0, plaster)
	box(self, Vector3(0, 2.775, -7.0), Vector3(1.5, 0.85, 0.2), Color.WHITE, true, 0.0, 1.0, plaster)
	# Mur de façade percé de vraies ouvertures (fenêtres à x = ±1,9, de 1,05 m à 2,45 m) : jambages, allèges et linteaux.
	for jx in [-2.86, 2.86]:
		box(self, Vector3(jx, 1.6, -1.1), Vector3(0.68, h, 0.2), Color.WHITE, true, 0.0, 1.0, plaster)
	# Jambages de la porte : le visuel reste à 0,6 m de l'axe, mais la collision s'arrête à 0,72 m
	# (1,44 m de passage pour un joueur de 0,70 m : plus de coincement dans l'encadrement).
	for sg in [-1.0, 1.0]:
		box(self, Vector3(sg * 0.94, 1.6, -1.1), Vector3(0.68, h, 0.2), Color.WHITE, false, 0.0, 1.0, plaster)
		var jb := StaticBody3D.new()
		var jcs := CollisionShape3D.new()
		var jsh := BoxShape3D.new()
		jsh.size = Vector3(0.56, h, 0.2)
		jcs.shape = jsh
		jb.position = Vector3(sg * 1.0, 1.6, -1.1)
		jb.add_child(jcs)
		add_child(jb)
	for wx in [-1.9, 1.9]:
		box(self, Vector3(wx, 0.525, -1.1), Vector3(1.24, 1.05, 0.2), Color.WHITE, true, 0.0, 1.0, plaster)
		box(self, Vector3(wx, 2.825, -1.1), Vector3(1.24, 0.75, 0.2), Color.WHITE, true, 0.0, 1.0, plaster)
	box(self, Vector3(0, 2.75, -1.1), Vector3(1.2, 0.9, 0.2), Color.WHITE, true, 0.0, 1.0, plaster)
	# porte d'entrée du studio (fermée au départ ; les clés la verrouillent)
	door_pivot = Node3D.new()
	door_pivot.position = Vector3(-0.58, 0.0, -1.1)
	add_child(door_pivot)
	var dm := box(door_pivot, Vector3(0.58, 1.15, 0.0), Vector3(1.16, 2.3, 0.07), Color(0.34, 0.22, 0.13), true)
	door_body = dm.get_child(0) as StaticBody3D
	if model(door_pivot, "res://assets/props/studio_porte.glb") != null:
		dm.mesh = null          # le battant modélisé remplace la boîte ; la collision reste celle de la boîte
	else:
		box(door_pivot, Vector3(1.0, 1.1, -0.06), Vector3(0.07, 0.07, 0.1), Color(0.85, 0.7, 0.3), false)
		box(door_pivot, Vector3(1.0, 1.1, 0.06), Vector3(0.07, 0.07, 0.1), Color(0.85, 0.7, 0.3), false)
	spots["door"] = {"point": Vector3(0, 1.1, -1.1), "dot": 0.8}
	add_poi("studio", "gares", "Studio", "Chez toi : lit, bac de culture, ordinateur", "home", Vector3(0, 0, -0.85), Rect2(-3.2, -7.0, 6.4, 5.9))
	box(self, Vector3(0, 3.31, -4.05), Vector3(6.4, 0.2, 6.1), Color(0.88, 0.85, 0.8))      # 1 cm au-dessus du plafond modélisé
	box(self, Vector3(0, 5.45, -4.05), Vector3(6.4, 4.1, 6.1), Color.WHITE, true, 0.0, 1.0, surf(0, Color(0.52, 0.54, 0.58), 0.9, 0.95, 0.4))
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(6.8, 2.4, 6.6)
	roof.mesh = pm
	roof.material_override = surf(4, Color(0.2, 0.23, 0.29), 1.0, 0.45, 0.0)
	roof.position = Vector3(0, 8.7, -4.05)
	roof.rotation.y = PI / 2.0
	add_child(roof)
	for sx in [-1.6, 1.6]:
		_window(sx, 4.9, -1.0, 1.0, true, true, false)
	# façade : encadrement de porte, plaque, fenêtres du rez-de-chaussée
	var wood := Color(0.3, 0.2, 0.12)
	box(self, Vector3(-0.66, 1.2, -0.95), Vector3(0.14, 2.4, 0.25), wood, false)
	box(self, Vector3(0.66, 1.2, -0.95), Vector3(0.14, 2.4, 0.25), wood, false)
	box(self, Vector3(0, 2.4, -0.95), Vector3(1.46, 0.14, 0.25), wood, false)
	text3d(self, "STUDIO 12", Vector3(0, 2.78, -0.93), 0.004, Color(1.0, 0.9, 0.7))
	box(self, Vector3(0, 0.03, -0.55), Vector3(1.4, 0.04, 0.8), Color(0.35, 0.2, 0.2), false)   # paillasson
	front_shutters = Node3D.new()
	add_child(front_shutters)
	for sx in [-1.9, 1.9]:
		_studio_window(sx)
		_front_shutter(sx)
		_curtain_panel(Vector3(0, 1.65, -1.32), sx - 0.8, sx - 0.33, 0.3, 0.66, 1.5, Color(0.6, 0.25, 0.25))
		_curtain_panel(Vector3(0, 1.65, -1.32), sx + 0.8, sx + 0.33, 0.3, 0.66, 1.5, Color(0.6, 0.25, 0.25))
		spots["shutters_f%d" % (1 if sx < 0.0 else 2)] = {"point": Vector3(sx, 1.9, -1.25), "dot": 0.93}
		spots["curtains_f%d" % (1 if sx < 0.0 else 2)] = {"point": Vector3(sx + (0.7 if sx > 0.0 else -0.7), 1.2, -1.3), "dot": 0.96}
	box(self, Vector3(4.6, 3.6, -0.97), Vector3(2.0, 0.45, 0.05), Color(0.1, 0.25, 0.55), false, 0.3)
	text3d(self, "RUE DES GOÉLANDS", Vector3(4.6, 3.6, -0.93), 0.0035, Color(1, 1, 1), false, 4)
	# fenêtre sur cour (fond) : vitrage de nuit et rideaux
	_back_window()
	_curtain_panel(Vector3(0, 1.65, -6.82), -1.0, -0.43, 0.45, 0.86, 1.5, Color(0.6, 0.25, 0.25))
	_curtain_panel(Vector3(0, 1.65, -6.82), 1.0, 0.43, 0.45, 0.86, 1.5, Color(0.6, 0.25, 0.25))
	spots["curtains"] = {"point": Vector3(1.05, 1.0, -6.6), "dot": 0.95}
	box(self, Vector3(0, 2.5, -6.8), Vector3(2.5, 0.05, 0.05), Color(0.3, 0.25, 0.2), false)
	# mobilier : collisions seules (visuel dans studio.glb, mêmes emprises qu'avant pour le lit et le bureau)
	solid_box(Vector3(-2.4, 0.2, -5.6), Vector3(1.0, 0.4, 2.0))          # lit
	solid_box(Vector3(0.8, 0.75, -6.4), Vector3(1.4, 0.06, 0.7))         # plateau du bureau
	solid_box(Vector3(0.38, 0.33, -6.42), Vector3(0.4, 0.6, 0.5))        # caisson
	solid_box(Vector3(0.85, 0.45, -5.72), Vector3(0.5, 0.9, 0.5))        # chaise
	solid_box(Vector3(-1.6, 0.2, -6.6), Vector3(0.46, 0.4, 0.36))        # caisse de chevet
	solid_box(Vector3(2.7, 0.45, -4.9), Vector3(0.6, 0.9, 1.9))          # coin cuisine
	solid_box(Vector3(-2.6, 0.4, -3.1), Vector3(0.4, 0.8, 0.4))          # plante (pot)
	# ombres de contact douces sous les meubles (les lampes d'intérieur n'ont pas d'ombres en qualité Moyen)
	for sh in [[Vector3(-2.4, 0.04, -5.6), Vector2(1.3, 2.3)], [Vector3(0.8, 0.04, -6.4), Vector2(1.7, 1.0)], [Vector3(0.85, 0.04, -5.72), Vector2(0.7, 0.7)],
			[Vector3(2.65, 0.04, -3.2), Vector2(0.9, 1.5)], [Vector3(2.7, 0.04, -4.9), Vector2(0.85, 2.1)], [Vector3(-1.6, 0.04, -6.6), Vector2(0.6, 0.5)],
			[Vector3(2.35, 0.04, -6.4), Vector2(1.2, 1.2)]]:
		contact_shadow(self, sh[1], sh[0], 0.45)
	# volets de la fenêtre du fond (fermés au réveil)
	shutters = Node3D.new()
	add_child(shutters)
	box(shutters, Vector3(0, 1.7, -6.78), Vector3(1.6, 1.2, 0.06), Color(0.33, 0.3, 0.27), false)
	for i in range(6):
		box(shutters, Vector3(0, 1.2 + i * 0.2, -6.74), Vector3(1.55, 0.03, 0.04), Color(0.2, 0.18, 0.16), false)
	spots["shutters"] = {"point": Vector3(0, 1.7, -6.6), "dot": 0.9}
	spots["bed"] = {"point": bed_point, "dot": 0.9}
	# ordinateur portable sur la table (comptes) : modélisé dans studio.glb
	spots["laptop"] = {"point": Vector3(0.45, 0.9, -6.5), "dot": 0.93}
	# bac de culture
	var pot_n := Node3D.new()
	pot_n.position = Vector3(2.35, 0, -6.4)
	add_child(pot_n)
	plant_node = Node3D.new()
	pot_n.add_child(plant_node)
	if model(pot_n, "res://assets/props/tente.glb") != null:
		# tente de culture modélisée (doublure argentée, LED, pot textile), ouverte vers la pièce ; le plant est un modèle
		model(plant_node, "res://assets/props/plant.glb", Vector3(0, 0.43, 0), 0.4)
		var grow := OmniLight3D.new()
		grow.position = Vector3(0, 1.5, 0)
		grow.light_color = Color(1.0, 0.45, 0.85)
		grow.light_energy = 0.3
		grow.omni_range = 1.1
		pot_n.add_child(grow)
	else:
		_old_tent(pot_n)
	spots["pot"] = {"point": Vector3(2.35, 0.8, -6.4), "dot": 0.9}
	var keys := Inventory.model("cles")
	keys.position = Vector3(0.3, 0.82, -6.2)
	keys.rotation.x = PI / 2.0
	add_child(keys)
	pickups["cles_table"] = {"node": keys, "item": "cles", "qty": 1, "name": "Clés du studio", "offset": Vector3(0, 0.0, 0)}
	# lampe d'architecte (modèle) : sa lumière
	omni(Vector3(1.25, 1.05, -6.35), Color(1.0, 0.8, 0.5), 0.5, 3.0)
	# armoire (modèle) : collision, et on y range ses affaires (face avant tournée vers la pièce)
	solid_box(Vector3(2.6, 1.0, -3.2), Vector3(0.6, 2.0, 1.2))
	spots["armoire"] = {"point": Vector3(2.3, 1.2, -3.2), "dot": 0.85}
	# suspension en papier (modèle) : sa lumière
	omni(Vector3(0, 2.5, -4.0), Color(1.0, 0.85, 0.6), 1.0, 7.0)


func _old_tent(pot_n: Node3D) -> void:
	cyl(pot_n, Vector3(0, 0.25, 0), 0.32, 0.5, Color(0.5, 0.3, 0.2))
	cyl(pot_n, Vector3(0, 0.5, 0), 0.3, 0.04, Color(0.18, 0.12, 0.08), 0.0, Vector3.ZERO, 1.0, 0.95)
	for i in range(5):
		var ang := TAU * float(i) / 5.0
		ball(plant_node, Vector3(cos(ang) * 0.12, 0.8 + (i % 2) * 0.12, sin(ang) * 0.12), 0.17, Color(0.2, 0.55, 0.3), 0.25)
	ball(plant_node, Vector3(0, 1.05, 0), 0.2, Color(0.3, 0.75, 0.4), 0.5)
	var tent := Color(0.1, 0.11, 0.1)
	box(pot_n, Vector3(0, 0.9, 0.5), Vector3(1.0, 1.8, 0.04), tent, false)
	box(pot_n, Vector3(0, 0.9, -0.5), Vector3(1.0, 1.8, 0.04), tent, false)
	box(pot_n, Vector3(0.5, 0.9, 0), Vector3(0.04, 1.8, 1.0), tent, false)
	box(pot_n, Vector3(0, 1.82, 0), Vector3(1.04, 0.04, 1.04), tent, false)
	box(pot_n, Vector3(-0.5, 0.9, 0.38), Vector3(0.04, 1.8, 0.24), tent, false)
	box(pot_n, Vector3(0, 1.74, 0), Vector3(0.7, 0.05, 0.7), Color(0.85, 0.3, 0.75), false, 1.2)


func art_prop(name: String, pos: Vector3, yaw := 0.0, roles := {}, solid_size := Vector3.ZERO, sway := 0.0, vis_end := 80.0) -> Node3D:
	# Mobilier urbain cartoon (assets/art/rue_*.glb) : matériaux de la palette, collision basse optionnelle (boîte centrée sur le pied).
	var n := model(self, "res://assets/art/rue_%s.glb" % name, pos, yaw, vis_end)
	if n == null:
		return null
	Art.toonify(n, roles, false, 0.012, sway)
	if solid_size != Vector3.ZERO:
		solid_box(pos + Vector3(0.0, solid_size.y * 0.5, 0.0), solid_size)
	return n


func _lamp(x: float, z: float) -> void:
	if art_mode:
		# lampadaire cartoon : bras vers +X (comme l'ancien), lumière chaude, flaque au sol
		art_prop("lampadaire", Vector3(x, 0.0, z), PI / 2.0, {"Mobilier": "mobilier"})
		omni(Vector3(x + 0.5, 3.8, z), SODIUM, 1.6, 9.0)
		cyl(self, Vector3(x + 0.5, 0.045, z), 2.4, 0.004, SODIUM, 0.5, Vector3.ZERO, 0.1)
		return
	cyl(self, Vector3(x, 0.15, z), 0.14, 0.3, Color(0.1, 0.1, 0.12))
	cyl(self, Vector3(x, 2.0, z), 0.05, 4.0, Color(0.1, 0.1, 0.12), 0.0, Vector3.ZERO, 1.0, 0.4)
	box(self, Vector3(x, 4.05, z), Vector3(0.7, 0.07, 0.07), Color(0.1, 0.1, 0.12), false)
	ball(self, Vector3(x + 0.25, 3.95, z), 0.18, SODIUM, 2.4)
	ball(self, Vector3(x + 0.25, 3.95, z), 0.55, SODIUM, 0.3, 0.1)       # halo
	omni(Vector3(x + 0.25, 3.8, z), SODIUM, 1.6, 9.0)
	cyl(self, Vector3(x + 0.25, 0.045, z), 2.4, 0.004, SODIUM, 0.5, Vector3.ZERO, 0.1)   # flaque de lumière


func _street_props() -> void:
	_lamp(-17.0, 1.9)
	_lamp(-6.0, 1.9)
	_lamp(5.0, 7.6)
	_street_props_rest()
	# voiture garée (le long du trottoir sud) : même modèle que celle du joueur, repeinte
	var car := Vector3(-5.0, 0.0, 5.7)
	if vehicle(self, "res://assets/props/voiture.glb", car, 0.0, Color(0.42, 0.06, 0.07)) != null:
		solid_box(car + Vector3(0, 0.55, 0), Vector3(4.0, 0.7, 1.7))
		return
	box(self, car + Vector3(0, 0.55, 0), Vector3(4.0, 0.7, 1.7), Color(0.45, 0.12, 0.14))
	var cab := box(self, car + Vector3(-0.2, 1.15, 0), Vector3(2.0, 0.6, 1.5), Color(0.38, 0.1, 0.12), false)
	cab.material_override = _mat(Color(0.38, 0.1, 0.12), 0.0, 1.0, 0.3)
	box(self, car + Vector3(-0.2, 1.15, 0), Vector3(1.9, 0.45, 1.52), Color(0.5, 0.72, 0.85), false, 0.1, 0.5)
	for wx in [-1.2, 1.2]:
		for wz in [-0.85, 0.85]:
			cyl(self, car + Vector3(wx, 0.3, wz), 0.3, 0.2, Color(0.05, 0.05, 0.06), 0.0, Vector3(PI / 2.0, 0, 0))
			cyl(self, car + Vector3(wx, 0.3, wz * 1.06), 0.16, 0.2, Color(0.6, 0.6, 0.64), 0.0, Vector3(PI / 2.0, 0, 0), 1.0, 0.3)
	for hz in [-0.6, 0.6]:
		box(self, car + Vector3(2.0, 0.65, hz), Vector3(0.05, 0.16, 0.3), Color(1.0, 0.95, 0.8), false, 1.2)
		box(self, car + Vector3(-2.0, 0.65, hz), Vector3(0.05, 0.14, 0.3), Color(1.0, 0.15, 0.1), false, 1.0)


func _street_props_rest() -> void:
	# poubelle, pots de fleurs, bornes
	if art_mode:
		art_prop("poubelle", Vector3(2.4, 0.0, 0.4), 0.0, {"Mobilier": "mobilier"})
		for bx in [-9.0, -2.5, 8.0, 15.0]:
			art_prop("borne", Vector3(bx, 0.0, 2.3), 0.0, {"Mobilier": "mobilier"})
		for px in [-2.2, 2.2]:
			art_prop("pot_fleurs", Vector3(px, 0.0, -0.45), 0.0, {}, Vector3(0.6, 0.9, 0.6))
		art_prop("boite_lettres", Vector3(-14.4, 0.0, -0.62), 0.0, {}, Vector3(0.5, 1.1, 0.45))
		art_prop("panneau", Vector3(-12.0, 0.0, 2.35), PI, {}, Vector3(0.12, 2.5, 0.12))
		art_prop("buisson", Vector3(10.5, 0.0, 8.3), 0.7, {}, Vector3(1.4, 0.8, 1.4), 0.3)
		art_prop("haie", Vector3(-9.0, 0.0, 8.35), 0.0, {}, Vector3(2.0, 1.1, 0.7), 0.2)
		# arbres d'alignement sur le trottoir sud et bacs fleuris devant les façades nord
		for tx in [-12.5, 14.0]:
			art_prop("arbre_b", Vector3(tx, 0.0, 6.95), tx * 0.9, {}, Vector3(0.4, 3.0, 0.4), 0.3)
		for bx in [-9.5, 7.0]:
			art_prop("bac_fleurs", Vector3(bx, 0.0, -0.55), 0.0, {}, Vector3(1.2, 0.5, 0.4))
		return
	cyl(self, Vector3(2.4, 0.45, 0.4), 0.3, 0.9, Color(0.2, 0.4, 0.25))
	cyl(self, Vector3(2.4, 0.92, 0.4), 0.32, 0.06, Color(0.15, 0.3, 0.2))
	for bx in [-9.0, -2.5, 8.0, 15.0]:
		cyl(self, Vector3(bx, 0.45, 2.3), 0.07, 0.9, Color(0.18, 0.18, 0.2), 0.0, Vector3.ZERO, 1.0, 0.4)
		cyl(self, Vector3(bx, 0.7, 2.3), 0.075, 0.08, Color(1.0, 0.8, 0.2), 0.6)
	for px in [-2.2, 2.2]:
		cyl(self, Vector3(px, 0.3, -0.45), 0.25, 0.6, Color(0.55, 0.3, 0.2))
		ball(self, Vector3(px, 0.75, -0.45), 0.3, Color(0.2, 0.5, 0.26))
		ball(self, Vector3(px + 0.1, 0.95, -0.4), 0.17, Color(0.85, 0.35, 0.45))


func _laverie() -> void:
	add_poi("laverie", "gares", "Laverie Ker Écume", "Laverie automatique · Maryse, la gérante, tient la centrale", "shop", Vector3(15.0, 0, 8.85), Rect2(5.8, 9.2, 10.9, 7.55))
	var teal := Color(0.2, 0.52, 0.54)
	var lav := surf(1, teal, 1.0, 0.8, 0.3)
	var inside := model(self, "res://assets/props/laverie.glb", Vector3.ZERO, 0.0, 60.0)
	if inside == null:
		box(self, Vector3(11.25, 3.25, 13.0), Vector3(11.5, 6.5, 8.0), Color.WHITE, true, 0.0, 1.0, lav)
	else:
		# Bâtiment creusé : la salle (x 5,8-16,7, z 9,25-16,75, plafond 3,1 m) se voit par la vitrine et la porte vitrée.
		inside.name = "LaverieInterieur"
		# coque décalée de 2 cm au-delà des murs du modèle : deux faces au même endroit scintillent en rayures (z-fighting)
		box(self, Vector3(11.25, 4.81, 13.0), Vector3(11.5, 3.38, 8.0), Color.WHITE, true, 0.0, 1.0, lav)        # étages
		box(self, Vector3(11.25, 1.55, 16.92), Vector3(11.5, 3.1, 0.3), Color.WHITE, true, 0.0, 1.0, lav)         # fond
		box(self, Vector3(5.63, 1.55, 13.0), Vector3(0.3, 3.1, 8.0), Color.WHITE, true, 0.0, 1.0, lav)           # côtés
		box(self, Vector3(16.87, 1.55, 13.0), Vector3(0.3, 3.1, 8.0), Color.WHITE, true, 0.0, 1.0, lav)
		var fz := 9.12
		for seg in [[6.1, 1.2, 0.0, 3.1], [14.025, 0.65, 0.0, 3.1], [16.325, 1.35, 0.0, 3.1], [10.2, 7.0, 0.0, 0.7],
				[10.2, 7.0, 2.45, 3.1], [15.0, 1.3, 2.3, 3.1]]:
			box(self, Vector3(seg[0], (seg[2] + seg[3]) * 0.5, fz), Vector3(seg[1], seg[3] - seg[2], 0.22), Color.WHITE, true, 0.0, 1.0, lav)
		solid_box(Vector3(10.2, 1.575, 9.1), Vector3(7.0, 1.75, 0.06))        # vitrine
		_laverie_inside(inside)
		omni(Vector3(9.0, 2.6, 12.5), Color(0.92, 0.97, 1.0), 1.3, 9.0).set_meta("day", true)
		contact_shadow(self, Vector2(5.6, 1.1), Vector3(9.15, 0.02, 16.33), 0.5)      # rangée de lave-linge
		contact_shadow(self, Vector2(1.1, 2.3), Vector3(16.3, 0.02, 13.9), 0.5)       # séchoirs
		contact_shadow(self, Vector2(2.8, 1.2), Vector3(10.9, 0.02, 13.0), 0.35)      # table de pliage
		omni(Vector3(14.0, 2.6, 13.5), Color(0.92, 0.97, 1.0), 1.0, 8.0).set_meta("day", true)
	box(self, Vector3(11.25, 0.35, 8.94), Vector3(11.6, 0.7, 0.14), Color(0.16, 0.2, 0.24), false)
	box(self, Vector3(11.25, 6.5, 8.9), Vector3(11.6, 0.2, 0.3), Color(0.85, 0.88, 0.88), false)
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(8.8, 1.8, 11.9)
	roof.mesh = pm
	roof.material_override = surf(4, Color(0.2, 0.23, 0.29), 1.0, 0.45, 0.0)
	roof.position = Vector3(11.25, 7.4, 13.0)
	roof.rotation.y = PI / 2.0
	add_child(roof)
	# grande vitrine éclairée, cadre blanc (ancienne vitrine peinte, sans intérieur)
	var fr := Color(0.9, 0.92, 0.92)
	if inside == null:
		_old_laverie_front(fr)
	_laverie_rest(teal, fr)


func _laverie_inside(inside: Node3D) -> void:
	# Laverie visitable : la vitre d'origine (vitrine + porte d'un seul tenant) est remplacée par une vitrine
	# et un battant ouvert ; le mobilier reçoit ses collisions ; Maryse, la gérante, tient la centrale de paiement.
	for c in inside.find_children("Verre_vitrine", "MeshInstance3D", true, false):
		(c as MeshInstance3D).visible = false
	var g := box(self, Vector3(10.2, 1.575, 9.094), Vector3(7.0, 1.75, 0.03), Color.WHITE, false, 0.0, 1.0, glass_material(0.1))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var leaf := box(self, Vector3(14.38, 1.15, 9.78), Vector3(0.04, 2.25, 1.25), Color.WHITE, false, 0.0, 1.0, glass_material(0.12))
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF          # battant ouvert vers l'intérieur, contre le muret
	box(self, Vector3(14.38, 2.29, 9.78), Vector3(0.06, 0.05, 1.25), Color(0.75, 0.77, 0.8), false)
	box(self, Vector3(14.38, 0.03, 9.78), Vector3(0.06, 0.05, 1.25), Color(0.75, 0.77, 0.8), false)
	# collisions du mobilier (le modèle n'en a pas)
	solid_box(Vector3(8.68, 0.55, 16.32), Vector3(5.0, 1.1, 0.8))      # lave-linge du fond
	solid_box(Vector3(16.3, 0.95, 13.9), Vector3(1.0, 1.9, 2.3))       # séchoirs
	solid_box(Vector3(10.9, 0.45, 13.0), Vector3(2.8, 0.9, 1.2))       # table de pliage
	solid_box(Vector3(16.45, 0.85, 10.2), Vector3(0.45, 1.7, 0.65))     # centrale de paiement
	# Maryse, gérante, près de la centrale ; on lui parle, on paie une machine à la centrale
	var m := Node3D.new()
	m.position = Vector3(15.3, 0.0, 11.6)
	m.rotation.y = PI * 0.75
	add_child(m)
	attach_person_model(m, "crowd_3", "")
	solid_box(Vector3(15.3, 0.9, 11.6), Vector3(0.5, 1.8, 0.5))
	spots["laverie_gerante"] = {"point": Vector3(15.3, 1.55, 11.6), "dot": 0.85}
	spots["laverie_centrale"] = {"point": Vector3(16.2, 1.25, 10.2), "dot": 0.85}
	spots["laverie_machine"] = {"point": Vector3(7.61, 0.75, 15.9), "dot": 0.85}


func _old_laverie_front(fr: Color) -> void:
	box(self, Vector3(10.2, 1.4, 8.99), Vector3(7.0, 2.1, 0.06), fr, false)
	box(self, Vector3(10.2, 1.4, 8.96), Vector3(6.6, 1.8, 0.06), Color(1.0, 0.92, 0.7), false, 1.2)
	for i in range(5):
		var mx := 7.8 + i * 1.25
		box(self, Vector3(mx, 1.0, 8.92), Vector3(1.0, 1.3, 0.1), Color(0.92, 0.94, 0.96), false)
		cyl(self, Vector3(mx, 1.15, 8.85), 0.38, 0.06, Color(0.3, 0.65, 0.85), 0.7, Vector3(PI / 2.0, 0, 0))
		cyl(self, Vector3(mx, 1.15, 8.82), 0.26, 0.06, Color(0.9, 0.95, 1.0), 0.5, Vector3(PI / 2.0, 0, 0))
		box(self, Vector3(mx, 1.6, 8.9), Vector3(0.8, 0.08, 0.04), Color(0.3, 0.3, 0.35), false)
	for mx2 in [8.45, 9.7, 10.95, 12.2]:
		box(self, Vector3(mx2, 1.4, 8.94), Vector3(0.05, 1.8, 0.05), fr, false)   # montants de vitrine
	# porte vitrée
	box(self, Vector3(15.0, 1.15, 8.99), Vector3(1.6, 2.4, 0.06), fr, false)
	box(self, Vector3(15.0, 1.15, 8.95), Vector3(1.3, 2.2, 0.06), Color(0.95, 0.88, 0.65), false, 1.0)
	box(self, Vector3(14.5, 1.15, 8.88), Vector3(0.06, 0.7, 0.06), Color(0.8, 0.8, 0.85), false)


func _laverie_rest(teal: Color, fr: Color) -> void:
	# enseigne
	box(self, Vector3(10.2, 3.55, 8.88), Vector3(7.2, 1.3, 0.25), Color(0.06, 0.1, 0.22), false, 0.35)
	var sign_tex := load_tex("res://assets/textures/enseigne_ker_ecume.jpg")
	if sign_tex != null:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(7.0, 1.145)
		q.mesh = qm
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = sign_tex
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material_override = sm
		q.position = Vector3(10.2, 3.55, 8.74)
		q.rotation.y = PI
		add_child(q)
	else:
		text3d(self, "KER ÉCUME", Vector3(10.2, 3.75, 8.72), 0.011, Color(1.0, 0.8, 0.3), true)
		text3d(self, "LAVERIE  7J/7", Vector3(10.2, 3.2, 8.72), 0.0055, Color(0.6, 0.95, 0.95), true, 6)
	omni(Vector3(10.2, 3.5, 8.0), Color(1.0, 0.85, 0.5), 0.6, 5.0)
	# auvent rayé
	add_rain_shelter(Rect2(6.7, 7.9, 6.8, 1.1), 2.35)
	for i in range(11):
		var ax := 7.0 + i * 0.62
		var c := Color(0.95, 0.95, 0.95) if i % 2 == 0 else teal.lightened(0.15)
		var aw := box(self, Vector3(ax, 2.55, 8.45), Vector3(0.62, 0.05, 1.1), c, false)
		aw.rotation.x = -0.3
	# bulles de savon sur la façade
	ball(self, Vector3(6.3, 3.4, 8.8), 0.35, Color(0.6, 0.9, 1.0), 0.4, 0.55)
	ball(self, Vector3(6.0, 2.7, 8.8), 0.22, Color(0.6, 0.9, 1.0), 0.4, 0.55)
	ball(self, Vector3(6.6, 2.4, 8.8), 0.16, Color(0.6, 0.9, 1.0), 0.4, 0.55)
	# drapeau perpendiculaire (visible de loin)
	box(self, Vector3(5.6, 3.0, 8.4), Vector3(0.15, 1.6, 0.9), Color(0.1, 0.4, 0.8), false, 0.9)
	text3d(self, "LAVERIE", Vector3(5.6, 3.0, 8.4), 0.004, Color(1, 1, 1), false, 4).rotation.y = PI / 2.0
	text3d(self, "LAVERIE", Vector3(5.6, 3.0, 8.4), 0.004, Color(1, 1, 1), false, 4).rotation.y = -PI / 2.0
	# enseigne « OUVERT »
	box(self, Vector3(14.4, 2.0, 8.9), Vector3(0.9, 0.34, 0.05), Color(1.0, 0.3, 0.2), false, 1.6)
	text3d(self, "OUVERT", Vector3(14.4, 2.0, 8.86), 0.0028, Color(1, 0.95, 0.9), true, 2)
	# banc, pots, lueur de la vitrine sur le trottoir
	if art_mode:
		art_prop("banc", Vector3(12.8, 0.0, 8.15), 0.0, {"Mobilier": "mobilier"})
	elif model(self, "res://assets/props/banc.glb", Vector3(12.8, 0.0, 8.15), 0.0, 60.0) == null:
		box(self, Vector3(12.8, 0.5, 8.0), Vector3(1.6, 0.1, 0.4), Color(0.4, 0.28, 0.15), false)
		box(self, Vector3(12.2, 0.25, 8.0), Vector3(0.08, 0.5, 0.35), Color(0.15, 0.15, 0.17), false)
		box(self, Vector3(13.4, 0.25, 8.0), Vector3(0.08, 0.5, 0.35), Color(0.15, 0.15, 0.17), false)
	solid_box(Vector3(12.8, 0.45, 8.15), Vector3(1.7, 0.9, 0.5))             # banc : on ne le traverse plus
	for px in [6.8, 15.9]:
		if art_mode:
			art_prop("pot_fleurs", Vector3(px, 0.0, 8.3))
		else:
			cyl(self, Vector3(px, 0.3, 8.3), 0.25, 0.6, Color(0.5, 0.28, 0.2))
			ball(self, Vector3(px, 0.75, 8.3), 0.3, Color(0.2, 0.52, 0.28))
		solid_box(Vector3(px, 0.5, 8.3), Vector3(0.55, 1.0, 0.55))             # pot et arbuste
	box(self, Vector3(10.2, 0.045, 7.7), Vector3(6.6, 0.004, 2.0), Color(1.0, 0.88, 0.6), false, 0.5, 0.14)
	omni(Vector3(10.2, 2.2, 7.6), Color(1.0, 0.92, 0.75), 1.2, 7.0)


func _bus_stop() -> void:
	var cx := -14.0
	var z := 0.9
	add_rain_shelter(Rect2(cx - 1.7, z - 0.8, 3.4, 1.6), 2.4)        # sous le toit de l'abribus
	var dark := Color(0.15, 0.17, 0.2)
	if model(self, "res://assets/props/abribus.glb", Vector3(cx, 0, z), PI, 70.0) != null:
		solid_box(Vector3(cx, 1.2, z - 0.7), Vector3(3.3, 2.4, 0.06))      # dos vitré
		solid_box(Vector3(cx, 0.45, z - 0.4), Vector3(2.3, 0.9, 0.45))     # banc de l'abribus
		omni(Vector3(cx + 1.2, 2.2, z + 0.5), Color(0.75, 0.95, 1.0), 0.9, 6.0)
		_bus_totem()
		return
	box(self, Vector3(cx, 2.45, z), Vector3(3.4, 0.1, 1.6), dark, false)
	box(self, Vector3(cx, 2.52, z), Vector3(3.5, 0.05, 1.7), Color(0.3, 0.55, 0.5), false)
	for sx in [-1.6, 1.6]:
		for sz in [-0.7, 0.7]:
			box(self, Vector3(cx + sx, 1.2, z + sz), Vector3(0.08, 2.4, 0.08), dark, false)
	box(self, Vector3(cx, 1.3, z - 0.72), Vector3(3.2, 1.8, 0.04), Color(0.5, 0.75, 0.85), false, 0.15, 0.35)
	box(self, Vector3(cx, 0.5, z - 0.4), Vector3(2.2, 0.08, 0.4), Color(0.4, 0.28, 0.15), false)
	box(self, Vector3(cx - 0.9, 0.25, z - 0.4), Vector3(0.06, 0.5, 0.35), dark, false)
	box(self, Vector3(cx + 0.9, 0.25, z - 0.4), Vector3(0.06, 0.5, 0.35), dark, false)
	box(self, Vector3(cx + 1.55, 1.3, z), Vector3(0.05, 1.6, 1.0), Color(0.7, 0.95, 1.0), false, 1.0)  # panneau lumineux
	box(self, Vector3(cx - 0.4, 1.3, z - 0.68), Vector3(0.7, 0.9, 0.03), Color(0.95, 0.9, 0.85), false, 0.3)   # horaires
	omni(Vector3(cx + 1.2, 2.2, z + 0.5), Color(0.75, 0.95, 1.0), 0.9, 6.0)
	_bus_totem()


func _bus_totem() -> void:
	# totem jaune « ARRÊT »
	cyl(self, Vector3(-10.3, 1.6, 1.9), 0.04, 3.2, Color(0.55, 0.55, 0.58), 0.0, Vector3.ZERO, 1.0, 0.4)
	box(self, Vector3(-10.3, 2.8, 1.9), Vector3(0.8, 1.0, 0.08), Color(1.0, 0.8, 0.1), false, 0.7)
	for side in [-1.0, 1.0]:
		var back: bool = side < 0.0
		text3d(self, "ARRÊT", Vector3(-10.3, 3.15, 1.9 + side * 0.05), 0.0045, Color(0.05, 0.05, 0.05), back, 0)
		text3d(self, "GARES", Vector3(-10.3, 2.85, 1.9 + side * 0.05), 0.0035, Color(0.05, 0.05, 0.05), back, 0)
		text3d(self, "STAR", Vector3(-10.3, 2.45, 1.9 + side * 0.05), 0.004, Color(0.05, 0.05, 0.05), back, 0)


var _weapons := {}
var anim_players := {}          # clé -> AnimationPlayer (personnages nommés)
var talking := {}
var motions: Array = []         # NpcMotion de tous les personnages animés
var motion_of := {}             # clé -> NpcMotion (personnages nommés)
var _anims: Array = []          # repli sans bibliothèque d'animations : {"node", "ap", "key", "last", "state"}


func attach_person_model(n: Node3D, kind: String, key := "") -> bool:
	# Modèle humain squelette (glb) à la place du corps en formes simples. Le modèle regarde -Z comme les autres PNJ.
	var path := "res://assets/characters/%s.glb" % kind
	var cartoon := art_mode and ResourceLoader.exists("res://assets/art/art_%s.glb" % kind)
	if cartoon:
		path = "res://assets/art/art_%s.glb" % kind          # même squelette que l'ancien modèle : animations et regards inchangés
	if not ResourceLoader.exists(path):
		return false
	var ps := load(path) as PackedScene
	if ps == null:
		return false
	var m := ps.instantiate() as Node3D
	m.name = "Modele"
	if cartoon:
		Art.toonify_character(m)
	m.rotation.y = PI
	n.add_child(m)
	var light := kind.begins_with("crowd_") and key == ""
	if light:
		for c in m.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).visibility_range_end = 55.0
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		for an in ap.get_animation_list():
			ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
		if NpcMotion.library() != null:
			var mot := NpcMotion.new()
			mot.name = "Motion"
			n.add_child(mot)
			mot.setup(n, m, ap, key, light, ["police_m", "police_f", "malo", "loic"].has(kind))
			motions.append(mot)
			if key != "":
				motion_of[key] = mot
		elif ap.has_animation("Idle"):
			ap.play("Idle")
			ap.seek(randf() * 3.0, true)
			_anims.append({"node": n, "ap": ap, "key": key, "last": n.position, "state": "Idle"})
		if key != "":
			anim_players[key] = ap
	return true


func _add_model(n: Node3D, path: String, key: String) -> bool:
	return attach_person_model(n, path.get_file().get_basename(), key)


func update_npc_anims(delta: float, player_pos := Vector3.ZERO) -> void:
	# Mouvement et animations de tous les personnages (voir NpcMotion). Les personnages loin ou cachés sont mis en pause.
	if delta <= 0.0:
		return
	for m in motions:
		if not is_instance_valid(m) or not is_instance_valid(m.actor):
			continue
		var n: Node3D = m.actor
		if ko.has(m.key):
			continue                     # au sol, inconscient : pas d'animation
		var far: float = n.global_position.distance_to(player_pos)
		var on: bool = n.is_visible_in_tree() and far < (38.0 if m.light else 60.0)
		if on != m.is_processing_enabled_tick:
			m.set_tick_enabled(on)
		if not on:
			continue
		if m.key != "":
			m.talking = bool(talking.get(m.key, false))
		m.tick(delta, player_pos)
	# repli (bibliothèque absente) : attente, marche si déplacement, conversation
	for e in _anims:
		var n2: Node3D = e["node"]
		if not is_instance_valid(n2) or not n2.is_visible_in_tree():
			continue
		var ap: AnimationPlayer = e["ap"]
		var last: Vector3 = e["last"]
		var speed := Vector2(n2.position.x - last.x, n2.position.z - last.z).length() / delta
		e["last"] = n2.position
		var want := "Idle"
		if speed > 0.4:
			want = "Walk"
		elif e["key"] != "" and bool(talking.get(e["key"], false)):
			want = "Talk"
		if want != e["state"] and ap.has_animation(want):
			e["state"] = want
			ap.play(want, 0.25)


func _make_npc(key: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var skin := Color(0.86, 0.68, 0.56)
	var tag := ""
	var kind: String = {"laverie": "loic", "arret": "inconnu"}.get(key, NPC_MODELS.get(key, key))
	var has_model := attach_person_model(n, kind, key)
	if has_model:
		tag = {"laverie": "Loïc", "arret": "Inconnu", "malo": "Malo"}.get(key, str(NPC_NAMES.get(key, key)))
	if has_model:
		pass
	elif key == "laverie":
		tag = "Loïc"
		var coat := Color(0.95, 0.78, 0.12)
		var navy := Color(0.08, 0.12, 0.3)
		cyl(n, Vector3(-0.12, 0.4, 0), 0.12, 0.8, Color(0.12, 0.14, 0.28))
		cyl(n, Vector3(0.12, 0.4, 0), 0.12, 0.8, Color(0.12, 0.14, 0.28))
		box(n, Vector3(-0.12, 0.05, -0.05), Vector3(0.2, 0.1, 0.34), Color(0.1, 0.1, 0.1), false)
		box(n, Vector3(0.12, 0.05, -0.05), Vector3(0.2, 0.1, 0.34), Color(0.1, 0.1, 0.1), false)
		capsule(n, Vector3(0, 1.15, 0), 0.29, 1.0, coat)
		cyl(n, Vector3(0, 1.62, 0), 0.24, 0.12, coat)
		capsule(n, Vector3(-0.37, 1.1, 0), 0.08, 0.75, coat)
		capsule(n, Vector3(0.37, 1.1, 0), 0.08, 0.75, coat)
		ball(n, Vector3(-0.37, 0.72, 0), 0.07, skin)
		ball(n, Vector3(0.37, 0.72, 0), 0.07, skin)
		ball(n, Vector3(0, 1.75, 0), 0.17, skin)
		box(n, Vector3(0, 1.68, -0.15), Vector3(0.18, 0.07, 0.04), Color(0.55, 0.5, 0.48), false)
		cyl(n, Vector3(0, 1.9, 0), 0.19, 0.07, navy)
		box(n, Vector3(0, 1.86, -0.2), Vector3(0.3, 0.03, 0.18), navy, false)
		box(n, Vector3(0.2, 0.9, 0.3), Vector3(0.3, 0.4, 0.12), Color(0.3, 0.45, 0.3), false)
	elif key == "arret":
		tag = "Inconnu"
		var parka := Color(0.18, 0.19, 0.22)
		cyl(n, Vector3(-0.12, 0.4, 0), 0.12, 0.8, Color(0.1, 0.1, 0.12))
		cyl(n, Vector3(0.12, 0.4, 0), 0.12, 0.8, Color(0.1, 0.1, 0.12))
		box(n, Vector3(-0.12, 0.05, -0.05), Vector3(0.2, 0.1, 0.34), Color(0.07, 0.07, 0.08), false)
		box(n, Vector3(0.12, 0.05, -0.05), Vector3(0.2, 0.1, 0.34), Color(0.07, 0.07, 0.08), false)
		capsule(n, Vector3(0, 1.15, 0), 0.31, 1.15, parka)
		capsule(n, Vector3(-0.38, 1.1, 0), 0.08, 0.75, parka)
		capsule(n, Vector3(0.38, 1.1, 0), 0.08, 0.75, parka)
		ball(n, Vector3(0, 1.76, 0.02), 0.23, parka)
		ball(n, Vector3(0, 1.72, -0.12), 0.13, Color(0.7, 0.55, 0.45))
		box(n, Vector3(0, 1.74, -0.24), Vector3(0.24, 0.05, 0.03), Color(0.02, 0.02, 0.03), false)
		box(n, Vector3(0, 1.4, -0.28), Vector3(0.3, 0.06, 0.04), Color(0.4, 0.45, 0.5), false)
	if not has_model and not ["laverie", "arret", "malo"].has(key):
		tag = str(NPC_NAMES.get(key, key))
		var tint: Color = NPC_TINTS.get(key, Color(0.5, 0.5, 0.6))
		cyl(n, Vector3(-0.12, 0.4, 0), 0.12, 0.8, Color(0.16, 0.17, 0.24))
		cyl(n, Vector3(0.12, 0.4, 0), 0.12, 0.8, Color(0.16, 0.17, 0.24))
		capsule(n, Vector3(0, 1.15, 0), 0.28, 1.0, tint)
		capsule(n, Vector3(-0.36, 1.1, 0), 0.08, 0.75, tint)
		capsule(n, Vector3(0.36, 1.1, 0), 0.08, 0.75, tint)
		ball(n, Vector3(0, 1.75, 0), 0.17, skin)
		box(n, Vector3(0, 1.9, 0), Vector3(0.34, 0.08, 0.32), tint.darkened(0.4), false)
	if key == "malo" and not has_model:
		tag = "Malo"
		var jacket := Color(0.32, 0.34, 0.3)
		cyl(n, Vector3(-0.12, 0.4, 0), 0.12, 0.8, Color(0.18, 0.18, 0.2))
		cyl(n, Vector3(0.12, 0.4, 0), 0.12, 0.8, Color(0.18, 0.18, 0.2))
		box(n, Vector3(-0.12, 0.05, -0.05), Vector3(0.2, 0.1, 0.34), Color(0.12, 0.1, 0.08), false)
		box(n, Vector3(0.12, 0.05, -0.05), Vector3(0.2, 0.1, 0.34), Color(0.12, 0.1, 0.08), false)
		capsule(n, Vector3(0, 1.15, 0), 0.28, 1.0, jacket)
		capsule(n, Vector3(-0.36, 1.1, 0), 0.08, 0.75, jacket)
		capsule(n, Vector3(0.36, 1.1, 0), 0.08, 0.75, jacket)
		ball(n, Vector3(0, 1.75, 0), 0.17, skin)
		cyl(n, Vector3(0, 1.5, 0), 0.2, 0.14, Color(0.2, 0.62, 0.3))                 # écharpe verte reconnaissable
		box(n, Vector3(0.12, 1.28, -0.28), Vector3(0.1, 0.4, 0.05), Color(0.2, 0.62, 0.3), false)
		box(n, Vector3(0, 1.88, 0), Vector3(0.36, 0.06, 0.34), Color(0.12, 0.12, 0.14), false)
		box(n, Vector3(0.34, 1.02, -0.2), Vector3(0.2, 0.28, 0.04), Color(0.9, 0.85, 0.7), false)   # carnet
	var l := text3d(n, tag, Vector3(0, 2.3, 0), 0.0028, Color(1, 1, 1), false, 8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	npc_tag[key] = l
	var kn := Node3D.new()
	kn.position = Vector3(0.4, 0.78, -0.3)
	kn.visible = false
	n.add_child(kn)
	box(kn, Vector3(0, 0, -0.12), Vector3(0.025, 0.045, 0.28), Color(0.86, 0.88, 0.92), false)
	box(kn, Vector3(0, 0, 0.06), Vector3(0.04, 0.055, 0.1), Color(0.2, 0.12, 0.08), false)
	npc_knife[key] = kn
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 0.35
	shp.height = 1.8
	cs.shape = shp
	cs.position.y = 0.9
	body.add_child(cs)
	n.add_child(body)
	# marqueur de vente (affiché quand l'offre est acceptée)
	var mk := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.22, 0.22)
	mk.mesh = bm
	mk.material_override = _mat(Color(1.0, 0.9, 0.2), 2.0)
	mk.rotation_degrees = Vector3(45, 0, 45)
	mk.position = Vector3(0, 2.7, 0)
	mk.visible = false
	n.add_child(mk)
	markers[key] = mk
	return n
