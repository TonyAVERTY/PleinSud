class_name EpiStage
extends Node
# Mise en scène de l'épilogue à Montpellier, jouée dans le décor plutôt qu'en cartes :
#   - le repas : Yanis tire une chaise pour toi, s'assoit en face ;
#   - la plage : il cale le téléphone sur le trépied, lance le retardateur, court… et rate les deux premiers cadrages.
#     La photo est vraiment prise par une caméra posée sur le trépied, et c'est elle qu'on voit ensuite ;
#   - les fins tragiques : Malo descend sur la plage, son carnet se referme (même objet, même bruit qu'à Rennes),
#     puis les visages, le silence, l'écran qui s'éteint.
# main.gd garde les dialogues, les sous-titres et l'enchaînement des fins ; ce script ne fait que jouer les gestes.

const O := Vector3(800.0, 0.0, 0.0)
const YANIS_HOME := O + Vector3(-6.2, 0.0, 7.0)
const MALO_HOME := O + Vector3(10.5, 0.0, 6.0)
const TABLE := O + Vector3(-5.4, 0.0, 5.4)            # la table de Yanis, en bord de terrasse
const CHAIR_TUCKED := TABLE + Vector3(0.0, 0.0, -0.42)
const CHAIR_OUT := TABLE + Vector3(0.0, 0.0, -0.9)
const YANIS_SEAT := TABLE + Vector3(0.0, 0.0, 0.64)
const TRIPOD := O + Vector3(14.0, 0.0, 0.0)
const PHONE_AT := O + Vector3(14.0, 1.14, 0.0)
const P_SPOT := O + Vector3(16.8, 0.05, -0.45)          # le joueur, dos au muret et à la mer
const Y_SPOT := O + Vector3(16.8, 0.0, 0.45)
const Y_TRIPOD := O + Vector3(14.0, 0.0, 0.75)          # Yanis derrière le trépied

var game: Node
var said: Array = []                                    # sous-titres joués (tests)
var log: Array = []
var photos: Array = []                                  # photos prises (ImageTexture, ou null sans rendu)
var chair: Node3D
var yanis_chair: Node3D
var _flash: ColorRect
var _cam_vp: SubViewport
var _cam: Camera3D
var _music_db := 0.0


func setup(g: Node) -> void:
	game = g
	var w = g.world
	# table de bistro et deux chaises (en rotin, pieds d'acier), à côté des tables de la terrasse
	var t := Node3D.new()
	t.name = "TableDeYanis"
	w.add_child(t)
	w.cyl(t, TABLE + Vector3(0, 0.36, 0), 0.04, 0.72, Color(0.22, 0.22, 0.24))
	w.cyl(t, TABLE + Vector3(0, 0.735, 0), 0.36, 0.03, Color(0.82, 0.8, 0.74))
	w.cyl(t, TABLE + Vector3(0, 0.015, 0), 0.22, 0.03, Color(0.22, 0.22, 0.24))
	w.solid_box(TABLE + Vector3(0, 0.37, 0), Vector3(0.6, 0.74, 0.6))
	chair = _chair(t, CHAIR_TUCKED, 0.0)
	yanis_chair = _chair(t, YANIS_SEAT, PI)
	# appareil photo du trépied : une caméra qui voit la même scène que le joueur (le corps du joueur compris)
	_cam_vp = SubViewport.new()
	_cam_vp.size = Vector2i(640, 420)
	_cam_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam_vp.own_world_3d = false
	add_child(_cam_vp)
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.cull_mask = 0xFFFFF
	_cam_vp.add_child(_cam)
	# flash blanc plein écran
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash)


