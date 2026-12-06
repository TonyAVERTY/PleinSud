extends Node
const Art := preload("res://scripts/art_style.gd")
# Goûter sa weed : chaque variété a ses effets (image, son, déplacement, comportement), un bonus et un revers.
# Les yeux de celui qui a fumé deviennent rouges (le joueur comme les clients qui fument sur place).

const SECONDS := 90.0               # durée d'un effet, en secondes réelles (1 à 2 minutes)

# id de variété ("" = weed nature) -> profil
const PROFILES := {
	"": {"name": "Weed nature", "tint": Color(1.0, 0.93, 0.78), "wave": 0.004, "speed": 0.95, "jump": 1.0, "pitch": 0.92, "sway": 0.01,
		"bonus": "calme", "revers": "fringale",
		"bonus_txt": "Calme : la police te fouille moins.", "revers_txt": "Fringale : il te faut grignoter quelque chose.",
		"thoughts": ["Et si les pigeons étaient des drones… mais en plus mignons ?", "Le mot « laverie » est super beau, en fait. Laverie.", "Une crêpe. Non. Deux crêpes.", "Tu viens de comprendre le sens de la vie. Tu l'as oublié."]},
	"comete": {"name": "Purple Haze", "tint": Color(0.88, 0.72, 1.0), "wave": 0.009, "speed": 1.0, "jump": 1.8, "pitch": 1.35, "sway": 0.02,
		"bonus": "endurance", "revers": "parano",
		"bonus_txt": "Endurance : tu sprintes sans t'essouffler, et tu sautes très haut.", "revers_txt": "Parano : la police te repère de plus loin.",
		"thoughts": ["Les étoiles te suivent. Elles t'aiment bien.", "Tu sautes. Tu voles presque. Presque.", "Ce lampadaire te regarde. Il sait.", "Tout est violet. C'est normal ? C'est normal."]},
	"mouette": {"name": "Blue Dream", "tint": Color(0.72, 0.86, 1.0), "wave": 0.006, "speed": 0.82, "jump": 1.2, "pitch": 0.85, "sway": 0.015,
		"bonus": "charisme", "revers": "lent",
		"bonus_txt": "Charisme : tes clients paient 15 % de plus.", "revers_txt": "Tout au ralenti : tu marches lentement.",
		"thoughts": ["Une mouette vient de te dire bonjour. Tu lui as répondu.", "Les nuages ont une forme de chaise. Pour Yanis.", "Tu flottes. Le trottoir est un nuage.", "Et si tu ouvrais une crêperie ? Avec des mouettes."]},
	"orage": {"name": "Sour Diesel", "tint": Color(1.0, 1.0, 0.72), "wave": 0.003, "speed": 1.3, "jump": 1.3, "pitch": 1.18, "sway": 0.0, "shake": 0.012,
		"bonus": "vitesse", "revers": "parano",
		"bonus_txt": "Vitesse : tu cours beaucoup plus vite.", "revers_txt": "Parano : la police te repère de plus loin.",
		"thoughts": ["Tu as de l'électricité dans les doigts. Littéralement.", "Vite. Vite ! Pourquoi vite ? Aucune idée. VITE.", "Ce pigeon te suit depuis trois rues.", "Tu pourrais courir jusqu'à Montpellier. Là, maintenant."]},
	"phare": {"name": "Northern Lights", "tint": Color(0.76, 1.0, 0.86), "wave": 0.011, "speed": 0.78, "jump": 1.0, "pitch": 0.8, "sway": 0.03,
		"bonus": "discret", "revers": "fringale",
		"bonus_txt": "Discret : la police te repère de moins loin.", "revers_txt": "Fringale : il te faut grignoter quelque chose.",
		"thoughts": ["Une aurore boréale. À Rennes. Sous la pluie.", "Tu brilles un peu dans le noir. C'est joli.", "Un croissant. Un croissant serait parfait, là.", "Tout va bien. Tout va TRÈS bien."]},
}
const SNACK_PRICE := 4

var game: Node
var active := ""                    # variété en cours ("" nature) ; vide si `remaining` vaut 0
var remaining := 0.0
var munchies := false               # fringale : passer manger quelque chose
var _thought_t := 0.0
var _thought_i := 0
var last_thought := ""
var _t := 0.0
var _overlay: ColorRect
var _mat: ShaderMaterial
var _red := {}                      # nœud -> secondes restantes de yeux rouges
var _eye_mats := {}                 # MeshInstance3D -> matériau d'origine


func setup(g: Node) -> void:
	game = g
	var layer := CanvasLayer.new()
	layer.layer = -1                # sous le HUD, au-dessus de la scène
	add_child(layer)
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float wave = 0.0;
uniform vec3 tint = vec3(1.0);
void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 18.0 + TIME * 1.9) * wave * amount;
	uv.y += cos(uv.x * 14.0 + TIME * 1.4) * wave * amount;
	vec3 c = texture(screen, uv).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(g), c, 1.0 + 0.7 * amount);
	c *= mix(vec3(1.0), tint, amount);
	COLOR = vec4(c, 1.0);
}"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_overlay.material = _mat
	_overlay.visible = false
	layer.add_child(_overlay)


func profile() -> Dictionary:
	return PROFILES.get(active, PROFILES[""]) if remaining > 0.0 else {}


func is_high() -> bool:
	return remaining > 0.0


