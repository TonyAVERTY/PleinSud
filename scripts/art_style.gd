extends RefCounted
# Direction artistique cartoon de Plein Sud : palette, matériaux partagés, passage des modèles importés au rendu
# cartoon, profils de lumière (jour, soir, nuit). Voir docs/DIRECTION_ARTISTIQUE.md.
# Tout ce qui est ici fonctionne en GL Compatibility (pas de SSAO, SSR ni éclairage global).

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
const SOL := preload("res://shaders/sol_toon.gdshader")

# ---------------------------------------------------------------- palette
# Façades : pastels chauds, jamais blancs purs. Détails (volets, menuiseries) : tons profonds. Rue : gris chauds.
const PALETTE := {
	# façades
	"creme": Color("#F1E1C0"), "peche": Color("#EDB48A"), "moutarde": Color("#E6B94E"), "terracotta": Color("#D77A52"),
	"sauge": Color("#A3BE9A"), "ciel": Color("#93BCD9"), "rose_poudre": Color("#E5A9A7"), "ivoire": Color("#EFE8DA"),
	"brique": Color("#B9604A"), "pierre": Color("#C9BFAE"),
	# menuiseries, volets
	"sarcelle": Color("#2F7F86"), "marine": Color("#2D4170"), "bordeaux": Color("#8C3140"), "sapin": Color("#3D6B50"),
	"anthracite": Color("#2E2F38"), "blanc_casse": Color("#F6F2EA"), "bois_clair": Color("#C99A63"), "bois_fonce": Color("#6B4630"),
	# toits
	"ardoise": Color("#4B5B75"), "tuile": Color("#BB5A3C"), "zinc": Color("#8A97A6"),
	# rue
	"bitume": Color("#6C6B73"), "trottoir": Color("#C0B9AB"), "bordure": Color("#9F998C"), "marquage": Color("#F3F0E6"),
	"mobilier": Color("#2F4B40"), "metal_noir": Color("#26272D"), "metal_clair": Color("#A9B3BD"),
	# végétation
	"feuille": Color("#5FA55B"), "feuille_sombre": Color("#3F8049"), "feuille_claire": Color("#93C766"), "tronc": Color("#7A5237"),
	"fleur_rose": Color("#E86C95"), "fleur_jaune": Color("#F4C93A"), "fleur_rouge": Color("#D8433A"), "terre": Color("#7B5B45"),
	# peaux et cheveux
	"peau_1": Color("#F6D3B3"), "peau_2": Color("#E9B88F"), "peau_3": Color("#C98F63"), "peau_4": Color("#9A6540"), "peau_5": Color("#6E4730"),
	"cheveux_noir": Color("#26211F"), "cheveux_chatain": Color("#6A4128"), "cheveux_blond": Color("#D9B35F"), "cheveux_roux": Color("#B5502B"),
	"cheveux_gris": Color("#B9BAC0"),
	# lumières
	"lumiere_chaude": Color("#FFD38A"), "verre": Color("#BFE3F2"),
	"interieur_allume": Color("#FFC27A"), "interieur_eteint": Color("#3A3F55"),
}

# rôle d'un matériau d'un modèle importé -> couleur de la palette (les modèles de la bibliothèque portent ces noms)
const ROLE_DEFAULTS := {
	"Mur": "creme", "Volet": "sarcelle", "Cadre": "blanc_casse", "Toit": "ardoise", "Metal": "metal_noir", "Bois": "bois_clair",
	"Pierre": "pierre", "Sol": "trottoir", "Enseigne": "marine", "Terre": "terracotta", "Feuille": "feuille", "Fleur": "fleur_rose",
}

