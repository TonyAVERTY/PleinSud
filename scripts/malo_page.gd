class_name MaloPage
extends Node
# Moment drôle de la campagne : la page du carnet de Malo emportée par une rafale, sur le parvis de Gares.
#
# Le lendemain de la première rencontre (ou plus tard), en fin de matinée, Malo consulte son carnet ; une rafale
# arrache une page qui virevolte puis glisse sur le trottoir. Le joueur peut la rattraper et la lire, puis la
# rapporter (Malo tente de garder son sérieux, puis éclate de rire). S'il passe son chemin, Malo va la chercher
# lui-même. Plus tard, Malo y fait allusion en une phrase. Une seule fois par partie, enregistré dans la sauvegarde.

const FROM_H := 1.25                       # hauteur de la main de Malo
const LAND := Vector3(12.4, 0.02, 5.9)     # elle retombe devant le banc de la laverie…
const SLIDE := Vector3(11.1, 0.02, 5.3)    # …puis la rafale suivante la fait glisser un peu plus loin
const WAIT_BEFORE_MALO := 24.0             # sans le joueur, Malo va la chercher lui-même au bout de ce délai
const NOTES := "Banc devant la gare : 2/5. Mouillé des deux côtés.\nLaverie : machine n° 4, bruit rassurant. 4/5.\nPigeon du parvis : toujours le même. Suspect.\nPatrouille : passe à 10 h 12, repasse à 10 h 31. Ponctuelle. 3/5."

var game: Node
var page: MeshInstance3D
var phase := ""                            # "" | vol | posee | glisse | malo | finie
var _t := 0.0
var _from := Vector3.ZERO
var _rest_t := 0.0
var log: Array = []                        # ce qui s'est passé (tests)
var _home := Vector3.INF                   # place de Malo quand il part chercher sa page


func setup(g: Node) -> void:
	game = g
	page = MeshInstance3D.new()
	page.name = "PageDuCarnet"
	var q := QuadMesh.new()
	q.size = Vector2(0.15, 0.21)
	page.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _page_texture()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	page.material_override = m
	page.visible = false
	g.world.add_child(page)


func _page_texture() -> ImageTexture:
	# papier ivoire ligné, écriture serrée au stylo bleu (illisible de loin : on la lit en la ramassant)
	var img := Image.create(96, 134, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.96, 0.94, 0.86))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for row in range(8, 130, 9):
		for x in range(4, 92):
			img.set_pixel(x, row, Color(0.62, 0.72, 0.86))
		var x0 := 8
		while x0 < 86 and row < 120:
			var w := rng.randi_range(3, 11)
			for x in range(x0, mini(x0 + w, 88)):
				img.set_pixel(x, row - 2, Color(0.12, 0.16, 0.42))
				if rng.randf() < 0.5:
					img.set_pixel(x, row - 3, Color(0.12, 0.16, 0.42))
			x0 += w + rng.randi_range(2, 4)
	for y in range(134):
		img.set_pixel(10, y, Color(0.85, 0.45, 0.45))          # marge rouge
	return ImageTexture.create_from_image(img)


func state() -> Dictionary:
	return game.camp.malo["page"]


func _malo() -> Node3D:
	return game.world.actor("malo")


func eligible() -> bool:
	var m: Dictionary = game.camp.malo
	var mm := fposmod(game.minutes, 1440.0)
	return phase == "" and str(state()["state"]) == "none" and bool(m["met"]) and int(m.get("met_day", 0)) < game.day \
		and game.zone == "gares" and mm >= 10.5 * 60.0 and mm <= 13.0 * 60.0 and not game.epilogue and not game.busy \
		and not game.dialog_open and not game.npc_ai.has("malo") and _malo() != null \
		and game.player.global_position.distance_to(_malo().global_position) < 22.0