func _chair(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var w = game.world
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	var rattan := Color(0.62, 0.46, 0.28)
	var steel := Color(0.2, 0.2, 0.22)
	w.box(c, Vector3(0, 0.45, 0), Vector3(0.42, 0.05, 0.4), rattan, false)
	w.box(c, Vector3(0, 0.72, -0.19), Vector3(0.42, 0.5, 0.04), rattan, false)        # dossier, côté opposé à la table
	for lx in [-0.18, 0.18]:
		for lz in [-0.17, 0.17]:
			w.box(c, Vector3(lx, 0.22, lz), Vector3(0.03, 0.45, 0.03), steel, false)
	return c


func _node(key: String) -> Node3D:
	return game.world.rennes.extras.get(key)


func _mot(key: String) -> NpcMotion:
	return game.world.motion_of.get(key)


func reset() -> void:
	# chaque arrivée à Montpellier repart de la même mise en place
	said.clear()
	log.clear()
	photos.clear()
	var y := _node("yanis")
	if y != null:
		y.global_position = YANIS_HOME
		y.rotation.y = 0.0
		y.visible = true
	var m := _node("mtp_malo")
	if m != null:
		m.global_position = MALO_HOME
		m.rotation.y = PI
	for k in ["yanis", "mtp_malo"]:
		var mot := _mot(k)
		if mot != null:
			mot.force_state = ""
			mot.interest = null
			mot.face_interest = false
			if mot.tree != null:
				mot.tree.active = true
	chair.global_position = CHAIR_TUCKED
	_flash.color.a = 0.0
	_set_music(true)


func say(text: String, secs := 3.5) -> void:
	said.append(text)
	game.ui.toast(text, secs)


func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func walk(key: String, pts: Array, speed := 1.3) -> void:
	# marche (ou court) en ligne droite d'un point à l'autre ; l'animation suit le déplacement réel
	var n := _node(key)
	if n == null:
		return
	for p in pts:
		var to: Vector3 = p
		to.y = n.global_position.y
		var d := n.global_position.distance_to(to)
		if d < 0.05:
			continue
		var dir: Vector3 = (to - n.global_position).normalized()
		n.rotation.y = atan2(-dir.x, -dir.z)
		var t := 0.0
		var from := n.global_position
		var dur := d / speed
		while t < dur:
			await get_tree().process_frame
			t += get_process_delta_time()
			var k := minf(t / dur, 1.0)
			n.global_position = from.lerp(to, k)


func face(key: String, at: Vector3) -> void:
	var n := _node(key)
	if n == null:
		return
	var d := at - n.global_position
	n.rotation.y = atan2(-d.x, -d.z)


func turn_player(at: Vector3, secs := 1.0) -> void:
	var p = game.player
	var y0: float = p.rotation.y
	var to: Vector3 = at - p.look_origin()
	var y1 := y0 + wrapf(atan2(-to.x, -to.z) - y0, -PI, PI)
	var p0: float = p.pitch
	var p1 := atan2(to.y, Vector2(to.x, to.z).length())
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := minf(t / secs, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		p.rotation.y = lerpf(y0, y1, k)
		p.set_pitch(lerpf(p0, p1, k))


func move_player(to: Vector3, look_at: Vector3, secs := 1.0) -> void:
	var p = game.player
	var from: Vector3 = p.global_position
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
		p.global_position = from.lerp(to, minf(t / secs, 1.0))
	await turn_player(look_at, 0.6)


func _set_music(on: bool) -> void:
	var mp: AudioStreamPlayer = GameSettings.music_player
	if mp == null:
		return
	if not on:
		_music_db = mp.volume_db
		var tw := create_tween()
		tw.tween_property(mp, "volume_db", -60.0, 1.5)
	else:
		mp.volume_db = 0.0


# ---------------------------------------------------------------- le repas

func meal_intro() -> void:
	# Yanis tire une chaise pour toi, puis s'assoit en face
	log.append("repas")
	await walk("yanis", [CHAIR_OUT + Vector3(0.55, 0, -0.35)], 1.2)
	face("yanis", CHAIR_TUCKED)
	var mot := _mot("yanis")
	if mot != null:
		mot.play_gesture("g_take")
	await wait(0.5)
	GameSettings.play_sfx("chaise")
	var tw := create_tween()
	tw.tween_property(chair, "global_position", CHAIR_OUT, 0.7).set_trans(Tween.TRANS_SINE)
	await wait(0.8)
	face("yanis", game.player.global_position)
	if mot != null:
		mot.play_gesture("g_beckon")
	say("Yanis tire une chaise pour toi. « Assieds-toi, je reviens pas sur le continent pour te voir debout. »", 4.0)
	await wait(1.4)
	await walk("yanis", [YANIS_SEAT + Vector3(0.55, 0, 0.0), YANIS_SEAT], 1.2)
	var y := _node("yanis")
	y.global_position = YANIS_SEAT + Vector3(0, 0, 0.12)
	y.rotation.y = 0.0                                       # face à la table (vers -z)
	if mot != null:
		mot.force_state = "sit"
	log.append("assis")
	await move_player(CHAIR_OUT + Vector3(0, 0.05, -0.55), YANIS_SEAT + Vector3(0, 1.1, 0), 0.9)


func meal_end() -> void:
	# il se lève et part devant, vers la plage et le trépied
	var mot := _mot("yanis")
	if mot != null:
		mot.force_state = ""
	log.append("vers la plage")
	await walk("yanis", [YANIS_SEAT + Vector3(0.8, 0, 0.3), O + Vector3(4.0, 0, 3.0), Y_TRIPOD], 1.35)
	face("yanis", P_SPOT)


func yanis_at_tripod() -> bool:
	var y := _node("yanis")
	return y != null and Vector2(y.global_position.x - Y_TRIPOD.x, y.global_position.z - Y_TRIPOD.z).length() < 0.6


# ---------------------------------------------------------------- la photo

func photo_take(n: int) -> ImageTexture:
	# n = 1 : il part trop tard ; 2 : il glisse ; 3 : il arrive à temps. Renvoie la photo prise (null sans rendu).
	log.append("photo %d" % n)
	var y := _node("yanis")
	var mot := _mot("yanis")
	if not yanis_at_tripod():
		await walk("yanis", [Y_TRIPOD], 1.6)
	await move_player(P_SPOT, PHONE_AT, 0.9)
	face("yanis", TRIPOD)
	if mot != null:
		mot.play_gesture("ual_interact")                   # il cale le téléphone sur le trépied
	await wait(1.0)
	GameSettings.play_sfx("click")
	say(["Yanis : « Retardateur, dix secondes ! Bouge pas ! »", "Yanis : « Celle-là, c'est la bonne. Je cours moins vite. »",
		"Yanis : « Dernier essai. Après, je porte plainte contre le sable. »"][n - 1], 3.0)
	var run_at: int = [4, 2, 1][n - 1]                       # au combientième bip il se met à courir
	for b in range(5):
		await wait(0.65)
		GameSettings.play_sfx("click")
		if b + 1 == run_at:
			break
		if n == 1 and b == 1:
			face("yanis", P_SPOT)
			if mot != null:
				mot.play_gesture("g_beckon")                 # « un peu à gauche… non, l'autre gauche »
	var tex: ImageTexture = null
	match n:
		1:
			# il part trop tard : flash pendant qu'il court encore
			walk("yanis", [Y_SPOT], 4.2)                          # en parallèle : le flash part pendant qu'il court
			await wait(0.32)
			tex = await _snap(PHONE_AT + Vector3(2.4, -0.75, 0.25))      # cadrage trop bas : genoux et sable
			await wait(0.6)
		2:
			# il glisse sur le sable à mi-chemin
			await walk("yanis", [TRIPOD.lerp(Y_SPOT, 0.55)], 4.0)
			if mot != null:
				mot.play_full("ual_death")
			GameSettings.play_sfx("hurt")
			await wait(1.0)
			tex = await _snap(P_SPOT + Vector3(-0.6, 0.7, 0.4))
			await wait(1.2)
			await walk("yanis", [Y_SPOT], 1.4)
		3:
			await walk("yanis", [Y_SPOT], 4.2)
			face("yanis", TRIPOD)
			if mot != null:
				mot.play_gesture("g_wave")
			say("Yanis compte à voix haute. Trois, deux… Il vient se serrer contre toi. Le flash. Vous riez avant même qu'il ait vérifié l'écran.", 5.0)
			await wait(0.9)
			tex = await _snap(P_SPOT + Vector3(0.0, 1.15, 0.45))
	photos.append(tex)
	return tex


func _snap(look_at: Vector3) -> ImageTexture:
	# le flash, et la photo réellement vue par le téléphone posé sur le trépied
	GameSettings.play_sfx("click")
	_cam.global_position = PHONE_AT
	_cam.look_at(look_at, Vector3.UP)
	var tags: Array = []                                    # pas d'étiquette de nom sur la photo
	for k in ["yanis", "mtp_malo"]:
		var nd := _node(k)
		if nd != null:
			for l in nd.find_children("*", "Label3D", true, false):
				if (l as Label3D).visible:
					tags.append(l)
					(l as Label3D).visible = false
	_cam.current = true
	var tex: ImageTexture = null
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame                       # sans écran : pas de rendu, la carte garde la photo dessinée
	else:
		_cam_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var img := _cam_vp.get_texture().get_image() if _cam_vp.get_texture() != null else null
		if img != null and not img.is_empty() and img.get_width() > 8:
			tex = ImageTexture.create_from_image(img)
	for l in tags:
		(l as Label3D).visible = true
	_flash.color.a = 0.9
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.45)
	log.append("flash")
	return tex


func after_photo() -> void:
	# il va voir l'écran du téléphone, revient : personne ne regarde vraiment la photo
	await walk("yanis", [Y_TRIPOD], 1.4)
	var mot := _mot("yanis")
	if mot != null:
		mot.play_gesture("g_phone")


# ---------------------------------------------------------------- fins tragiques

func malo_scene(ending: int) -> void:
	# Malo descend sur la plage. Fin 1 : Yanis n'a rien vu venir. Fin 2 : il s'interpose.
	var m := _node("mtp_malo")
	var mm := _mot("mtp_malo")
	var mot := _mot("yanis")
	_set_music(false)
	m.global_position = O + Vector3(10.6, 0.0, 9.0)               # il descend de la place vers la plage
	m.visible = true
	log.append("Malo")
	var stop := O + Vector3(13.6, 0.0, 3.4)
	if ending == 1:
		walk("mtp_malo", [stop], 1.0)
		await wait(1.2)
		say("Derrière vous, une voix calme, trop connue : « Je note tout, tu sais. »", 4.0)
		GameSettings.play_sfx("nope")
		await wait(4.9)
		face("mtp_malo", game.player.global_position)
		await turn_player(stop + Vector3(0, 1.5, 0), 1.0)
		if mm != null:
			mm.show_prop("notebook", true)
			mm.play_gesture("g_notebook")
		say("Tu te retournes. Une écharpe verte. Un carnet qui se ferme. Malo. Tu n'as rien dit à personne, et Yanis n'a rien vu venir.", 5.0)
		await wait(2.2)
		GameSettings.play_sfx("carnet")                        # le même claquement qu'à Rennes
		if mm != null:
			mm.show_prop("notebook", false)
		await wait(1.0)
		await turn_player(_node("yanis").global_position + Vector3(0, 1.55, 0), 0.8)     # son visage, qui n'a pas compris
		if mot != null:
			mot.interest = game.player
			mot.face_interest = true
		await wait(1.6)
		GameSettings.play_sfx("hurt")
		log.append("impact")
		await game.ui.fade_to(1.0, 2.4)
		await wait(1.5)                                        # le silence
	else:
		walk("mtp_malo", [stop], 0.9)
		say("Une silhouette descend vers la plage. Une écharpe verte. Un carnet. Tu as déjà tout dit à Yanis : le message, le carnet, l'écharpe.", 5.0)
		await turn_player(m.global_position + Vector3(0, 1.5, 0), 1.0)
		await wait(1.2)
		face("yanis", m.global_position)
		say("Yanis : « Le carnet. L'écharpe verte. C'est lui, hein ? »", 3.5)
		await wait(4.8)
		face("mtp_malo", game.player.global_position)
		if mm != null:
			mm.show_prop("notebook", true)
		await wait(2.0)
		var between: Vector3 = game.player.global_position.lerp(stop, 0.4)
		between.y = 0.0
		await walk("yanis", [between], 1.1)                      # il ne court pas : il avance et se place entre vous
		face("yanis", stop)
		say("Yanis ne court pas : il avance et se place entre vous. « Malo, pose ça. »", 4.0)
		GameSettings.play_sfx("nope")
		await wait(2.4)
		GameSettings.play_sfx("hurt")
		log.append("impact")
		if mot != null:
			mot.play_full("ual_death")
		await turn_player(between + Vector3(0, 0.6, 0), 1.2)
		await wait(maxf(0.2, (mot.gesture_length("ual_death") if mot != null else 1.5) - 1.3))
		if mot != null and mot.tree != null:
			mot.tree.active = false                              # il reste au sol
		await wait(2.2)                                          # personne ne dit rien
		if mm != null:
			mm.show_prop("notebook", false)
		await game.ui.fade_to(1.0, 2.4)
		await wait(1.0)


func memories_text() -> String:
	# souvenirs de la campagne, pour les fins tragiques : ce que le joueur a vraiment vécu
	var c = game.camp
	var lines: Array = []
	for m in c.memories:
		lines.append(str(m).substr(0, 1).to_upper() + str(m).substr(1) + ".")
		if lines.size() >= 2:
			break
	var page: Dictionary = c.malo.get("page", {})
	if str(page.get("outcome", "")) == "rapportee":
		lines.append("Malo qui éclate de rire, un matin, sur le parvis : « Deux sur cinq. C'est généreux. »")
	var conc: Dictionary = c.friends["nino"].get("concert", {})
	match str(conc.get("outcome", "")):
		"aide":
			lines.append("Une enceinte de secours dans tes bras, et toute l'esplanade qui se retourne.")
		"voix":
			lines.append("Le concert de Charles-de-Gaulle, fini sans micro, par tout le quartier.")
	if str(c.yanis_chair.get("outcome", "")) != "":
		lines.append("Une chaise verte, montrée au téléphone, la veille d'un loyer.")
	if lines.is_empty():
		lines.append("La cour de l'école de la rue des Goélands.")
	return "\n".join(lines)