# ---------------------------------------------------------------- profils de lumière
# soleil (couleur, énergie, inclinaison), ambiance, ciel (zénith, horizon), brume (couleur, densité), exposition
const PROFILES := {
	"jour": {
		"sun_color": Color("#FFE8C2"), "sun_energy": 0.95, "sun_rot": Vector3(-48, 32, 0),
		"ambient": Color("#C9D6EA"), "ambient_energy": 0.58,
		"sky_top": Color("#5BA6DF"), "sky_horizon": Color("#D5EAF5"), "ground": Color("#B6C4C8"),
		"fog": Color("#D6E6F0"), "fog_density": 0.0022, "exposure": 0.92, "white": 6.0, "stars": false,
	},
	"soir": {
		"sun_color": Color("#FFB070"), "sun_energy": 0.85, "sun_rot": Vector3(-14, 62, 0),
		"ambient": Color("#B9A8CC"), "ambient_energy": 0.55,
		"sky_top": Color("#4A6FB5"), "sky_horizon": Color("#F5B58A"), "ground": Color("#8C7F8F"),
		"fog": Color("#E7BC9E"), "fog_density": 0.006, "exposure": 1.0, "white": 6.0, "stars": false,
	},
	"nuit": {
		"sun_color": Color("#7F95E0"), "sun_energy": 0.2, "sun_rot": Vector3(-58, 30, 0),
		"ambient": Color("#5A6AA8"), "ambient_energy": 0.3,
		"sky_top": Color("#0F1A3C"), "sky_horizon": Color("#2E4373"), "ground": Color("#1B2444"),
		"fog": Color("#2B3A66"), "fog_density": 0.008, "exposure": 1.05, "white": 5.0, "stars": true,
	},
}

static var _cache := {}
static var glow_mats: Array = []          # matériaux de fenêtres allumées (« Interieur ») : l'intensité suit l'heure
static var lamp_lights: Array = []        # lumières des lampadaires : éteintes de jour


static func color(id: String) -> Color:
	return PALETTE.get(id, Color.MAGENTA)


# ---------------------------------------------------------------- matériaux
static func toon(c: Color, opts := {}) -> ShaderMaterial:
	# Matériau cartoon partagé : même couleur et mêmes réglages = même ressource (moins d'appels de rendu).
	var key := "toon|%s|%s" % [c.to_html(true), JSON.stringify(opts)]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", c)
	for k in opts:
		if k == "outline":
			continue
		m.set_shader_parameter(k, opts[k])
	if bool(opts.get("outline", false)):
		m.next_pass = outline_material(float(opts.get("outline_width", 0.012)))
	m.resource_name = "toon_" + c.to_html(false)
	_cache[key] = m
	return m


static func ground(c: Color, kind := 0, tile := Vector2(0.9, 0.45), joint_dark := 0.16) -> ShaderMaterial:
	# Sol cartoon partagé : kind 0 dalles décalées, 1 bitume, 2 grandes dalles.
	var key := "sol|%s|%d|%s|%.2f" % [c.to_html(false), kind, str(tile), joint_dark]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = SOL
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("joint_dark", joint_dark)
	_cache[key] = m
	return m


static func outline_material(width := 0.012, c := Color("#1F1A29")) -> ShaderMaterial:
	var key := "outline|%.4f|%s" % [width, c.to_html(false)]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = OUTLINE
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("outline_color", c)
	_cache[key] = m
	return m