func has_bonus(b: String) -> bool:
	return is_high() and str(profile()["bonus"]) == b


func has_revers(r: String) -> bool:
	return is_high() and str(profile()["revers"]) == r


static func strain_of(ings: Array) -> String:
	# un croisement prend les effets de sa première variété
	return str(ings[0]) if not ings.is_empty() and PROFILES.has(str(ings[0])) else ""


func start(strain: String, ings: Array = []) -> void:
	# ings : variétés du lot (un croisement active les effets visuels des deux)
	active = strain
	remaining = SECONDS
	_thought_t = 4.0
	if str(PROFILES[strain]["revers"]) == "fringale":
		munchies = true
	set_red_eyes(game.player, true, SECONDS)
	var fxs: Array = ings.duplicate() if not ings.is_empty() else ([strain] if strain != "" else [])
	for i in fxs:
		game.camp.add_fx(str(i), game.camp.abs_time(game.day, game.minutes) + SECONDS)     # étoiles, mouette, éclairs, lueur
	_apply()


func stop() -> void:
	remaining = 0.0
	active = ""
	_apply()


func eat_snack() -> bool:
	if not munchies:
		return false
	munchies = false
	return true


func _apply() -> void:
	var p := profile()
	var on := not p.is_empty()
	game.player.speed_mult = float(p.get("speed", 1.0)) if on else 1.0
	game.player.jump_mult = float(p.get("jump", 1.0)) if on else 1.0
	game.voice_pitch = float(p.get("pitch", 1.0)) if on else 1.0
	if GameSettings.music_player != null:
		GameSettings.music_player.pitch_scale = clampf(float(p.get("pitch", 1.0)), 0.8, 1.3) if on else 1.0
	_overlay.visible = on
	if on:
		_mat.set_shader_parameter("tint", Vector3(p["tint"].r, p["tint"].g, p["tint"].b))
		_mat.set_shader_parameter("wave", float(p["wave"]))
	else:
		game.player.cam.h_offset = 0.0
		game.player.cam.v_offset = 0.0


func _process(delta: float) -> void:
	for n in _red.keys():
		_red[n] = float(_red[n]) - delta
		if float(_red[n]) <= 0.0 or not is_instance_valid(n):
			set_red_eyes(n, false)
	if remaining <= 0.0:
		return
	_t += delta
	remaining -= delta
	var p := profile()
	# montée puis descente douces
	var a := clampf(minf((SECONDS - remaining) / 6.0, remaining / 10.0), 0.0, 1.0)
	_mat.set_shader_parameter("amount", a)
	var sway := float(p.get("sway", 0.0)) * a
	var shake := float(p.get("shake", 0.0)) * a
	game.player.cam.h_offset = sin(_t * 0.9) * sway * 6.0 + (randf() - 0.5) * shake * 4.0
	game.player.cam.v_offset = sin(_t * 0.6) * sway * 3.0 + (randf() - 0.5) * shake * 4.0
	if has_bonus("endurance"):
		game.player.stamina = maxf(game.player.stamina, 0.95)
	_thought_t -= delta
	if _thought_t <= 0.0 and not game.dialog_open:
		_thought_t = 18.0
		var th: Array = p["thoughts"]
		last_thought = str(th[_thought_i % th.size()])
		game.ui.toast("(%s)" % th[_thought_i % th.size()] + ("\nFringale : grignote quelque chose (boulangerie, épicerie, café)." if munchies else ""), 6.0)
		_thought_i += 1
	if remaining <= 0.0:
		game.ui.toast("L'effet retombe. Tu redeviens toi-même. À peu près.", 4.0)
		stop()


func set_red_eyes(n: Node, on: bool, secs := SECONDS) -> int:
	# Teinte rouge sur les yeux d'un personnage : maillage « low-poly » (anciens modèles) ou surface « OeilBlanc » du corps cartoon ;
	# retourne le nombre d'yeux touchés.
	if n == null or not is_instance_valid(n):
		_red.erase(n)
		return 0
	var count := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if str(mi.name).ends_with("low-poly"):
			if on:
				if not _eye_mats.has(m):
					_eye_mats[m] = m.material_override
					var src: Material = m.get_active_material(0)
					var red := (src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()) as StandardMaterial3D
					red.albedo_color = Color(1.0, 0.32, 0.3)
					m.material_override = red
			elif _eye_mats.has(m):
				m.material_override = _eye_mats[m]
				_eye_mats.erase(m)
			count += 1
			continue
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var sm := m.mesh.surface_get_material(i)
			if sm == null or not sm.resource_name.begins_with("OeilBlanc"):
				continue
			if on:
				if not _eye_mats.has(m):
					_eye_mats[m] = {"surf": i, "old": m.get_surface_override_material(i)}
					m.set_surface_override_material(i, Art.toon(Color(1.0, 0.45, 0.42), {"shade_tint": Color(0.9, 0.7, 0.7)}))
			elif _eye_mats.has(m):
				var rec = _eye_mats[m]
				if rec is Dictionary:
					m.set_surface_override_material(int(rec["surf"]), rec["old"])
				_eye_mats.erase(m)
			count += 1
	if on:
		_red[n] = secs
	else:
		_red.erase(n)
	return count


func has_red_eyes(n: Node) -> bool:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if _eye_mats.has(mi):
			return true
	return false
