extends Node3D
# Scène de démonstration de la direction artistique cartoon (lot 1) : une portion de la rue de Gares avec des bâtiments
# modulaires, du mobilier urbain, de la végétation, une voiture et trois personnages. Indépendante du jeu.
#   godot --path . scenes/demo_art.tscn                        (libre : touches 1 jour, 2 soir, 3 nuit ; flèches : caméra)
#   godot --path . scenes/demo_art.tscn -- --shots-dir=DIR     (prend les vues de référence en jour, soir et nuit, puis quitte)
#   godot --headless --path . scenes/demo_art.tscn -- --demo-check   (vérifie que tout se construit)

const Art := preload("res://scripts/art_style.gd")
const FAC := "res://assets/art/fac_%s.glb"
const RUE := "res://assets/art/rue_%s.glb"
const PERSO := "res://assets/art/%s.glb"

# couleurs des bâtiments : (mur, volets, cadre)
const STYLES := {
	"studio": {"Mur": "creme", "Volet": "sarcelle", "Cadre": "blanc_casse", "Toit": "ardoise"},
	"voisin": {"Mur": "peche", "Volet": "marine", "Cadre": "blanc_casse", "Toit": "tuile"},
	"gare": {"Mur": "ciel", "Volet": "bordeaux", "Cadre": "blanc_casse", "Toit": "ardoise"},
	"laverie": {"Mur": "sauge", "Volet": "sapin", "Cadre": "blanc_casse", "Toit": "ardoise"},
	"pharmacie": {"Mur": "rose_poudre", "Volet": "sapin", "Cadre": "blanc_casse", "Toit": "zinc"},
}

var parts: Dictionary
var cam: Camera3D
var profile := "jour"
var built := 0           # nombre de modèles instanciés (vérification)
var cam_views: Dictionary = {}


func _ready() -> void:
	build()
	var args := OS.get_cmdline_user_args()
	if args.has("--demo-check"):
		_check()
		return
	var dir := ""
	for a in args:
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	if dir != "":
		_shoot.call_deferred(dir)
	else:
		set_profile("jour")


# ------------------------------------------------------------------ construction
func place(path: String, pos: Vector3, yaw := 0.0, roles := {}, outline := false, sway := 0.0, scale := 1.0) -> Node3D:
	# les personnages (dossier PERSO) reçoivent le traitement dédié : contour sur le corps, visage éclairé
	var ps := load(path) as PackedScene
	if ps == null:
		push_warning("modèle absent : " + path)
		return null
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	add_child(n)
	if path.begins_with("res://assets/art/art_"):
		Art.toonify_character(n)
	else:
		Art.toonify(n, roles, outline, 0.012, sway)
	built += 1
	return n