static func glass(alpha := 0.28) -> StandardMaterial3D:
	var key := "glass|%.2f" % alpha
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(PALETTE["verre"], alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m


static func glow(c: Color, energy := 1.6) -> ShaderMaterial:
	return toon(c, {"emission_color": c, "emission_energy": energy})


# ---------------------------------------------------------------- passage d'un modèle importé au rendu cartoon
static func toonify(root: Node, roles := {}, outline := false, outline_width := 0.012, sway := 0.0, extra := {}, outline_skip := []) -> void:
	# Remplace chaque matériau du modèle par le matériau cartoon de même couleur. `roles` : nom de matériau
	# (ou préfixe) -> id de palette ou Color. Le verre reste transparent ; les surfaces émissives restent lumineuses.
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var nm := src.resource_name if src != null else ""
			if nm.begins_with("Verre") or nm.begins_with("Vitre"):
				mi.set_surface_override_material(i, glass())
				continue
			var c := Color(0.8, 0.8, 0.8)
			var tex: Texture2D = null
			var em := Color.BLACK
			var em_e := 0.0
			if src is StandardMaterial3D:
				var sm := src as StandardMaterial3D
				c = sm.albedo_color
				tex = sm.albedo_texture
				if sm.emission_enabled:
					em = sm.emission
					em_e = sm.emission_energy_multiplier
			var chosen: Variant = null
			for rk in roles:
				if nm == rk or nm.begins_with(str(rk)):
					chosen = roles[rk]
					break
			if chosen == null:
				for rk2 in ROLE_DEFAULTS:
					if nm == rk2 or nm.begins_with(rk2):
						chosen = ROLE_DEFAULTS[rk2]
						break
			if chosen != null:
				c = color(str(chosen)) if chosen is String else (chosen as Color)
				tex = null
			var o := extra.duplicate()
			if tex != null:
				o["use_tex"] = true
				o["albedo_tex"] = tex
			if em_e > 0.0:
				o["emission_color"] = em
				o["emission_energy"] = em_e
			if sway > 0.0 and nm.begins_with("Feuille"):
				o["sway"] = sway
			var skip := false
			for sk in outline_skip:
				if nm.begins_with(str(sk)):
					skip = true
			if outline and em_e <= 0.0 and not skip:
				o["outline"] = true
				o["outline_width"] = outline_width
			var made := toon(c, o)
			if nm.begins_with("Interieur") and not glow_mats.has(made):
				glow_mats.append(made)
			mi.set_surface_override_material(i, made)


static func toonify_character(root: Node) -> void:
	# Personnages : contour fin sur le corps et les vêtements (pas sur les yeux, la bouche ni les lunettes), ombre claire
	# pour que le visage ne soit jamais sombre.
	toonify(root, {}, true, 0.007, 0.0, {"shade_tint": Color(0.82, 0.74, 0.86), "light_edge": 0.38, "softness": 0.24, "rim_strength": 0.22},
		["OeilBlanc", "Iris", "Pupille", "Reflet", "Levres", "Lunettes", "Sourcil"])


# ---------------------------------------------------------------- lumière
static func make_environment(profile := "jour") -> Dictionary:
	# Crée environnement, ciel et soleil prêts à l'emploi : {env, sun, sky}.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_curve = 0.3
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sky_affect = 0.2
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.0
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 1.6
	sun.light_angular_distance = 1.2
	var out := {"env": env, "sun": sun, "sky": sky_mat}
	apply_profile(out, profile)
	return out


static func apply_profile(parts: Dictionary, profile: String) -> void:
	var p: Dictionary = PROFILES.get(profile, PROFILES["jour"])
	var env: Environment = parts["env"]
	var sun: DirectionalLight3D = parts["sun"]
	var sky: ProceduralSkyMaterial = parts["sky"]
	sun.light_color = p["sun_color"]
	sun.light_energy = p["sun_energy"]
	sun.rotation_degrees = p["sun_rot"]
	env.ambient_light_color = p["ambient"]
	env.ambient_light_energy = p["ambient_energy"]
	env.fog_light_color = p["fog"]
	env.fog_density = p["fog_density"]
	env.tonemap_exposure = p["exposure"]
	env.tonemap_white = p["white"]
	sky.sky_top_color = p["sky_top"]
	sky.sky_horizon_color = p["sky_horizon"]
	sky.ground_horizon_color = p["sky_horizon"]
	sky.ground_bottom_color = p["ground"]
	# fenêtres allumées et lampadaires selon l'heure
	var wg: float = {"jour": 0.12, "soir": 0.9, "nuit": 1.6}.get(profile, 0.12)
	for gm in glow_mats:
		(gm as ShaderMaterial).set_shader_parameter("emission_energy", wg)
	var le: float = {"jour": 0.0, "soir": 0.5, "nuit": 0.9}.get(profile, 0.0)
	for l in lamp_lights:
		if is_instance_valid(l):
			(l as OmniLight3D).light_energy = le