func start() -> void:
	# Malo ouvre son carnet… et une rafale lui arrache une page.
	phase = "vol"
	_t = 0.0
	var mn := _malo()
	_from = mn.global_position + Vector3(-0.25, FROM_H, 0.15)
	page.global_position = _from
	page.visible = true
	game.world.spots["malo_page"] = {"point": _from, "dot": 0.86}
	game._malo_gesture("g_notebook", "notebook")
	GameSettings.play_sfx("vent")
	state()["day"] = game.day
	state()["state"] = "flying"              # commencée : un rechargement ne la rejoue pas (voir Campaign.settle_events)
	log.append("rafale")
	if _near(14.0):
		game.ui.toast("Une rafale traverse le parvis. Malo : « Non… pas celle-là. »", 4.5)
	var mot: NpcMotion = game.world.motion_of.get("malo")
	if mot != null:
		mot.interest = page
		mot.face_interest = true


func _near(d: float) -> bool:
	return game.player.global_position.distance_to(page.global_position) < d


func update(delta: float) -> void:
	if game == null:
		return
	if phase == "":
		if eligible():
			start()
		return
	_t += delta
	match phase:
		"vol":
			# elle monte, virevolte, puis retombe en se balançant (5 s)
			var k := minf(_t / 5.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			var p := _from.lerp(LAND, e)
			p.y = lerpf(_from.y, LAND.y, e) + sin(k * PI) * 1.2 + sin(_t * 7.0) * 0.18 * (1.0 - k)
			page.global_position = p
			page.rotation = Vector3(sin(_t * 5.3) * 1.2, _t * 3.1, cos(_t * 4.1) * 0.9)
			if k >= 1.0:
				phase = "posee"
				_t = 0.0
				page.rotation = Vector3(-PI / 2.0, 0.6, 0.0)
				GameSettings.play_sfx("papier")
				log.append("posée")
		"posee":
			if _t > 7.0 and str(state()["state"]) == "flying":
				phase = "glisse"                   # nouvelle rafale : elle glisse sur le trottoir
				_t = 0.0
				GameSettings.play_sfx("vent")
				log.append("glisse")
		"glisse":
			var k2 := minf(_t / 1.6, 1.0)
			page.global_position = LAND.lerp(SLIDE, k2 * (2.0 - k2))
			page.rotation = Vector3(-PI / 2.0, 0.6 + k2 * 2.2, 0.0)
			if k2 >= 1.0:
				phase = "par_terre"
				_t = 0.0
				GameSettings.play_sfx("papier")
		"par_terre":
			if _t > WAIT_BEFORE_MALO - 8.6:
				_malo_fetches()
		"malo":
			# Malo est allé la ramasser : quand il a fini son geste, la page disparaît dans le carnet
			var ag = game.life.get_agent("malo")
			if ag != null and str(ag.task().get("label", "")) == "revient à sa place" and page.visible:
				page.visible = false
				GameSettings.play_sfx("carnet")
			if ag != null and ag.phase == "act" and str(ag.task().get("label", "")) == "revient à sa place":
				game.life.release("malo")
				_end("ramassee_par_malo")
	if page.visible:
		game.world.spots["malo_page"]["point"] = page.global_position + Vector3(0, 0.05, 0)


func pick_up() -> String:
	# Le joueur rattrape la page et la lit.
	if phase in ["", "malo", "finie"] or not page.visible:
		return ""
	page.visible = false
	game.world.spots.erase("malo_page")
	phase = "en_main"
	state()["state"] = "carried"
	GameSettings.play_sfx("papier")
	log.append("ramassée")
	game.open_dialog("Une page de carnet", "Écriture serrée, au stylo bleu. Tout le quartier y est noté :\n\n" + NOTES,
		[{"label": "La rapporter à Malo.", "do": "close"}, {"label": "La plier dans ta poche.", "do": "close"}])
	return "page"


func carried() -> bool:
	return str(state()["state"]) == "carried"


func give_back() -> void:
	# Rendue à Malo : il tente de garder son sérieux… puis éclate de rire.
	# Boîte de dialogue plutôt qu'une carte plein écran : on voit Malo pendant qu'il tente de garder son sérieux.
	game._attend("malo", 8.0)
	game._malo_gesture("g_notebook", "notebook")
	game.open_dialog("Malo", "Malo reprend la page sans un mot. Il la lisse du plat de la main, la glisse dans le carnet. « Tu n'as rien lu. »",
		[{"label": "« Le banc, il est vraiment mouillé des deux côtés. »", "do": "malo_page_rire"}], false)
	log.append("rendue")
	_end("rapportee")


func laugh() -> void:
	var mot: NpcMotion = game.world.motion_of.get("malo")
	if mot != null:
		mot.shake_head()
	game._attend("malo", 5.0)
	game.ui.toast("Malo se retient une seconde, puis éclate de rire. « Deux sur cinq. C'est généreux. » Il referme son carnet d'un coup sec.", 7.0)
	GameSettings.play_sfx("carnet")


func _malo_fetches() -> void:
	# Personne ne la ramasse : Malo traverse le parvis, la ramasse, revient à sa place.
	var mn := _malo()
	if mn == null:
		_end("perdue")
		return
	phase = "malo"
	var home: Vector3 = mn.global_position
	_home = home
	game.life.adopt("malo", mn, "flaneur", [
		{"to": page.global_position + Vector3(0.45, 0, 0.35), "act": "gesture:ual_pickup", "face": atan2(0.45, 0.35), "dur": 2.2, "label": "ramasse sa page"},
		{"to": home, "act": "gesture:g_notebook", "face": mn.rotation.y, "dur": 2.5, "label": "revient à sa place"}], {"zone": "gares"})
	game.life.set_routine("malo", game.life.get_agent("malo").routine)
	log.append("Malo va la chercher")
	if _near(16.0):
		game.ui.toast("Malo soupire, traverse le parvis et va ramasser sa page lui-même.", 5.0)


func _end(outcome: String) -> void:
	phase = "finie"
	page.visible = false
	game.world.spots.erase("malo_page")
	state()["state"] = "done"
	state()["outcome"] = outcome
	var mot: NpcMotion = game.world.motion_of.get("malo")
	if mot != null:
		mot.interest = null
		mot.face_interest = false
	log.append(outcome)


func end_of_day() -> void:
	# La journée finit avec la page dans la poche : elle est gardée (Malo s'en souviendra).
	if carried():
		_end("gardee")
	elif str(state()["state"]) == "flying":
		_settle()                         # la nuit tombe sur une page encore au vent : Malo l'a ramassée


func _settle() -> void:
	# fin hors champ d'une scène interrompue : Malo a récupéré sa page, il est à sa place et disponible
	if game.life.has("malo") and phase == "malo":
		game.life.release("malo")
		var mn := _malo()
		if mn != null and _home != Vector3.INF:
			mn.global_position = _home
	_end("ramassee_par_malo")


func on_load() -> void:
	# après un rechargement : rien de la scène précédente ne reste à l'écran (l'état vient de la sauvegarde)
	if phase in ["vol", "posee", "glisse", "par_terre", "malo"]:
		if game.life.has("malo") and phase == "malo":
			game.life.release("malo")
		var mot: NpcMotion = game.world.motion_of.get("malo")
		if mot != null:
			mot.interest = null
			mot.face_interest = false
	phase = "finie" if str(state()["state"]) == "done" else ""
	page.visible = false
	game.world.spots.erase("malo_page")


func recall_line() -> String:
	# Une phrase, plus tard, la première fois qu'on lui reparle un autre jour.
	var st := state()
	if str(st["state"]) != "done" or bool(st["recalled"]) or int(st["day"]) >= game.day:
		return ""
	st["recalled"] = true
	return {"rapportee": "Malo : « Le banc est toujours mouillé des deux côtés. J'ai vérifié. »",
		"ramassee_par_malo": "Malo : « Merci pour la page, l'autre jour. Ah non, c'est vrai : tu as regardé. »",
		"gardee": "Malo : « Tu l'as toujours, ma page ? Le pigeon, c'était une information sensible. »",
		"perdue": ""}.get(str(st["outcome"]), "")