func flat(pos: Vector3, size: Vector3, color: Color, opts := {}, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Art.toon(color, opts)
	mi.position = pos
	add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func label(text: String, pos: Vector3, size: float, color: Color, yaw := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = yaw
	l.pixel_size = size
	l.modulate = color
	l.outline_size = 0
	l.font = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	l.font_size = 96
	l.double_sided = false
	add_child(l)
	return l


func building(x0: float, plane_z: float, yaw: float, cols: Array, style: String, rdc: Array, floors: Array, roof: Array, sign := "") -> void:
	# cols : nombre de modules (3 m) ; rdc/floors/roof : noms de modules par colonne. yaw 0 : façade vers +Z, PI : vers -Z.
	var roles: Dictionary = STYLES[style]
	var n := cols.size()
	var dir := 1.0 if yaw == 0.0 else -1.0
	var heights := [0.0]
	for i in n:
		var x := x0 + (i + 0.5) * 3.0 * dir
		var p := Vector3(x, 0.0, plane_z)
		place(FAC % rdc[i], p, yaw, roles)
		var y := 3.4
		for f in floors:
			place(FAC % str(f[i]), Vector3(x, y, plane_z), yaw, roles)
			y += 3.1
		place(FAC % "corniche", Vector3(x, y, plane_z), yaw, roles)
		place(FAC % str(roof[i]), Vector3(x, y + 0.4, plane_z), yaw, roles)
	var height := 3.4 + 3.1 * floors.size()
	var w := 3.0 * n
	var cx := x0 + w * 0.5 * dir
	var wall := Art.color(str(roles["Mur"]))
	# volume plein derrière la façade (côtés et arrière) et pignons
	flat(Vector3(cx, height * 0.5, plane_z - dir * 3.3), Vector3(w, height, 6.0), wall, {}, true)
	for k in [0, 1]:
		var gx := x0 + (w if k == 1 else 0.0) * dir
		var pr := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(6.4, 2.2, 0.14)
		pr.mesh = pm
		pr.material_override = Art.toon(wall)
		pr.position = Vector3(gx, height + 0.4 + 1.1, plane_z - dir * 2.8)
		pr.rotation.y = PI / 2.0
		add_child(pr)
	if sign != "":
		label(sign, Vector3(x0 + 1.5 * dir, 2.97, plane_z + dir * 0.16), 0.0042, Art.color("blanc_casse"), 0.0 if yaw == 0.0 else PI)


func build() -> void:
	parts = Art.make_environment("jour")
	var we := WorldEnvironment.new()
	we.environment = parts["env"]
	add_child(we)
	add_child(parts["sun"])
	cam = Camera3D.new()
	cam.fov = 75.0
	cam.current = true
	add_child(cam)
	_ground()
	# ---- côté nord (façades vers la rue, plan z = 0)
	building(-24.0, 0.0, 0.0, [0, 1, 2, 3], "gare",
		["rdc_fenetre", "rdc_fenetre", "rdc_vitrine", "rdc_fenetre"],
		[["etage_fenetre_pot", "etage_fenetre", "etage_balcon", "etage_fenetre"], ["etage_fenetre", "etage_fenetre_nu", "etage_fenetre", "etage_balcon"], ["etage_fenetre", "etage_fenetre", "etage_fenetre_pot", "etage_fenetre"]],
		["toit", "toit_lucarne", "toit", "toit_cheminee"], "BOULANGERIE")
	building(-12.0, 0.0, 0.0, [0, 1, 2, 3], "studio",
		["rdc_fenetre", "rdc_porte", "rdc_fenetre", "rdc_fenetre"],
		[["etage_fenetre", "etage_balcon", "etage_fenetre_pot", "etage_fenetre"], ["etage_fenetre_pot", "etage_fenetre", "etage_balcon", "etage_fenetre_nu"]],
		["toit_lucarne", "toit", "toit_cheminee", "toit"])
	building(0.0, 0.0, 0.0, [0, 1, 2], "voisin",
		["rdc_vitrine", "rdc_fenetre", "rdc_porte"],
		[["etage_fenetre", "etage_fenetre_pot", "etage_fenetre"], ["etage_balcon", "etage_fenetre", "etage_fenetre_nu"], ["etage_fenetre", "etage_fenetre", "etage_fenetre_pot"]],
		["toit", "toit_cheminee", "toit_lucarne"], "PHARMACIE")
	building(9.0, 0.0, 0.0, [0, 1, 2, 3], "pharmacie",
		["rdc_fenetre", "rdc_fenetre", "rdc_porte", "rdc_fenetre"],
		[["etage_fenetre", "etage_fenetre_pot", "etage_fenetre", "etage_balcon"], ["etage_fenetre_nu", "etage_fenetre", "etage_fenetre_pot", "etage_fenetre"]],
		["toit", "toit_lucarne", "toit", "toit_cheminee"])
	# ---- côté sud (façades vers -Z, plan z = 8.6) : la laverie Ker Écume
	building(9.0, 8.6, PI, [0, 1, 2, 3], "laverie",
		["rdc_vitrine", "rdc_vitrine", "rdc_porte", "rdc_fenetre"],
		[["etage_fenetre", "etage_fenetre_pot", "etage_fenetre", "etage_balcon"], ["etage_balcon", "etage_fenetre", "etage_fenetre_nu", "etage_fenetre_pot"]],
		["toit", "toit_cheminee", "toit", "toit_lucarne"], "KER ÉCUME · LAVERIE")
	building(-12.0, 8.6, PI, [0, 1, 2, 3], "voisin",
		["rdc_fenetre", "rdc_fenetre", "rdc_porte", "rdc_fenetre"],
		[["etage_fenetre", "etage_balcon", "etage_fenetre", "etage_fenetre_pot"], ["etage_fenetre_pot", "etage_fenetre", "etage_fenetre_nu", "etage_fenetre"]],
		["toit", "toit_cheminee", "toit_lucarne", "toit"])
	building(-3.0, 8.6, PI, [0, 1, 2], "gare",
		["rdc_fenetre", "rdc_porte", "rdc_fenetre"],
		[["etage_fenetre", "etage_balcon", "etage_fenetre"], ["etage_fenetre_pot", "etage_fenetre", "etage_fenetre_nu"], ["etage_fenetre", "etage_fenetre", "etage_balcon"]],
		["toit_lucarne", "toit", "toit"])
	# ---- mobilier et végétation
	_props()
	_cast()
	_views()


func _ground() -> void:
	var road := Art.toon(Art.color("bitume"), {"use_tex": true, "albedo_tex": load("res://assets/textures/sols/asphalte_albedo.jpg"), "tex_scale": Vector2(20, 2), "roughness_hint": 1.0})
	var pave := Art.toon(Art.color("trottoir"), {"use_tex": true, "albedo_tex": load("res://assets/textures/sols/pave_albedo.jpg"), "tex_scale": Vector2(30, 1.2)})
	var far := Art.toon(Art.color("pierre").darkened(0.12))
	var strips := [[Vector3(0, -0.06, 4.5), Vector2(80, 4.0), road], [Vector3(0, -0.04, 1.25), Vector2(80, 2.5), pave], [Vector3(0, -0.04, 7.55), Vector2(80, 2.1), pave]]
	for s in strips:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = s[1]
		mi.mesh = pm
		mi.material_override = s[2]
		mi.position = s[0]
		add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(120, 0.2, 40)
	cs.shape = sh
	sb.position = Vector3(0, -0.1, 4.0)
	sb.add_child(cs)
	add_child(sb)
	flat(Vector3(0, -0.1, -8.0), Vector3(120, 0.12, 12), far.albedo_color if false else Art.color("pierre"))
	# bordures et passage piéton
	for z in [2.5, 6.5]:
		flat(Vector3(0, 0.04, z + (-0.07 if z < 3 else 0.07)), Vector3(80, 0.14, 0.14), Art.color("bordure"))
	for i in 8:
		flat(Vector3(-1.4 + i * 0.4, -0.035, 4.5), Vector3(0.24, 0.005, 3.6), Art.color("marquage"))
	for x in [-10.0, 8.0, 16.0]:
		flat(Vector3(x, -0.035, 4.5), Vector3(1.4, 0.005, 0.1), Art.color("marquage"))
	# au fond de la rue : le bâtiment de la gare, simple masse colorée et son enseigne
	flat(Vector3(0, 6.0, -1.0 + 0.0), Vector3(0.1, 0.1, 0.1), Color.WHITE) if false else null
	var end := flat(Vector3(-32.0, 5.5, 4.5), Vector3(8.0, 11.0, 16.0), Art.color("ciel").lightened(0.1), {}, true)
	label("GARE DE RENNES", Vector3(-27.88, 7.2, 4.5), 0.012, Art.color("blanc_casse"), -PI / 2.0)


func _lamp(pos: Vector3, yaw := 0.0) -> void:
	var n := place(RUE % "lampadaire", pos, yaw, {"Mobilier": "mobilier"})
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3.95, 0.5).rotated(Vector3.UP, yaw) + pos
	l.light_color = Art.color("lumiere_chaude")
	l.omni_range = 7.0
	l.light_energy = 0.0
	add_child(l)
	Art.lamp_lights.append(l)


func _props() -> void:
	Art.lamp_lights.clear()
	for x in [-16.0, -5.0, 6.0, 17.0]:
		_lamp(Vector3(x, 0.0, 2.15), 0.0)
	for x in [-12.0, 1.0, 14.0]:
		_lamp(Vector3(x, 0.0, 6.85), PI)
	place(RUE % "banc", Vector3(-8.2, 0.0, 1.7), 0.0)
	place(RUE % "banc", Vector3(11.2, 0.0, 7.55), PI)
	place(RUE % "poubelle", Vector3(-3.0, 0.0, 1.95))
	place(RUE % "poubelle", Vector3(6.6, 0.0, 7.4))
	for x in [-10.0, -6.0, 1.0, 4.5, 12.0]:
		place(RUE % "borne", Vector3(x, 0.0, 2.35))
	place(RUE % "boite_lettres", Vector3(3.2, 0.0, 1.95), 0.0)
	place(RUE % "panneau", Vector3(-2.0, 0.0, 7.0), PI)
	for x in [-1.2, 1.2]:
		place(RUE % "pot_fleurs", Vector3(x - 7.5, 0.0, 0.55), 0.0, {}, false, 0.0, 1.0)
	place(RUE % "pot_fleurs", Vector3(-4.2, 0.0, 0.5))
	place(RUE % "pot_fleurs", Vector3(1.2, 0.0, 0.5))
	# arbres : alignement de platanes côté sud, arbres ronds, buissons, haie
	for x in [-14.0, -8.0, -2.0, 4.0]:
		place(RUE % "arbre_a", Vector3(x, 0.0, 7.0), x * 1.7, {}, false, 1.0, 0.95)
	place(RUE % "arbre_b", Vector3(13.5, 0.0, 1.6), 0.0, {}, false, 1.0)
	place(RUE % "arbre_b", Vector3(-17.0, 0.0, 1.6), 1.0, {}, false, 1.0)
	for p in [Vector3(-9.0, 0.0, 0.5), Vector3(7.0, 0.0, 0.5), Vector3(15.5, 0.0, 0.6)]:
		place(RUE % "buisson", p, p.x, {}, false, 1.0)
	place(RUE % "haie", Vector3(-12.9, 0.0, 0.5), 0.0, {}, false, 1.0)
	# la voiture garée : le modèle actuel du jeu passé au rendu cartoon (modèle cartoon dédié au lot 4)
	var car := place("res://assets/props/voiture.glb", Vector3(-6.5, 0.0, 5.75), 0.0, {"Peinture": Color("#D8433A")}, true, 0.0, 1.0)
	if car != null:
		car.rotation.y = PI


func _anim(n: Node, which: String) -> void:
	var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		return
	for an in ap.get_animation_list():
		ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	if ap.has_animation(which):
		ap.play(which)
		ap.seek(randf() * 1.5, true)


func _cast() -> void:
	# Malo (écharpe verte, lunettes) au bord du trottoir, une passante qui marche, un homme qui attend
	var malo := place(PERSO % "art_malo", Vector3(1.9, 0.0, 1.5), PI)
	malo.rotation.y = -0.55
	_anim(malo, "Talk")
	var fem := place(PERSO % "art_passante", Vector3(-3.6, 0.0, 1.4), PI)
	fem.rotation.y = -PI / 2.0 + PI
	_anim(fem, "Walk")
	var man := place(PERSO % "art_passant", Vector3(0.6, 0.0, 1.8), PI)
	man.rotation.y = 0.35
	_anim(man, "Idle")


func _views() -> void:
	# vues de référence : (position de l'œil, point regardé)
	cam_views = {
		"rue": [Vector3(-22.0, 1.65, 2.2), Vector3(2.0, 2.0, 3.8)],
		"facade": [Vector3(-1.0, 1.65, 6.4), Vector3(-2.0, 3.2, 0.0)],
		"malo": [Vector3(0.9, 1.65, 3.1), Vector3(1.9, 1.62, 1.5)],
		"carrefour": [Vector3(14.0, 1.65, 3.0), Vector3(-6.0, 2.2, 4.6)],
		"vue_haute": [Vector3(8.0, 17.0, 26.0), Vector3(0.0, 3.0, 2.0)],
	}


func look(view: String) -> void:
	var v: Array = cam_views[view]
	cam.global_position = v[0]
	cam.look_at(v[1], Vector3.UP)


func set_profile(p: String) -> void:
	profile = p
	Art.apply_profile(parts, p)


# ------------------------------------------------------------------ prises de vue et contrôle
func _shoot(dir: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var only := []
	var profs := ["jour", "soir", "nuit"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.get_slice("=", 1).split(",")
		if a.begins_with("--profiles="):
			profs = a.get_slice("=", 1).split(",")
	for p in profs:
		set_profile(p)
		for view in cam_views:
			if not only.is_empty() and not only.has(view):
				continue
			look(view)
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/demo_%s_%s.png" % [dir, p, view])
	print("== résultat demo_art : OK (prises de vue)")
	get_tree().quit()


func _check() -> void:
	await get_tree().process_frame
	var meshes := find_children("*", "MeshInstance3D", true, false).size()
	var lights := Art.lamp_lights.size()
	var ok := built > 60 and meshes > 200 and lights == 7 and cam_views.size() == 5
	for p in ["jour", "soir", "nuit"]:
		set_profile(p)
	print("  modèles : %d, maillages : %d, lampadaires : %d" % [built, meshes, lights])
	print("== résultat demo_art : %s" % ("OK" if ok else "ECHEC"))
	get_tree().quit(0 if ok else 1)
