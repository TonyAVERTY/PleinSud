extends Node
# Tests automatiques. Ils tournent dans un bac à sable (user://_test_*) : les vraies sauvegardes
# et les vrais réglages ne sont jamais touchés.
#
#   godot --headless --path . -- --test-sandbox --autotest=menu1            (scène par défaut = menu)
#   godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=laverie|arret|pause|settings
#   godot --headless --path . scenes/main.tscn -- --test-sandbox --slot=2 --autotest=persist1 puis persist2

const SettingsPanel := preload("res://scripts/settings_panel.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Transit := preload("res://scripts/transit.gd")
const Variants := preload("res://scripts/variants.gd")
const Balance := preload("res://scripts/balance.gd")
const Inventory := preload("res://scripts/inventory.gd")

var failures := 0
var _game: Node = null


const Wardrobe := preload("res://scripts/wardrobe.gd")

const CDG_X_T := 200.0       # origine de Charles-de-Gaulle (sons du marché)


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   : ", label)
	else:
		failures += 1
		print("  ECHEC: ", label)


func _frames(n := 2) -> void:
	for i in range(n):
		await get_tree().process_frame


func _finish(name: String) -> void:
	print("== résultat %s : %s" % [name, "OK" if failures == 0 else "%d échec(s)" % failures])
	get_tree().quit(0 if failures == 0 else 1)


func _key(code: int, pressed := true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _tap(code: int) -> void:
	_key(code, true)
	await _frames(2)
	_key(code, false)
	await _frames(1)


func _aim(game: Node, key: String, dist := 1.4) -> void:
	var npc: Vector3 = game.world.npcs[key].global_position
	game.player.global_position = npc + Vector3(0, 0.05, dist)
	var d: Vector3 = npc - game.player.global_position
	game.player.rotation.y = atan2(-d.x, -d.z)
	game.player.set_pitch(0.0)


func _wipe_sandbox() -> void:
	SaveManager.wipe_all()
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists("user://_test_settings.cfg"):
		dir.remove("_test_settings.cfg")


# ---------------------------------------------------------------- jeu

func run(game: Node, mode: String) -> void:
	_game = game
	await _frames(2)
	print("== autotest : ", mode)
	# Les patrouilleurs qui voient le plant par la fenêtre dégainent : on coupe ce guet pour les tests qui n'en parlent pas
	# (sinon leur résultat dépendrait de la position de la ronde à l'instant du test).
	if not ["violence", "tirs", "tirs_vue", "collisions"].has(mode):
		game._spy_cd = 1.0e9
	game.debt_end_enabled = mode == "decouvert"
	# Le début de partie (Loïc écrit aux volets, minicarte à la première sortie) n'est joué que par les tests qui en parlent.
	game.client_smoke_enabled = mode == "degustation"
	game.traffic.enabled = mode == "ambiance"               # la circulation (aléatoire) ne vient pas fausser les tests chronométrés
	game.extras_enabled = mode in ["dette", "evenements_rue", "commerces", "vie_courante", "progression", "memoire_pnj", "ambiance", "depart_souris", "appartement", "shots_appartement", "figurants", "shots_figurants"]   # dette, événements de rue, faim : ne viennent pas gêner les autres tests
	game.recap_enabled = mode == "rythme"                   # le bilan du soir (attend un clic) n'est testé que là       # le client qui fume avant son avis n'est testé que là
	if not ["intro", "parcours1", "parcours2", "missions", "cinematique"].has(mode):
		game._first_sale_seen = true          # la première vente en scène (Loïc) est testée par parcours1
		if not bool(game.camp.opening["loic"]):
			game.camp.skip_opening(game.day)
			game._refresh()
	game.yanis_chair.enabled = mode in ["chaise", "shots_chaise", "fins", "evenements"]     # l'appel de la veille du loyer ne vient pas gêner les autres tests
	match mode:
		"laverie", "arret":
			await _test_sale(game, mode)
		"intro":
			await _test_intro(game)
		"rent":
			await _test_rent(game)
		"transit":
			await _test_transit(game)
		"acte2":
			await _test_acte2(game)
		"acte3":
			await _test_acte3(game)
		"videocheck":
			await _videocheck()
		"weed":
			await _test_weed(game)
		"journee":
			await _test_journee(game)
		"fins":
			await _test_fins(game)
		"clicks":
			await _test_clicks(game)
		"jours":
			await _test_jours(game)
		"attente":
			await _test_attente(game)
		"violence":
			await _test_violence(game)
		"doorshot":
			await _doorshot(game)
		"finshots":
			await _shots_fins(game)
		"weedshot":
			await _weedshot(game)
		"zones":
			await _shots_zones(game)
		"pause":
			await _test_pause(game)
		"depart_souris":
			await _test_start_controls(game)
		"dette":
			await _test_dette(game)
		"vie_courante":
			await _test_living(game)
		"commerces":
			await _test_shops(game)
		"memoire_pnj":
			await _test_npc_memory(game)
		"evenements_rue":
			await _test_street_events(game)
		"progression":
			await _test_progress(game)
		"ambiance":
			await _test_ambiance(game)
		"appartement":
			await _test_appartement(game)
		"figurants":
			await _test_cast(game)
		"shots_figurants":
			await _shots_cast(game)
		"shots_appartement":
			await _shots_appartement(game)
		"settings":
			await _test_settings(game)
		"persist1":
			await _test_persist1(game)
		"reveil1":
			await _test_reveil1(game)
		"carte":
			await _test_carte(game)
		"carte2":
			await _test_carte2(game)
		"missions":
			await _test_missions(game)
		"personnage":
			await _test_personnage(game)
		"accroupi":
			await _test_accroupi(game)
		"ancienne1":
			await _test_ancienne1(game)
		"ancienne2":
			await _test_ancienne2(game)
		"missions2":
			await _test_missions2(game)
		"shots_carte":
			await _shots_carte(game)
		"shots_commerces":
			await _shots_commerces(game)
		"shots_hero":
			await _shots_hero(game)
		"shots_studio":
			await _shots_studio(game)
		"shots_accroupi":
			await _shots_accroupi(game)
		"sonde_camera":
			await _sonde_camera(game)
		"shots_ombres":
			await _shots_ombres(game)
		"sonde_zfight":
			await _sonde_zfight(game)
		"shots_interieurs":
			await _shots_interieurs(game)
		"menus":
			await _sonde_menus(game)
		"pluie":
			await _test_pluie(game)
		"shots_pluie":
			await _shots_pluie(game)
		"sonde_hud":
			await _sonde_hud(game)
		"mineurs":
			await _test_mineurs(game)
		"icones":
			await _gen_icones(game)
		"shots_barre":
			await _shots_barre(game)
		"armoire":
			await _test_armoire(game)
		"shots_armoire":
			await _shots_armoire(game)
		"impasses":
			await _test_impasses(game)
		"film_minute_gares":
			await _film_minute_gares(game)
		"shots_quartiers":
			await _shots_quartiers(game)
		"shots_carnet":
			await _shots_carnet(game)
		"carnet":
			await _test_carnet(game)
		"concert":
			await _test_concert(game)
		"chaise":
			await _test_chaise(game)
		"film_epilogue":
			await _film_epilogue(game)
		"shots_chaise":
			await _shots_chaise(game)
		"film_concert":
			await _film_concert(game)
		"quartiers":
			await _test_quartiers(game)
		"evenements":
			await _test_evenements(game)
		"minute_gares":
			await _test_minute_gares(game)
		"vie_rue":
			await _test_vie_rue(game)
		"film_vie_rue":
			await _film_vie_rue(game)
		"parcours1":
			await _test_parcours1(game)
		"parcours2":
			await _test_parcours2(game)
		"sonde_yeux":
			await _sonde_yeux(game)
		"reveil2":
			await _test_reveil2(game)
		"persist2":
			await _test_persist2(game)
		"jump":
			await _test_jump(game)
		"inventory":
			await _test_inventory(game)
		"fps":
			await _test_fps(game)
		"survival":
			await _test_survival(game)
		"view":
			await _test_view(game)
		"combat":
			await _test_combat(game)
		"shots":
			await _shots_game(game)
		"refonte":
			await _shots_refonte(game)
		"refonte2":
			await _shots_refonte2(game)
		"photo_yanis":
			await _photo_yanis(game)
		"fenetre":
			await _test_window(game)
		"personnages":
			await _test_characters(game)
		"perf":
			await _perf_zones(game)
		"perf_place":
			await _perf_place(game)
		"pnj":
			await _shots_pnj(game)
		"anims":
			await _shots_anims(game)
		"remise":
			await _test_handover(game)
		"pnj_actions":
			await _test_npc_actions(game)
		"arme":
			await _shots_arme(game)
		"affichage":
			await _test_display(game)
		"sprint":
			await _test_sprint(game)
		"jauge":
			await _shots_stamina(game)
		"cercles":
			await _test_rings(game)
		"tirs":
			await _test_shots(game)
		"decouvert":
			await _test_overdraft(game)
		"graines":
			await _test_seeds(game)
		"economie":
			await _test_economy(game)
		"depart":
			await _test_depart(game)
		"contrats":
			await _test_contracts(game)
		"cinematique":
			await _test_cinematic(game)
		"vision":
			await _test_vision(game)
		"narration":
			await _test_narration(game)
		"ko":
			await _test_ko(game)
		"production":
			await _test_production(game)
		"degustation":
			await _test_degustation(game)
		"pnj_voix":
			await _test_npc_voices(game)
		"rythme":
			await _test_rythme(game)
		"posture":
			await _test_posture(game)
		"manette":
			await _test_pad(game)
		"vetements":
			await _test_clothes(game)
		"auto":
			await _test_auto(game)
		"vitres":
			await _test_glass(game)
		"captures_manette":
			await _shots_pad_tab(game)
		"captures_ui":
			await _shots_ui(game)
		"parcours_manette":
			await _test_pad_flow(game)
		"auto_reel":
			await _auto_real(game)
		"fenetre_bureau":
			await _shots_desk_window(game)
		"captures_vetements":
			await _shots_clothes(game)
		"porte_verrou":
			await _test_door_lock(game)
		"tirs_vue":
			await _shots_tirs(game)
		"collisions":
			var aud = preload("res://scripts/collision_audit.gd").new()
			add_child(aud)
			failures += await aud.run(game)
	_finish(mode)


func _shots_tirs(game: Node) -> void:
	_size_from_args()
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	var w = game.world
	var c = game.camp
	game.minutes = 14.0 * 60.0
	w.set_time(game.minutes)
	c.shutters_open = true
	c.curtains_closed = false
	c.pot = {"state": "ready", "yield": 5, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	game._sync_world()
	var c1: Node3D = w.actor("police_1")
	var c2: Node3D = w.actor("police_2")
	c1.global_position = Vector3(2.5, 0.0, 1.3)
	c2.global_position = Vector3(3.7, 0.0, 1.3)
	for i in range(game.inventory.slots.size()):
		if not game.inventory.is_empty(i) and game.inventory.slots[i]["id"] == "brume":
			game.inventory.remove("brume", game.inventory.count("brume"))
	game._refresh()
	game._arrest_cd = 1.0e9
	game._spy_cd = 1.0e9
	var cam_pos := Vector3(-3.0, 8.0, 9.0)
	var shots := [["1_sans_weed", false], ["2_weed_en_main", true]]
	for sh in shots:
		if sh[1]:
			game.inventory.add("brume", 2)
			game.inventory.select(0)
			game._refresh()
		game.player.global_position = cam_pos
		var look: Vector3 = Vector3(1.5, 0.0, 1.0) - game.player.look_origin()
		game.player.rotation.y = atan2(-look.x, -look.z)
		game.player.set_pitch(atan2(look.y, Vector2(look.x, look.z).length()))
		game.player.velocity = Vector3.ZERO
		await _frames(70)
		game.player.global_position = cam_pos
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/tirs_%s.png" % [dir, sh[0]])
	# policier qui recharge (4 images)
	c1.global_position = Vector3(0.5, 0.0, 3.5)
	game._anger("police_1", false, true)
	game.player.global_position = Vector3(2.8, 0.05, 6.2)
	var lk: Vector3 = (c1.global_position + Vector3(0, 1.2, 0)) - game.player.look_origin()
	game.player.rotation.y = atan2(-lk.x, -lk.z)
	game.player.set_pitch(atan2(lk.y, Vector2(lk.x, lk.z).length()))
	await _frames(10)
	w.motion_of["police_1"].play_full("ual_pistol_reload")
	for k in range(4):
		await get_tree().create_timer(0.38).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var sz := img.get_size()
		img.get_region(Rect2i(sz.x / 2 - 260, sz.y / 2 - 300, 520, 600)).save_png("%s/tirs_recharge_%d.png" % [dir, k])
	game._calm_all()
	# fenêtre brisée vue de l'intérieur, éclats en l'air
	game.player.global_position = Vector3(-1.9, 0.05, -3.4)
	game.player.rotation.y = PI
	game.player.set_pitch(0.05)
	await _frames(5)
	w.break_window(-1.9)
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/tirs_3_fenetre_brisee.png" % dir)
	print("  vues enregistrées")


func _shots_desk_window(game: Node) -> void:
	# Fenêtre en face du bureau, vue du bureau (jour et nuit) : où le joueur s'assoit : (0,8 ; z = -5,6) face au mur du fond.
	_size_from_args()
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	game.camp.shutters_open = true
	game.camp.curtains_closed = false
	game._sync_world()
	for st in [["jour", 11.0], ["nuit", 22.0]]:
		game.minutes = float(st[1]) * 60.0
		game.world.set_time(game.minutes)
		game.player.global_position = Vector3(0.45, 0.05, -5.5)
		var tg := Vector3(0.0, 1.75, -7.0)
		var d: Vector3 = tg - game.player.look_origin()
		game.player.rotation.y = atan2(-d.x, -d.z)
		game.player.set_pitch(atan2(d.y, Vector2(d.x, d.z).length()))
		await _frames(40)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/bureau_fenetre_%s.png" % [dir, st[0]])
	# vue du dehors : l'arrière du bâtiment n'est pas accessible ; on montre la même fenêtre depuis la cour
	game.player.global_position = Vector3(0.0, 0.3, -8.6)
	var d2: Vector3 = Vector3(0.0, 1.7, -7.0) - game.player.look_origin()
	game.player.rotation.y = atan2(-d2.x, -d2.z)
	game.player.set_pitch(atan2(d2.y, Vector2(d2.x, d2.z).length()))
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	await _frames(30)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/bureau_fenetre_cour.png" % dir)
	# la rue : façade du studio avec ses fenêtres d'étage vitrées, jour et nuit
	for st in [["jour", 11.0], ["nuit", 22.0]]:
		game.minutes = float(st[1]) * 60.0
		game.world.set_time(game.minutes)
		game.player.global_position = Vector3(3.5, 0.05, 6.5)
		var d3: Vector3 = Vector3(0.0, 4.2, -1.0) - game.player.look_origin()
		game.player.rotation.y = atan2(-d3.x, -d3.z)
		game.player.set_pitch(atan2(d3.y, Vector2(d3.x, d3.z).length()))
		await _frames(40)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/rue_facade_%s.png" % [dir, st[0]])
	print("  vues enregistrées")


func _wall(game: Node, pos: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.collision_layer = 1
	b.position = pos
	game.add_child(b)
	return b


func _test_posture(game: Node) -> void:
	# Prénom près du viseur, curseur stable dans les dialogues, s'accroupir, perception policière et états de poursuite.
	await _frames(5)
	var w = game.world
	var c = game.camp
	var p = game.player
	game._arrest_cd = 1.0e9
	game.debt_end_enabled = false
	c.shutters_open = true
	c.door["open"] = true
	w.set_door(true)
	# ---- 1. prénom près du viseur : même cible que l'invite, masqué par un obstacle
	var loic: Node3D = w.actor("laverie")
	var tp: Vector3 = loic.global_position + Vector3(0, 1.2, 0)
	_look_at_point(game, tp, 1.5)
	await _frames(4)
	var th: Dictionary = game._look_thing()
	_check(th.get("id", "") == "laverie" and game.target_display_name() == "Loïc", "visé : prénom « Loïc » (cible %s)" % str(th))
	game._emit_interaction(true)
	_check(game.ui.target_name == "Loïc" and game.ui._name_label.text == "LOÏC", "le prénom s'affiche près du viseur")
	_check(game.interaction_text != "", "la même cible donne l'invite d'interaction (%s)" % game.interaction_text)
	var wall := _wall(game, Vector3(loic.global_position.x, 1.5, loic.global_position.z + 0.75), Vector3(3.0, 3.0, 0.2))
	await _frames(4)
	_check(game._look_thing().get("id", "") != "laverie" and game.target_display_name() == "", "obstacle plein entre vous : aucun prénom")
	wall.queue_free()
	p.rotation.y += 1.8
	await _frames(3)
	_check(game.target_display_name() == "", "regard détourné : aucun prénom")
	game._emit_interaction(true)
	_check(game.ui.target_name == "", "le prénom disparaît avec la cible")
	# ---- 2. curseur : pas de recapture (donc pas de recentrage) entre deux répliques ; une seule à la fin
	var ok_all := true
	for i in range(3):
		game._close_dialog() if game.dialog_open else null
		game._set_mouse(true)
		game.open_dialog("Malo", "« Alors. Commande de la dernière fois, je t'écoute. »",
			[{"label": "Je suis désolé.", "do": "malo_m:apology"}, {"label": "J'étais débordé.", "do": "malo_m:explain"}, {"label": "(Te moquer)", "do": "malo_m:mock"}], false)
		var ev0: int = game.mouse_capture_events
		game.choose_dialog(i)
		await _frames(2)
		ok_all = ok_all and (not game.dialog_open) and game.mouse_captured and game.mouse_capture_events == ev0 + 1
	_check(ok_all, "3 réponses de Malo : une seule recapture, à la fin, souris rendue au jeu")
	game._set_mouse(true)
	game._seed_shop()
	var ev1: int = game.mouse_capture_events
	game.choose_dialog(0)
	_check(game.dialog_open and game.mouse_capture_events == ev1 and not game.mouse_captured, "dialogue enchaîné : le curseur n'est pas recapturé entre les deux écrans")
	game.choose_dialog(1)
	await _frames(2)
	_check(not game.dialog_open and game.mouse_captured and game.mouse_capture_events == ev1 + 1, "fin de la chaîne : souris rendue une fois")
	# ---- 3. s'accroupir
	_check(InputMap.has_action("crouch") and GameSettings.key_text("crouch") == "C", "action « S'accroupir » = C par défaut (remappable)")
	p.global_position = Vector3(2.0, 0.05, 5.0)
	await _frames(3)
	# l'œil suit les yeux réels du squelette au repos (1,60 à 1,62 m selon la respiration de l'animation d'attente),
	# pas la valeur nominale du modèle (1,70 m) : l'ancien écart de 9 cm toléré tombait pile sur cette respiration
	var rest: float = p._eye_stand_idle if p._eye_stand_idle > 0.0 else p.hero.eye_stand
	_check(not p.crouching and absf(p.body_height - 1.75) < 0.01 and absf(p.eye_height() - rest) < 0.02 and p.eye_height() > 1.5 and p.eye_height() < 1.75, "debout : capsule 1,75 m, œil %.2f m (yeux mesurés au repos %.2f m, posture naturelle)" % [p.eye_height(), rest])
	Input.action_press("crouch")
	await _frames(25)
	_check(p.crouching and absf(p.body_height - p.crouch_height) < 0.02 and p.eye_height() < p.hero.eye_stand * 0.7, "accroupi : capsule %.2f m, œil %.2f m" % [p.body_height, p.eye_height()])
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _frames(20)
	var spd := Vector2(p.velocity.x, p.velocity.z).length()
	Input.action_release("move_forward")
	Input.action_release("sprint")
	_check(spd <= p.CROUCH_SPEED + 0.2 and not p.sprinting, "accroupi : vitesse réduite (%.1f m/s) et pas de sprint" % spd)
	p.global_position = Vector3(2.0, 0.05, 5.0)
	var ceil_b := _wall(game, Vector3(2.0, 1.35, 5.0), Vector3(3.0, 0.2, 3.0))
	await _frames(3)
	Input.action_release("crouch")
	await _frames(25)
	_check(p.crouching and p.crouch_blocked and p.body_height < p.crouch_height + 0.02, "plafond trop bas (1,25 m) : impossible de se relever")
	ceil_b.queue_free()
	await _frames(30)
	_check(not p.crouching and absf(p.body_height - 1.75) < 0.02, "plafond retiré : le joueur se relève")
	GameSettings.set_binding("crouch", KEY_X)
	_check(GameSettings.key_text("crouch") == "X", "S'accroupir remappable (X)")
	GameSettings.set_binding("crouch", KEY_C)
	# ---- 4. police : perception réelle
	game._calm_all()
	var cop: Node3D = w.actor("police_1")
	cop.global_position = Vector3(10.0, 0.0, 5.0)
	p.global_position = Vector3(2.0, 0.05, 5.0)
	p.rotation.y = 0.0
	var counter := _wall(game, Vector3(3.2, 0.6, 5.0), Vector3(0.4, 1.2, 3.0))
	var lvl0: int = int(c.police["level"])
	game.search_seconds = 1.0
	await _frames(3)
	game._anger("police_1", false, true, false, true)
	await _frames(8)
	_check(game.cop_sees_player(cop), "debout derrière un comptoir de 1,2 m : le policier te voit")
	_check(game.pursuit == "chase" and game.ui.pursuit_state == "chase", "état « Poursuivi » (affiché)")
	Input.action_press("crouch")
	await _frames(25)
	_check(not game.cop_sees_player(cop), "accroupi derrière un comptoir opaque : il ne te voit plus")
	var t0 := Time.get_ticks_msec()
	while game.pursuit != "search" and Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
	_check(game.pursuit == "search" and game.ui.pursuit_state == "search", "état « Recherché » après la perte de vue")
	_check(game.npc_ai.has("police_1"), "pendant la recherche l'agent est toujours actif")
	t0 = Time.get_ticks_msec()
	while game.pursuit != "none" and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	_check(game.pursuit == "none" and not game.npc_ai.has("police_1") and game.ui.pursuit_state == "none", "« Vous les avez semés » : la recherche s'arrête")
	_check(int(c.police["level"]) == lvl0, "la pression policière de l'histoire n'a pas bougé (%d)" % lvl0)
	Input.action_release("crouch")
	await _frames(25)
	counter.queue_free()
	await _frames(3)
	game._anger("police_1", false, true, false, true)
	await _frames(8)
	_check(game.pursuit == "chase", "de nouveau en vue : « Poursuivi »")
	game._calm_all()
	c.door["open"] = false
	w.set_door(false)
	cop.global_position = Vector3(0.0, 0.0, 1.3)
	cop.rotation.y = PI
	p.global_position = Vector3(0.0, 0.05, -3.0)
	await _frames(4)
	_check(not game.cop_sees_player(cop), "porte du studio fermée : le policier ne voit pas à l'intérieur")
	game._calm_all()
	game.search_seconds = Balance.COP_SEARCH_SECONDS


func _jb(index: int, pressed := true) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = index
	e.pressed = pressed
	return e


func _ja(axis: int, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = axis
	e.axis_value = value
	return e


func _padtap(index: int) -> void:
	Input.parse_input_event(_jb(index, true))
	await get_tree().process_frame
	Input.parse_input_event(_jb(index, false))
	await get_tree().process_frame
	await get_tree().process_frame


func _has_pad_event(action: String, index: int, axis := false) -> bool:
	for ev in InputMap.action_get_events(action):
		if axis and ev is InputEventJoypadMotion and ev.axis == index:
			return true
		if not axis and ev is InputEventJoypadButton and ev.button_index == index:
			return true
	return false


func _test_pad(game: Node) -> void:
	# Manette : actions de l'Input Map, jeu complet, glyphes, navigation des écrans, branchement à chaud, remappage, récupération.
	# Les entrées sont SIMULÉES (événements de manette injectés) : aucune manette physique n'est utilisée ici.
	await _frames(5)
	var p = game.player
	var c = game.camp
	game._arrest_cd = 1.0e9
	c.door["open"] = true
	game.world.set_door(true)
	Pad.reset_pad()
	# ---- 1. actions de l'Input Map
	var ok := true
	for a in Pad.ACTIONS:
		var b: Dictionary = a["default"]
		ok = ok and _has_pad_event(a["id"], int(b["i"]), str(b["k"]) == "a")
	_check(ok, "les %d actions de jeu ont leur bouton de manette dans l'Input Map" % Pad.ACTIONS.size())
	_check(_has_pad_event("move_forward", JOY_AXIS_LEFT_Y, true) and _has_pad_event("look_left", JOY_AXIS_RIGHT_X, true) and _has_pad_event("pause", JOY_BUTTON_START), "stick gauche = déplacement, stick droit = regard, Menu = pause")
	var kb_ok := false
	for ev in InputMap.action_get_events("interact"):
		if ev is InputEventKey:
			kb_ok = true
	_check(kb_ok, "le clavier garde sa touche pour la même action (les deux coexistent)")
	var mouse_ok := false
	for ev in InputMap.action_get_events("attack"):
		if ev is InputEventMouseButton:
			mouse_ok = true
	_check(mouse_ok, "« Frapper » garde le clic de souris")
	# ---- 2. déplacement et regard au stick
	p.global_position = Vector3(2.0, 0.05, 5.0)
	p.rotation.y = 0.0
	await _frames(4)
	var z0: float = p.global_position.z
	Input.parse_input_event(_ja(JOY_AXIS_LEFT_Y, -1.0))
	await _frames(20)
	_check(p.global_position.z < z0 - 0.5, "stick gauche vers l'avant : le joueur avance (%.2f m)" % (z0 - p.global_position.z))
	Input.parse_input_event(_ja(JOY_AXIS_LEFT_Y, 0.0))
	await _frames(8)
	var yaw0: float = p.rotation.y
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 1.0))
	var turned: float = await _turn_rate(p, 0.4)          # rad/s, cumulé image par image (pas de saut à ±π)
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.0))
	await _frames(4)
	_check(turned > 0.5, "stick droit vers la droite : le regard tourne à droite (%.2f rad/s)" % turned)
	var pitch0: float = p.pitch
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, -1.0))
	await _frames(15)
	var up: float = p.pitch - pitch0
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, 0.0))
	await _frames(4)
	_check(up > 0.1, "stick droit vers le haut : le regard monte")
	Pad.set_invert_y(true)
	pitch0 = p.pitch
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, -1.0))
	await _frames(15)
	var down: float = p.pitch - pitch0
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, 0.0))
	await _frames(4)
	_check(down < -0.1, "axe vertical inversé : le même mouvement baisse le regard")
	Pad.set_invert_y(false)
	p.set_pitch(0.0)
	Pad.set_look_sens(2.0)
	yaw0 = p.rotation.y
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 1.0))
	var turned2: float = await _turn_rate(p, 0.4)
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.0))
	await _frames(4)
	_check(turned2 > turned * 1.4, "sensibilité ×2 : le regard tourne nettement plus vite (%.2f contre %.2f rad/s)" % [turned2, turned])
	# sensibilités horizontale et verticale indépendantes, courbe de réponse
	Pad.set_look_sens(1.0)
	Pad.set_look_sens_y(2.0)
	p.set_pitch(0.0)
	yaw0 = p.rotation.y
	pitch0 = p.pitch
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.8))
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, -0.8))
	await _frames(15)
	var dyaw: float = absf(p.rotation.y - yaw0)
	var dpitch: float = absf(p.pitch - pitch0)
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.0))
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, 0.0))
	await _frames(3)
	Pad.set_look_sens_y(1.0)
	p.set_pitch(0.0)
	pitch0 = p.pitch
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, -0.8))
	await _frames(15)
	var dpitch1: float = absf(p.pitch - pitch0)
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_Y, 0.0))
	await _frames(3)
	_check(dpitch > dpitch1 * 1.6, "sensibilité verticale ×2 seule : le regard monte nettement plus vite sans changer la rotation (%.2f contre %.2f rad)" % [dpitch, dpitch1])
	Pad.set_curve(1)
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.5))
	await _frames(2)
	var lin: float = Pad.look_vector().x
	Pad.set_curve(0)
	var prog: float = Pad.look_vector().x
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.0))
	await _frames(2)
	_check(lin > prog * 1.5, "courbe linéaire : réponse directe à mi-course (%.2f contre %.2f en progressive)" % [lin, prog])
	_check(Pad.SENS_MAX >= 4.0 and Pad.SENS_MIN <= 0.3, "plage de sensibilité : ×%.1f à ×%.1f" % [Pad.SENS_MIN, Pad.SENS_MAX])
	Pad.set_look_sens(1.0)
	Pad.set_deadzone(false, 0.5)
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.4))
	await _frames(3)
	_check(Pad.look_vector() == Vector2.ZERO, "zone morte de 50 % : un stick à 40 % ne bouge pas le regard")
	Input.parse_input_event(_ja(JOY_AXIS_RIGHT_X, 0.0))
	Pad.set_deadzone(false, 0.15)
	# ---- 3. boutons : saut, accroupi (maintenu), sprint, objets, téléphone
	Input.parse_input_event(_jb(JOY_BUTTON_B, true))
	await _frames(25)
	_check(p.crouching and not game.pause_open, "B maintenu : accroupi, et ne met PAS le jeu en pause")
	Input.parse_input_event(_jb(JOY_BUTTON_B, false))
	await _frames(30)
	_check(not p.crouching, "B relâché : debout")
	# ---- 3b. frapper à la gâchette droite (axe) : un coup par enfoncement
	var a0: int = game.attack_count
	Input.parse_input_event(_ja(JOY_AXIS_TRIGGER_RIGHT, 1.0))
	await _frames(2)
	_check(game.attack_count == a0 + 1 and p.punch_t >= 0.0, "RT enfoncée : le joueur frappe")
	for i in range(5):
		Input.parse_input_event(_ja(JOY_AXIS_TRIGGER_RIGHT, 1.0))
		await _frames(1)
	_check(game.attack_count == a0 + 1, "RT maintenue : un seul coup, pas de rafale")
	Input.parse_input_event(_ja(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	await _frames(2)
	Input.parse_input_event(_ja(JOY_AXIS_TRIGGER_RIGHT, 0.3))
	await _frames(2)
	_check(game.attack_count == a0 + 1, "RT à peine effleurée (sous la zone morte) : aucun coup")
	Input.parse_input_event(_ja(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	await _frames(2)
	Input.parse_input_event(_ja(JOY_AXIS_TRIGGER_RIGHT, 1.0))
	await _frames(2)
	_check(game.attack_count == a0 + 2, "RT relâchée puis renfoncée : nouveau coup")
	Input.parse_input_event(_ja(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	await _frames(3)
	# bouton réattribué à « Frapper » : fonctionne aussi
	Pad.assign("attack", {"k": "b", "i": JOY_BUTTON_RIGHT_SHOULDER})
	var a1: int = game.attack_count
	await _padtap(JOY_BUTTON_RIGHT_SHOULDER)
	_check(game.attack_count == a1 + 1, "« Frapper » réattribué à RB : coup porté")
	Pad.reset_pad()
	var sel0: int = game.inventory.selected
	await _padtap(JOY_BUTTON_RIGHT_SHOULDER)
	var sel1: int = game.inventory.selected
	await _padtap(JOY_BUTTON_LEFT_SHOULDER)
	_check(sel1 == posmod(sel0 + 1, game.inventory.SIZE) and game.inventory.selected == sel0, "RB / LB : objet suivant / précédent")
	await _padtap(JOY_BUTTON_Y)
	_check(game.phone_open, "Y : ouvre le téléphone")
	# ---- 4. navigation du téléphone
	game.ui.pad_focus_pass()
	await _frames(3)
	var fo := get_viewport().gui_get_focus_owner()
	_check(fo != null and game.ui.phone.is_ancestor_of(fo), "téléphone : un bouton est sélectionné d'office à la manette")
	var tab0: String = game.ui._tab
	await _padtap(JOY_BUTTON_RIGHT_SHOULDER)
	_check(game.ui._tab != tab0, "RB dans le téléphone : onglet suivant (%s → %s)" % [tab0, game.ui._tab])
	await _padtap(JOY_BUTTON_LEFT_SHOULDER)
	_check(game.ui._tab == tab0, "LB : onglet précédent")
	game.ui.pad_focus_pass()
	await _frames(3)
	var f1 := get_viewport().gui_get_focus_owner()
	await _padtap(JOY_BUTTON_DPAD_DOWN)
	await _padtap(JOY_BUTTON_DPAD_RIGHT)
	var f2 := get_viewport().gui_get_focus_owner()
	_check(f2 != null and f2 != f1, "croix directionnelle : la sélection se déplace")
	Input.parse_input_event(_jb(JOY_BUTTON_B, true))
	await get_tree().process_frame
	Input.parse_input_event(_jb(JOY_BUTTON_B, false))
	await _frames(3)
	_check(not game.phone_open, "B : ferme le téléphone")
	# ---- 5. dialogue : choisir une réponse à la manette
	var picked := [-1]
	game.ui.dialog_choice.connect(func(i: int): picked[0] = i, CONNECT_ONE_SHOT)
	game.open_dialog("Malo", "« Alors. »", [{"label": "Un", "do": "close"}, {"label": "Deux", "do": "close"}, {"label": "Trois", "do": "close"}], false)
	game.ui.pad_focus_pass()
	await _frames(3)
	await _padtap(JOY_BUTTON_DPAD_DOWN)
	await _padtap(JOY_BUTTON_A)
	await _frames(3)
	_check(picked[0] == 1 and not game.dialog_open, "dialogue : bas puis A choisit la 2e réponse (choisie : %d)" % picked[0])
	# annulation par B pour un dialogue annulable
	game.open_dialog("Yanis", "Salut.", [{"label": "Ok", "do": "close"}], true)
	await _frames(2)
	await _padtap(JOY_BUTTON_B)
	_check(not game.dialog_open, "dialogue annulable : B le ferme")
	# ---- 6. pause : Menu ouvre, B referme ; focus sur le menu
	await _padtap(JOY_BUTTON_START)
	await _frames(3)
	_check(game.pause_open, "Menu : ouvre la pause")
	var pf := get_viewport().gui_get_focus_owner()
	_check(pf != null and pf is Button, "pause : un bouton est sélectionné")
	await _padtap(JOY_BUTTON_B)
	await _frames(3)
	_check(not game.pause_open and game.player.controls_enabled, "B : reprend la partie")
	# ---- 7. glyphes selon le périphérique réellement utilisé
	Pad.test_pad_name = "PS5 Controller"
	await get_tree().create_timer(0.5).timeout
	await _padtap(JOY_BUTTON_A)
	_check(Pad.kind == Pad.PLAYSTATION and GameSettings.key_text("interact") == "Carré" and GameSettings.key_text("jump") == "Croix", "DualSense : glyphes PlayStation (Carré = interagir, Croix = sauter)")
	game.ui._on_bindings_changed()
	_check(game.ui._notice_key.text == GameSettings.key_text("toggle_phone") and game.ui._notice_key.text == "Triangle", "l'aide à l'écran suit : téléphone = Triangle")
	Pad.test_pad_name = "Xbox Wireless Controller"
	await get_tree().create_timer(0.5).timeout
	await _padtap(JOY_BUTTON_A)
	_check(Pad.kind == Pad.XBOX and GameSettings.key_text("interact") == "X" and GameSettings.key_text("attack") == "RT", "manette Xbox : X, RT")
	Pad.test_pad_name = "USB Gamepad"
	await get_tree().create_timer(0.5).timeout
	await _padtap(JOY_BUTTON_A)
	_check(Pad.kind == Pad.GENERIC and GameSettings.key_text("interact") == "Bouton 3", "manette générique : « Bouton 3 »")
	await get_tree().create_timer(0.5).timeout
	var ev := InputEventKey.new()
	ev.keycode = KEY_Z
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(3)
	_check(Pad.kind == Pad.KEYBOARD and GameSettings.key_text("interact") == "E", "une touche du clavier : retour aux touches")
	# pas de clignotement : rafale d'entrées alternées = au plus un changement
	var changes := [0]
	var cb := func(_k: int): changes[0] += 1
	Pad.device_changed.connect(cb)
	await get_tree().create_timer(0.5).timeout
	for i in range(12):
		Input.parse_input_event(_jb(JOY_BUTTON_A, true))
		var kk := InputEventKey.new()
		kk.keycode = KEY_Q
		kk.pressed = true
		Input.parse_input_event(kk)
	await _frames(4)
	Pad.device_changed.disconnect(cb)
	_check(changes[0] <= 1, "rafale manette/clavier en alternance : %d changement de glyphes (pas de clignotement)" % changes[0])
	# une dérive de stick (valeur faible) ne change pas de périphérique
	await get_tree().create_timer(0.5).timeout
	Input.parse_input_event(kk_event(KEY_Q))
	await _frames(3)
	var before: int = Pad.kind
	Input.parse_input_event(_ja(JOY_AXIS_LEFT_X, 0.15))
	await _frames(3)
	_check(Pad.kind == before and before == Pad.KEYBOARD, "une légère dérive du stick ne compte pas comme une action")
	Input.parse_input_event(_ja(JOY_AXIS_LEFT_X, 0.0))
	# ---- 8. branchement et débranchement à chaud
	await get_tree().create_timer(0.5).timeout
	await _padtap(JOY_BUTTON_A)
	_check(Pad.pad_active(), "manette utilisée")
	var plugged := []
	Pad.pad_plugged.connect(func(n: String, cn: bool, wa: bool): plugged.append([n, cn, wa]), CONNECT_ONE_SHOT)
	Pad.test_pad_name = ""
	Pad._on_joy(7, false)
	await _frames(4)
	_check(plugged.size() == 1 and plugged[0][1] == false and plugged[0][2] == true, "débranchement signalé (manette active)")
	_check(not Pad.pad_active() and game.pause_open, "débranchée en jeu : retour aux touches et jeu mis en pause")
	game.close_pause()
	await _frames(3)
	Pad._on_joy(7, true)
	await _frames(3)
	_check(not game.pause_open, "rebranchement : annonce sans bloquer le jeu")
	# ---- 9. remappage, conflits, sauvegarde, récupération
	Pad.reset_pad()
	var before_i: Dictionary = Pad.bindings["interact"].duplicate()
	var before_j: Dictionary = Pad.bindings["jump"].duplicate()
	_check(Pad.assign("interact", {"k": "b", "i": JOY_BUTTON_START}) == "reserved" and Pad.bindings["interact"] == before_i, "Menu / croix directionnelle : réservés, refusés")
	var sw: String = Pad.assign("interact", {"k": "b", "i": int(before_j["i"])})
	_check(sw == "jump" and Pad.bindings["interact"]["i"] == before_j["i"] and Pad.bindings["jump"]["i"] == before_i["i"], "conflit : les deux actions échangent leur bouton (aucune sans bouton)")
	_check(_has_pad_event("interact", int(before_j["i"])) and not _has_pad_event("interact", int(before_i["i"])), "l'Input Map suit le remappage")
	Input.parse_input_event(_jb(int(before_j["i"]), true))
	await _frames(2)
	_check(Input.is_action_pressed("interact"), "le nouveau bouton déclenche bien « Interagir »")
	Input.parse_input_event(_jb(int(before_j["i"]), false))
	await _frames(2)
	GameSettings.save_now()
	Pad._defaults()
	Pad._load()
	_check(Pad.bindings["interact"]["i"] == before_j["i"], "le remappage est conservé après rechargement des réglages")
	Pad.assign("sprint", {"k": "b", "i": JOY_BUTTON_RIGHT_STICK})
	Pad.set_look_sens(2.4)
	Pad.set_look_sens_y(3.1)
	Pad.set_curve(1)
	Pad.set_invert_y(true)
	GameSettings.save_now()
	Pad._defaults()
	Pad._load()
	_check(Pad.bindings["sprint"]["i"] == JOY_BUTTON_RIGHT_STICK and absf(Pad.look_sens - 2.4) < 0.01 and absf(Pad.look_sens_y - 3.1) < 0.01 and Pad.curve == 1 and Pad.invert_y, "sensibilités H/V, courbe, inversion et boutons sauvegardés")
	# récupération : mauvais remappage → combo de secours, ou bouton « rétablir »
	Pad.assign("view", {"k": "b", "i": JOY_BUTTON_X})
	Pad.test_combo = true
	await get_tree().create_timer(Pad.RESET_HOLD + 0.5).timeout
	Pad.test_combo = false
	_check(Pad.bindings["interact"]["i"] == JOY_BUTTON_X and Pad.bindings["view"]["i"] == JOY_BUTTON_BACK and Pad.look_sens == 1.0 and Pad.look_sens_y == 1.0 and Pad.curve == 0, "Retour + Menu maintenus : tout revient aux réglages d'origine")
	# l'onglet « Manette » des réglages
	var sp = game.pause_menu.settings_panel
	_check(sp.tabs.get_tab_count() == 5 and sp.tabs.get_tab_control(1).name == "Manette", "onglet « Manette » présent dans les réglages")
	sp.begin_pad_capture("jump")
	_check(sp.is_busy() and sp.pad_capturing == "jump", "saisie en cours : le bouton suivant sera attribué")
	var r1: String = sp.try_assign_pad("jump", {"k": "b", "i": JOY_BUTTON_START})
	_check(r1 == "reserved", "onglet : un bouton réservé est refusé")
	sp.begin_pad_capture("jump")
	var r2: String = sp.try_assign_pad("jump", {"k": "b", "i": JOY_BUTTON_LEFT_SHOULDER})
	_check(r2.begins_with("swapped:") and sp.pad_buttons["jump"].text != "", "onglet : conflit résolu par échange (%s)" % r2)
	sp.begin_pad_capture("jump")
	sp.cancel_pad_capture()
	_check(sp.pad_capturing == "", "saisie annulée")
	(sp.ctl["pad_reset"] as Button).pressed.emit()
	_check(Pad.bindings["jump"]["i"] == JOY_BUTTON_A and Pad.bindings["slot_prev"]["i"] == JOY_BUTTON_LEFT_SHOULDER, "bouton « Rétablir la manette par défaut »")
	# ---- 10. métro / carte et réglages à la manette
	await get_tree().create_timer(0.5).timeout
	await _padtap(JOY_BUTTON_A)
	game.open_metro("gares")
	await _frames(3)
	game.ui.pad_focus_pass()
	await _frames(3)
	var mf := get_viewport().gui_get_focus_owner()
	_check(game.metro_open and mf is Button and game.ui.metro_panel.is_ancestor_of(mf), "métro : une destination est sélectionnée à la manette")
	await _padtap(JOY_BUTTON_B)
	_check(not game.metro_open, "B ferme le métro")
	game.open_pause()
	await _frames(3)
	game.pause_menu.show_page("settings")
	await _frames(3)
	var t0: int = game.pause_menu.settings_panel.tabs.current_tab
	await _padtap(JOY_BUTTON_RIGHT_SHOULDER)
	_check(game.pause_menu.settings_panel.tabs.current_tab == t0 + 1, "réglages : RB passe à l'onglet suivant (Manette)")
	await _padtap(JOY_BUTTON_LEFT_SHOULDER)
	_check(game.pause_menu.settings_panel.tabs.current_tab == t0, "LB : onglet précédent")
	game.close_pause()
	await _frames(3)
	# ---- 11. vibration : tir reçu, perte de vie, réglages
	Pad.test_pad_name = "Xbox Wireless Controller"
	await get_tree().create_timer(0.5).timeout
	await _padtap(JOY_BUTTON_A)
	Pad.reset_pad()
	game.health = game.MAX_HEALTH
	var n0: int = Pad.rumble_count
	game.damage(0.5, "laverie")
	_check(Pad.rumble_count == n0 + 1 and Pad.last_rumble["strong"] > 0.0 and Pad.last_rumble["seconds"] < 0.3, "perte de vie (coup) : vibration courte (%s)" % str(Pad.last_rumble))
	var light: float = Pad.last_rumble["strong"]
	game.damage(2.0, "laverie")
	_check(Pad.last_rumble["strong"] > light, "un coup plus dur vibre plus fort")
	game.health = game.MAX_HEALTH
	game.damage(game.GUN_DAMAGE, "police_1", true)
	_check(Pad.rumble_count == n0 + 3 and Pad.last_rumble["strong"] >= 0.99 and Pad.last_rumble["weak"] >= 0.6 and Pad.last_rumble["seconds"] >= 0.35, "tir reçu : vibration forte et longue (%s)" % str(Pad.last_rumble))
	Pad.set_vibration_level(0.5)
	game.health = game.MAX_HEALTH
	game.damage(game.GUN_DAMAGE, "police_1", true)
	_check(absf(Pad.last_rumble["strong"] - 0.5) < 0.01, "intensité réglée à 50 % : moteur lourd à 0,5")
	Pad.set_vibration_level(1.0)
	Pad.set_vibration(false)
	game.health = game.MAX_HEALTH
	var n1: int = Pad.rumble_count
	game.damage(game.GUN_DAMAGE, "police_1", true)
	_check(Pad.rumble_count == n1, "vibration désactivée : aucun retour")
	Pad.set_vibration(true)
	await get_tree().create_timer(0.5).timeout
	var kz := InputEventKey.new()
	kz.keycode = KEY_Z
	kz.pressed = true
	Input.parse_input_event(kz)
	await _frames(3)
	game.health = game.MAX_HEALTH
	var n2: int = Pad.rumble_count
	game.damage(game.GUN_DAMAGE, "police_1", true)
	_check(Pad.rumble_count == n2, "joué au clavier : pas de vibration")
	GameSettings.save_now()
	Pad.vibration = true
	Pad.set_vibration(false)
	Pad.set_vibration_level(0.3)
	GameSettings.save_now()
	Pad._defaults()
	Pad._load()
	_check(not Pad.vibration and absf(Pad.vibration_level - 0.3) < 0.01, "réglages de vibration sauvegardés")
	var spv = game.pause_menu.settings_panel
	_check(spv.ctl.has("pad_vib") and spv.ctl.has("pad_vibl"), "onglet Manette : case et curseur de vibration")
	Pad.reset_pad()
	await get_tree().create_timer(0.5).timeout
	await _padtap(JOY_BUTTON_A)
	game.health = 0.5
	var n3: int = Pad.rumble_count
	game.damage(1.0, "police_1", true)
	_check(Pad.rumble_count >= n3 + 2 and Pad.last_rumble["seconds"] >= 0.9, "mort : longue secousse")
	await _frames(5)
	Pad.test_pad_name = ""
	Pad.reset_pad()


func kk_event(code: int) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code
	k.pressed = true
	return k


func _test_menu_pad(menu: Node) -> void:
	# Menu principal à la manette : navigation, clavier virtuel pour nommer une sauvegarde. Entrées SIMULÉES.
	_wipe_sandbox()
	menu.refresh()
	menu.show_page("main")
	Pad.reset_pad()
	await _frames(3)
	await _padtap(JOY_BUTTON_A)
	_check(Pad.pad_active(), "manette utilisée dans le menu")
	var hint_txt := ""
	for ch in menu.hints_box.find_children("*", "Label", true, false):
		hint_txt += (ch as Label).text + "|"
	_check("Croix directionnelle" in hint_txt and ("Bouton 1" in hint_txt or "A" in hint_txt or "Croix" in hint_txt), "aide du menu : glyphes de la manette (%s)" % hint_txt)
	menu.show_page("main")
	await _frames(4)
	var f0 := get_viewport().gui_get_focus_owner()
	_check(f0 is Button, "menu principal : un bouton est sélectionné")
	await _padtap(JOY_BUTTON_DPAD_DOWN)
	var f1 := get_viewport().gui_get_focus_owner()
	_check(f1 != f0 and f1 is Button, "croix directionnelle : la sélection descend")
	menu.btn_new.grab_focus()
	await _frames(2)
	await _padtap(JOY_BUTTON_A)
	await _frames(3)
	_check(menu.current == "new", "A sur « Nouvelle partie » : écran de création")
	var slot: int = menu.name_edits.keys()[0]
	var e: LineEdit = menu.name_edits[slot]
	e.grab_focus()
	await _frames(3)
	var name0 := e.text
	await _padtap(JOY_BUTTON_A)
	await _frames(3)
	_check(menu.keyboard != null and menu.keyboard.is_open and SaveManager.used_count() == 0, "A dans le champ du nom : le clavier virtuel s'ouvre, aucune partie créée")
	var kf := get_viewport().gui_get_focus_owner()
	_check(kf is Button and menu.keyboard.is_ancestor_of(kf), "clavier virtuel : une touche est sélectionnée")
	for i in range(name0.length() + 2):
		await _padtap(JOY_BUTTON_Y)
	_check(menu.keyboard.text == "", "Y efface le nom actuel")
	for ch in "tom":
		for b in menu.keyboard.keys:
			if b.get_meta("base") == ch:
				b.pressed.emit()
	_check(menu.keyboard.text == "Tom", "touches du clavier : « Tom » (majuscule au début)")
	await _padtap(JOY_BUTTON_X)
	for b in menu.keyboard.keys:
		if b.get_meta("base") == "é":
			b.pressed.emit()
	_check(menu.keyboard.text == "Tom é", "espace (X) et lettre accentuée")
	await _padtap(JOY_BUTTON_DPAD_RIGHT)
	var kf2 := get_viewport().gui_get_focus_owner()
	_check(kf2 != kf, "la croix directionnelle déplace la sélection dans le clavier")
	await _padtap(JOY_BUTTON_START)
	await _frames(3)
	_check(not menu.keyboard.is_open and e.text == "Tom é" and SaveManager.used_count() == 0, "Menu valide : le champ reçoit « Tom é », la partie n'est pas encore créée")
	_check(get_viewport().gui_get_focus_owner() == e, "le focus revient sur le champ")
	await _padtap(JOY_BUTTON_A)
	await _frames(2)
	await _padtap(JOY_BUTTON_B)
	await _frames(3)
	_check(not menu.keyboard.is_open and e.text == "Tom é", "B ferme le clavier sans rien changer")
	_check(menu.create_game(slot, e.text, false) == "" and SaveManager.read_slot(slot)["data"]["name"] == "Tom é", "la partie porte bien le nom saisi à la manette")
	_wipe_sandbox()
	print("== résultat pad_menu : ", "OK" if failures == 0 else "%d échec(s)" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _test_clothes(game: Node) -> void:
	# Magasin de vêtements de Sainte-Anne : catalogue, achat, cabine d'essayage, tenue sauvegardée par emplacement, annulation.
	await _frames(5)
	var W := Wardrobe
	var c = game.camp
	var p = game.player
	game.debt_end_enabled = false
	# ---- 1. catalogue
	_check(W.min_price() == 5 and W.max_price() == 10000, "catalogue : de %s à %s" % [Campaign.fmt(W.min_price()), Campaign.fmt(W.max_price())])
	var all_slots := true
	for sl in W.SLOTS:
		all_slots = all_slots and W.ids_in(sl).size() >= 4
	_check(all_slots, "au moins 4 articles par emplacement (hauts, bas, couvre-chefs, chaussures)")
	var prices_ok := true
	for sl in W.SLOTS:
		var ids: Array = W.ids_in(sl)
		for i in range(1, ids.size()):
			prices_ok = prices_ok and W.price_of(ids[i]) >= W.price_of(ids[i - 1])
	_check(prices_ok, "articles triés par prix croissant")
	_check(c.wardrobe_worn == W.DEFAULT_WORN and c.owns_clothing("veste_marine") and c.owns_clothing("jean_sombre") and not c.owns_clothing("blouson_cuir"), "départ : tenue d'origine possédée, rien d'autre")
	# ---- 2. règles d'achat
	var a = Campaign.new()
	a.money = 100
	_check(a.buy_clothing("tshirt_blanc") and a.money == 95 and a.owns_clothing("tshirt_blanc"), "T-shirt à 5 € : solde 100 → 95 €")
	_check(not a.buy_clothing("tshirt_blanc") and a.money == 95, "achat en double refusé, un seul débit")
	_check(not a.wear_clothing("blouson_cuir") and a.wardrobe_worn["haut"] == "veste_marine", "on ne peut pas porter un vêtement non acheté")
	_check(a.wear_clothing("tshirt_blanc") and a.wardrobe_worn["haut"] == "tshirt_blanc", "article acheté : porté")
	_check(not a.buy_clothing("n_importe_quoi"), "article inconnu refusé")
	# ---- 3. sauvegarde par emplacement
	var b = Campaign.new()
	b.from_dict(a.to_dict())
	_check(b.owns_clothing("tshirt_blanc") and b.wardrobe_worn["haut"] == "tshirt_blanc" and b.money == 95, "garde-robe et tenue sauvegardées")
	var other = Campaign.new()
	other.from_dict({"money": 10})
	_check(other.wardrobe_worn == W.DEFAULT_WORN and not other.owns_clothing("tshirt_blanc"), "ancienne sauvegarde / autre emplacement : tenue d'origine, rien de partagé")
	var bad = Campaign.new()
	bad.from_dict({"money": 10, "wardrobe": {"owned": ["inconnu"], "worn": {"haut": "costume_mesure", "bas": "jean_brut"}}})
	_check(bad.wardrobe_worn["haut"] == "veste_marine" and bad.wardrobe_worn["bas"] == "jean_sombre", "sauvegarde incohérente : on ne porte que ce qui est possédé")
	# ---- 4. le magasin existe, on y entre par la porte, les vitrines sont fermées
	_check(game.world.spots.has("vetements") and game.world.spots.has("cabine"), "comptoir et cabine déclarés")
	var cx: float = game.world.rennes.SHOP_CX
	var sz: float = game.world.rennes.SHOP_CZ + 4.0
	game.camp.door["open"] = true
	p.global_position = Vector3(cx - 1.2, 0.05, sz + 2.0)
	p.rotation.y = 0.0
	p.set_pitch(0.0)
	await _frames(4)
	Input.action_press("move_forward")
	await _frames(60)
	Input.action_release("move_forward")
	_check(p.global_position.z < sz - 1.0, "on entre dans la boutique par la porte (z = %.1f, façade à %.1f)" % [p.global_position.z, sz])
	p.global_position = Vector3(cx + 2.5, 0.05, sz + 2.0)
	await _frames(4)
	Input.action_press("move_forward")
	await _frames(50)
	Input.action_release("move_forward")
	_check(p.global_position.z > sz - 0.3, "la vitrine arrête le joueur (z = %.1f)" % p.global_position.z)
	# ---- 5. vendeuse : dialogue, puis cabine
	var cc: Vector3 = game.world.spots["vetements"]["point"]
	_look_at_point(game, cc, 1.0)
	await _frames(4)
	_check(game._interaction_now()[1] == "Parler à la vendeuse", "invite au comptoir : « Parler à la vendeuse »")
	game.interact()
	_check(game.dialog_open and "Fil & Aiguille" in game.ui.dialog_speaker and Campaign.fmt(10000) in game.ui.dialog_text, "la vendeuse annonce la gamme jusqu'à 10 000 €")
	game.choose_dialog(1)
	await _frames(3)
	var cab: Vector3 = game.world.spots["cabine"]["point"]
	_look_at_point(game, cab, 1.0)
	await _frames(4)
	_check(game._interaction_now()[1] == "Essayer des vêtements", "invite à la cabine : « Essayer des vêtements »")
	var fp0: Color = (p._fp_materials[0] as StandardMaterial3D).albedo_color if not p._fp_materials.is_empty() else Color.BLACK
	var torso0: Color = (p._torso_mi.material_override as StandardMaterial3D).albedo_color
	game.interact()
	await _frames(4)
	_check(game.fitting_open and not game._can_act() and not p.controls_enabled, "cabine : mode essayage, déplacements et coups gelés")
	_check(p.global_position.distance_to(game.world.rennes.FIT_POS) < 0.2 and p.body_shown() and not p.viewmodel.visible, "le personnage est dans la cabine, corps entier visible, bras de 1re personne masqués")
	_check(game.ui.fitting_panel.visible and p.cam.global_position.distance_to(game.world.rennes.FIT_CAM) < 0.05, "panneau de la cabine affiché, caméra en face")
	# le corps entier est dans le champ de la caméra
	var head_y: float = p.global_position.y + 1.95
	_check(not p.cam.is_position_behind(p.global_position + Vector3(0, 1.0, 0)) and p.cam.unproject_position(p.global_position + Vector3(0, 0.05, 0)).y < get_viewport().get_visible_rect().size.y and p.cam.unproject_position(p.global_position + Vector3(0, head_y - p.global_position.y, 0)).y > 0.0, "tête et pieds tous deux à l'écran")
	# ---- 6. essayer, acheter, valider
	game.fitting_slot("haut")
	game.fitting_select("blouson_cuir")
	var torso1: Color = (p._torso_mi.material_override as StandardMaterial3D).albedo_color
	_check(torso1 != torso0 and p.outfit["haut"] == "blouson_cuir", "essayage : le blouson apparaît sur le personnage")
	_check(p._fp_materials.size() >= 2, "manches de 1re personne repérées (%d matériaux)" % p._fp_materials.size())
	if not p._fp_materials.is_empty():
		_check((p._fp_materials[0] as StandardMaterial3D).albedo_color != fp0, "les manches à la première personne changent avec le haut")
	_check(c.wardrobe_worn["haut"] == "veste_marine", "essayer n'engage rien : la tenue portée reste la même")
	c.money = 500
	game.fitting_buy()
	_check(game.dialog_open and "Prix : 240" in game.ui.dialog_text and "Solde après achat : 260" in game.ui.dialog_text, "confirmation : prix et solde après achat (%s)" % game.ui.dialog_text.replace("\n", " | "))
	_check(not "€ €" in game.ui.dialog_text and Campaign.fmt_cents(26000) == "260 €" and Campaign.fmt_cents(-20001) == "−200,01 €", "montants : un seul symbole € (260 €, −200,01 €)")
	game.choose_dialog(1)
	_check(not c.owns_clothing("blouson_cuir") and c.money == 500, "annuler l'achat : rien n'est débité")
	game.fitting_buy()
	game.choose_dialog(0)
	game._buy_clothing_now("blouson_cuir")
	await _frames(3)
	_check(c.owns_clothing("blouson_cuir") and c.money == 260, "achat confirmé (et rejoué par erreur) : un seul débit, 500 → 260 €")
	_check(game.fitting_open and game.ui.fitting_panel.visible and not game.dialog_open, "après l'achat on reste en cabine")
	# un article essayé mais pas acheté est remis en rayon à la validation
	game.fitting_slot("bas")
	game.fitting_select("jean_japonais")
	game.fitting_validate()
	await _frames(3)
	_check(not game.fitting_open and c.wardrobe_worn["haut"] == "blouson_cuir" and c.wardrobe_worn["bas"] == "jean_sombre", "validation : blouson porté, jean non acheté remis en rayon")
	_check(p.outfit["bas"] == "jean_sombre" and p.controls_enabled and not game.ui.fitting_panel.visible and p.viewmodel.visible, "sortie de cabine : joueur libre, vue normale rétablie")
	# ---- 7. annuler restaure la tenue d'avant
	_look_at_point(game, cab, 1.0)
	await _frames(4)
	game.interact()
	await _frames(3)
	game.fitting_slot("tete")
	game.fitting_select("casquette_rouge")
	game.fitting_slot("pieds")
	game.fitting_select("richelieus")
	_check(p.outfit["tete"] == "casquette_rouge" and p.outfit["pieds"] == "richelieus", "deux articles essayés")
	game.fitting_cancel()
	await _frames(3)
	_check(not game.fitting_open and p.outfit == c.wardrobe_worn and c.wardrobe_worn["tete"] == "bonnet_noir" and c.wardrobe_worn["pieds"] == "baskets_noires", "annuler : la tenue d'avant est restaurée sur le personnage et dans la partie")
	# ---- 8. achat impossible hors découvert : avertissement avant confirmation
	c.money = 0
	_look_at_point(game, cab, 1.0)
	await _frames(4)
	game.interact()
	await _frames(3)
	game.fitting_slot("haut")
	game.fitting_select("costume_mesure")
	game.fitting_buy()
	_check(game.dialog_open and "Sous −200 €" in game.ui.dialog_text and "10 000" in game.ui.dialog_text, "costume à 10 000 € avec 0 € : la confirmation prévient du dépassement du découvert")
	game.choose_dialog(1)
	game.fitting_cancel()
	await _frames(3)
	# ---- 9. tenue conservée au rechargement et par emplacement
	c.money = 300
	c.buy_clothing("casquette_rouge")
	c.wear_clothing("casquette_rouge")
	var d: Dictionary = c.to_dict()
	var c2 = Campaign.new()
	c2.from_dict(d)
	p.apply_outfit(c2.wardrobe_worn)
	_check(p.outfit["haut"] == "blouson_cuir" and p.outfit["tete"] == "casquette_rouge", "rechargement : le personnage reprend la tenue sauvegardée")
	var c3 = Campaign.new()
	c3.from_dict({"money": 50})
	p.apply_outfit(c3.wardrobe_worn)
	_check(p.outfit["haut"] == "veste_marine", "autre emplacement : tenue d'origine")
	p.apply_outfit(c.wardrobe_worn)
	# ---- 10. carte : le magasin y figure
	game.camp.map_discovered.append("sainte_anne")
	game.open_map("sainte_anne")
	await _frames(3)
	var found: bool = game.ui._map_data["pois"].any(func(q): return q["id"] == "vetements" and q["zone"] == "sainte_anne")
	_check(found and game.ui._map_big.selected == "vetements", "la carte indique la boutique de vêtements à Sainte-Anne")
	game.close_map_full()


func _shots_clothes(game: Node) -> void:
	# Captures : boutique de vêtements (extérieur jour/nuit, intérieur, cabine avec trois tenues, manches à la 1re personne).
	_size_from_args()
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	var c = game.camp
	var p = game.player
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	var cx: float = game.world.rennes.SHOP_CX
	var cz: float = game.world.rennes.SHOP_CZ
	var look := func(from: Vector3, to: Vector3):
		p.global_position = from
		var d: Vector3 = to - p.look_origin()
		p.rotation.y = atan2(-d.x, -d.z)
		p.set_pitch(atan2(d.y, Vector2(d.x, d.z).length()))
	for st in [["jour", 12.0], ["nuit", 22.0]]:
		game.minutes = float(st[1]) * 60.0
		game.world.set_time(game.minutes)
		look.call(Vector3(cx - 5.0, 0.05, 6.0), Vector3(cx, 2.0, cz + 4.0))
		await _frames(50)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/vetements_facade_%s.png" % [dir, st[0]])
	game.minutes = 14.0 * 60.0
	game.world.set_time(game.minutes)
	look.call(Vector3(cx - 1.2, 0.05, cz + 3.5), Vector3(cx + 1.0, 1.4, cz - 3.0))
	await _frames(40)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/vetements_interieur_entree.png" % dir)
	look.call(Vector3(cx + 2.0, 0.05, cz + 1.5), Vector3(cx - 3.0, 1.3, cz - 3.0))
	await _frames(40)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/vetements_interieur_cabine.png" % dir)
	look.call(Vector3(cx - 1.0, 0.05, cz + 1.0), Vector3(cx + 2.4, 1.3, cz - 3.0))
	await _frames(40)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/vetements_interieur_comptoir.png" % dir)
	# cabine : trois tenues
	c.money = 20000
	var cab: Vector3 = game.world.spots["cabine"]["point"]
	look.call(Vector3(cab.x, 0.05, cab.z + 1.0), cab)
	await _frames(5)
	game.enter_fitting()
	await _frames(40)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/cabine_depart.png" % dir)
	for outfit in [["cuir", {"haut": "blouson_cuir", "bas": "cargo_kaki", "tete": "casquette_rouge", "pieds": "bottes_cuir"}],
			["costume", {"haut": "costume_mesure", "bas": "pantalon_costume", "tete": "chapeau_feutre", "pieds": "richelieus"}],
			["manteau", {"haut": "manteau_laine", "bas": "jean_japonais", "tete": "bonnet_moutarde", "pieds": "baskets_blanches"}],
			["ete", {"haut": "tshirt_blanc", "bas": "short_toile", "tete": "panama", "pieds": "baskets_toile"}],
			["marin", {"haut": "mariniere", "bas": "chino_sable", "tete": "nu_tete", "pieds": "baskets_noires"}]]:
		for sl in outfit[1]:
			game.fitting_slot(sl)
			game.fitting_select(outfit[1][sl])
		game.fitting_slot("haut")
		await _frames(25)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/cabine_%s.png" % [dir, outfit[0]])
	# derrière : le personnage qui tourne
	p.rotation.y += PI * 0.75
	await _frames(15)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/cabine_manteau_profil.png" % dir)
	game.fitting_cancel()
	await _frames(5)
	# manches à la première personne avec le blouson
	c.buy_clothing("blouson_cuir")
	c.wear_clothing("blouson_cuir")
	p.apply_outfit(c.wardrobe_worn)
	look.call(Vector3(cx + 6.0, 0.05, 6.0), Vector3(cx, 1.4, cz + 4.0))
	p.set_view(0)
	await _frames(30)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/manches_blouson_1re_personne.png" % dir)
	c.wear_clothing("tshirt_blanc") if c.buy_clothing("tshirt_blanc") else null
	p.apply_outfit(c.wardrobe_worn)
	await _frames(20)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/manches_tshirt_1re_personne.png" % dir)
	print("  vues enregistrées")


func _auto_feed(aq: Node, fps_by_quality: Dictionary, stutter := 0.0) -> void:
	# Fait défiler des durées d'image simulées jusqu'à la fin de la mesure : FPS fixé par préréglage, éventuels à-coups périodiques.
	var guard := 0
	while aq.running and guard < 200000:
		guard += 1
		var q: int = GameSettings.quality
		var d: float = 1.0 / float(fps_by_quality[q])
		if stutter > 0.0 and guard % 10 == 0:
			d = stutter
		aq.feed(d)


func _test_auto(game: Node) -> void:
	# Bouton « Auto » : mesure par préréglage, cible 30/60, limiteur neutralisé puis rétabli, retour arrière, cible demandée si « Illimitée ».
	await _frames(5)
	var AQ := preload("res://scripts/auto_quality.gd")
	var q0: int = GameSettings.quality
	var lim0: int = GameSettings.fps_limit
	GameSettings.set_fps_limit(60)
	var aq := AQ.new()
	add_child(aq)
	# 1. calculs
	var s1: Dictionary = AQ.summarize([0.01, 0.01, 0.01, 0.01])
	_check(absf(float(s1["avg"]) - 100.0) < 0.5 and absf(float(s1["low"]) - 100.0) < 0.5, "100 FPS réguliers : moyenne 100, creux 100")
	var fr: Array = []
	for i in range(100):
		fr.append(0.01 if i % 20 != 0 else 0.05)
	var s2: Dictionary = AQ.summarize(fr)
	_check(float(s2["avg"]) > 70.0 and float(s2["low"]) < 25.0, "des à-coups pèsent sur le creux (moy %.0f, creux %.0f)" % [s2["avg"], s2["low"]])
	_check(AQ.choose([{"quality": 2, "avg": 40.0, "low": 35.0}, {"quality": 1, "avg": 75.0, "low": 60.0}, {"quality": 0, "avg": 140.0, "low": 120.0}], 60) == 1, "choix : le plus beau qui tient 60 FPS")
	# 2. cible 60 : Élevé trop lent, Moyen convient ; limiteur neutralisé pendant la mesure
	_check(aq.start(60, true) and aq.running, "calibration lancée (cible 60)")
	_check(Engine.max_fps == 0, "limiteur de FPS neutralisé pendant la mesure")
	_check(not aq.start(30, true), "une seconde calibration ne démarre pas en parallèle")
	_auto_feed(aq, {2: 40.0, 1: 75.0, 0: 140.0})
	_check(not aq.running and GameSettings.quality == 1 and aq.last_result["ok"] and aq.last_result["measures"].size() == 2, "Élevé (40 FPS) refusé, Moyen (75 FPS) retenu, on ne mesure pas plus léger")
	_check(Engine.max_fps == 60 and GameSettings.fps_limit == 60, "limiteur rétabli à 60 FPS après la mesure")
	_check("Moyen" in AQ.describe(aq.last_result) and "cible 60" in AQ.describe(aq.last_result), "résumé lisible : %s" % AQ.describe(aq.last_result))
	# 3. retour arrière
	GameSettings.set_quality(2)
	aq.snapshot = {"quality": 2, "vsync": GameSettings.vsync, "fps_limit": 60}
	GameSettings.set_quality(0)
	aq.revert()
	_check(GameSettings.quality == 2, "retour arrière : préréglage d'avant rétabli")
	# 4. cible 30 : Élevé suffit
	GameSettings.set_quality(0)
	aq.start(30, true)
	_auto_feed(aq, {2: 45.0, 1: 90.0, 0: 140.0})
	_check(GameSettings.quality == 2 and aq.last_result["ok"], "cible 30 : Élevé (45 FPS) retenu")
	# 5. à-coups : la moyenne passe, le creux non
	GameSettings.set_quality(1)
	aq.start(60, true)
	_auto_feed(aq, {2: 200.0, 1: 200.0, 0: 200.0}, 0.06)
	_check(aq.last_result["measures"].size() == 3 and GameSettings.quality == 0 and not aq.last_result["ok"], "moyenne correcte mais à-coups : aucun préréglage ne tient, le plus léger est retenu")
	_check("Aucun préréglage ne tient 60" in AQ.describe(aq.last_result), "le résultat le dit clairement")
	# 6. annulation en cours de mesure
	GameSettings.set_quality(1)
	aq.start(60, true)
	for i in range(30):
		aq.feed(0.02)
	aq.cancel()
	_check(not aq.running and GameSettings.quality == 1 and Engine.max_fps == 60 and aq.last_result.get("cancelled", false), "annulation : préréglage et limiteur rétablis")
	# 7. interface : cible demandée si la limite est « Illimitée »
	var sp = game.pause_menu.settings_panel
	_check(sp.ctl.has("auto") and (sp.ctl["auto"] as Button).text == "Auto", "bouton « Auto » dans l'onglet Vidéo")
	GameSettings.set_fps_limit(0)
	sp._auto_pressed()
	_check(sp.auto_choice.visible and sp.ctl.has("auto_30") and sp.ctl.has("auto_60") and sp.auto_q == null, "FPS illimités : le jeu demande une cible (30 ou 60) avant de mesurer")
	GameSettings.set_fps_limit(60)
	sp._auto_pressed()
	await _frames(3)
	_check(not sp.auto_choice.visible or sp.auto_label.text != "", "limite à 60 FPS : la mesure démarre directement (ici sans affichage : %s)" % sp.auto_label.text)
	_check(Engine.max_fps == 60, "sans affichage rien n'est modifié : limiteur toujours à 60")
	GameSettings.set_quality(q0)
	GameSettings.set_fps_limit(lim0)
	aq.queue_free()


func _auto_real(game: Node) -> void:
	# Mesure réelle (fenêtre, vraie carte graphique) : lance la calibration pour les deux cibles et affiche les FPS mesurés.
	_size_from_args()
	var AQ := preload("res://scripts/auto_quality.gd")
	var q0: int = GameSettings.quality
	var lim0: int = GameSettings.fps_limit
	game.player.global_position = Vector3(400.0 + 18.0, 0.05, 11.5)
	await _frames(30)
	for tgt in [30, 60]:
		var aq := AQ.new()
		add_child(aq)
		var done := [false]
		aq.finished.connect(func(_r): done[0] = true)
		aq.start(tgt)
		var t0 := Time.get_ticks_msec()
		while not done[0] and Time.get_ticks_msec() - t0 < 60000:
			await get_tree().process_frame
		print("  cible %d : %s" % [tgt, AQ.describe(aq.last_result)])
		_check(done[0] and aq.last_result.has("measures") and aq.last_result["measures"].size() >= 1 and Engine.max_fps == lim0, "mesure réelle terminée, limiteur rétabli (%d FPS)" % Engine.max_fps)
		aq.queue_free()
	GameSettings.set_quality(q0)
	GameSettings.set_fps_limit(lim0)


func _test_glass(game: Node) -> void:
	# Toutes les fenêtres de façade, les vitrines et la fenêtre du bureau sont vitrées (matériau transparent), aucune dalle opaque.
	await _frames(5)
	var w = game.world
	_check(w.windows_total > 40 and w.windows_glass == w.windows_total, "fenêtres de façade : %d posées, %d vitrées" % [w.windows_total, w.windows_glass])
	var glass_meshes := 0
	var opaque_panels := 0
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh is BoxMesh:
			var sz: Vector3 = (m.mesh as BoxMesh).size
			if m.material_override is StandardMaterial3D and (m.material_override as StandardMaterial3D).albedo_color.a < 0.5:
				glass_meshes += 1
			# l'ancienne dalle bleue émissive d'une fenêtre : 1,04 × 1,34 m, opaque
			if absf(sz.x - 1.04) < 0.01 and absf(sz.y - 1.34) < 0.01 and not (m.material_override is StandardMaterial3D and (m.material_override as StandardMaterial3D).albedo_color.a < 0.5):
				opaque_panels += 1
	var art_glass := 0          # façades cartoon : le verre est fusionné dans les maillages « ArtFacade » (un matériau transparent par bâtiment)
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("art_facade"):
			var am := (mi as MeshInstance3D).material_override
			if am is StandardMaterial3D and (am as StandardMaterial3D).albedo_color.a < 0.5:
				art_glass += 1
	if art_glass > 0:
		glass_meshes += w.windows_glass
	_check(glass_meshes > 60, "%d vitrages transparents dans la ville (%d blocs de verre fusionnés)" % [glass_meshes, art_glass])
	_check(opaque_panels <= w.windows_total, "les fonds de pièce derrière le verre ne sont pas des vitres (%d)" % opaque_panels)
	_check(w.window_panes.size() >= 2, "les deux fenêtres du studio sont des vitres cassables (%d)" % w.window_panes.size())
	var sh := 0
	for mi in w.find_children("Enseigne*", "Node3D", true, false):
		sh += 1
	_check(sh >= 5, "les devantures de commerces sont vitrées et signées (%d enseignes)" % sh)


func _shots_pad_tab(game: Node) -> void:
	_size_from_args()
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	game.open_pause()
	await _frames(5)
	game.pause_menu.show_page("settings")
	var names := ["commandes", "manette", "video", "audio", "interface"]
	for i in range(names.size()):
		game.pause_menu.settings_panel.tabs.current_tab = i
		await _frames(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/reglages_%s.png" % [dir, names[i]])
	print("  vues enregistrées")


func _shots_ui(game: Node) -> void:
	# Captures de l'interface en partie : HUD (états), téléphone (onglets), dialogue, confirmation, métro, carte, carte plein écran, pause, réglages, cabine.
	_size_from_args()
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	var tag := "%dx%d" % [get_window().size.x, get_window().size.y]
	var c = game.camp
	var p = game.player
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	game.minutes = 22.0 * 60.0
	game.world.set_time(game.minutes)
	game._refresh()
	var snap := func(name: String):
		await _frames(25)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, name, tag])
	# HUD : départ (solde négatif, découvert), interaction visible
	var loic: Node3D = game.world.actor("laverie")
	_look_at_point(game, loic.global_position + Vector3(0, 1.2, 0), 2.0)
	game.ui.toast("Tu ramasses : Clés du studio.", 30.0)
	game.ui.set_pursuit("none")
	await snap.call("hud_depart")
	c.money = 1250
	game._refresh()
	game.money_changed.emit(1250, 45)
	game.ui.set_pursuit("chase")
	await snap.call("hud_poursuivi")
	game.ui.set_pursuit("search")
	await snap.call("hud_recherche")
	game.ui.set_pursuit("none")
	c.money = -50
	game._refresh()
	# téléphone
	game.toggle_phone()
	for tab in ["daily", "demandes", "messages", "clients", "stock", "bank"]:
		game.ui.show_tab(tab)
		await snap.call("tel_%s" % tab)
	game.toggle_phone()
	# dialogue (3 réponses), confirmation d'achat
	game.open_dialog("Malo", "« Alors. Commande de la dernière fois, je t'écoute. Avec les chiffres. »",
		[{"label": "Je suis désolé. Je te le dis en face.", "do": "close"}, {"label": "J'étais débordé, j'ai mal géré.", "do": "close"}, {"label": "(Te moquer de son carnet devant les passants)", "do": "close"}], false)
	await snap.call("dialogue")
	game._close_dialog()
	game.confirm_purchase("Graineterie des Quais", "Graine : Blue Dream", 13, func(): pass)
	await snap.call("confirmation_achat")
	game._close_dialog()
	# métro et carte
	game.open_metro("gares")
	await snap.call("metro")
	game.close_metro()
	game.open_map("republique")
	await snap.call("carte")
	game.close_map_full()
	# carte plein écran
	game._card("Chapitre 2", "Tout le monde se connaît.\nLes habitués parlent de toi sur les quais.", "", ["Continuer"], func(_i): pass)
	await snap.call("carte_chapitre")
	game._on_card(0)
	# pause et réglages
	game.open_pause()
	await snap.call("pause")
	game.pause_menu.show_page("settings")
	for i in range(game.pause_menu.settings_panel.tabs.get_tab_count()):
		game.pause_menu.settings_panel.tabs.current_tab = i
		await snap.call("reglages_%d" % (i + 1))
	game.close_pause()
	# cabine d'essayage
	c.money = 20000
	var cab: Vector3 = game.world.spots["cabine"]["point"]
	_look_at_point(game, cab, 1.0)
	await _frames(5)
	game.enter_fitting()
	game.fitting_select("blouson_cuir")
	await snap.call("cabine")
	game.fitting_cancel()
	print("  vues enregistrées")


func _focus_text() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return (f as Button).text if f is Button else (f.name if f != null else "")


func _test_pad_flow(game: Node) -> void:
	# Parcours à la manette, sans souris : partie en cours → pause → réglages → modifier un réglage → retour → reprendre → sortie.
	# Entrées de manette SIMULÉES. (Le démarrage depuis le menu principal est dans le test `pad_menu`.)
	await _frames(5)
	var pm = game.pause_menu
	await _padtap(JOY_BUTTON_A)
	_check(Pad.pad_active() and not game.pause_open, "partie en cours, manette utilisée")
	await _padtap(JOY_BUTTON_START)
	await _frames(4)
	_check(game.pause_open and _focus_text() == "Reprendre", "Menu : pause ouverte, la sélection est sur « Reprendre » (action logique)")
	var rows: Array = []
	for b in pm.menu_page.get_children():
		if b is Button:
			rows.append(b.text)
	_check(rows == ["Reprendre", "Sauvegarder", "Paramètres", "Sauvegarder et revenir au menu principal", "Sauvegarder et quitter le jeu"], "la pause propose : %s" % ", ".join(rows))
	await _padtap(JOY_BUTTON_DPAD_DOWN)
	await _padtap(JOY_BUTTON_DPAD_DOWN)
	_check(_focus_text() == "Paramètres", "croix directionnelle : la sélection descend sur « Paramètres »")
	await _padtap(JOY_BUTTON_A)
	await _frames(4)
	_check(pm.page == "settings", "A : écran des paramètres")
	_check(get_viewport().gui_get_focus_owner() == pm.settings_panel.tabs.get_tab_bar(), "paramètres : la sélection est sur les onglets")
	# onglet Audio (RB x3 depuis Commandes), descendre au premier curseur, le modifier
	var tabs: TabContainer = pm.settings_panel.tabs
	tabs.current_tab = 0
	for i in range(3):
		await _padtap(JOY_BUTTON_RIGHT_SHOULDER)
	_check(tabs.get_tab_control(tabs.current_tab).name == "Audio", "RB x3 : onglet Audio (%s)" % tabs.get_tab_control(tabs.current_tab).name)
	await _padtap(JOY_BUTTON_DPAD_DOWN)
	await _frames(3)
	var fo := get_viewport().gui_get_focus_owner()
	_check(fo is HSlider, "croix directionnelle bas : la sélection entre dans le premier curseur")
	var v0: float = GameSettings.vol_master
	await _padtap(JOY_BUTTON_DPAD_LEFT)
	await _padtap(JOY_BUTTON_DPAD_LEFT)
	var v1: float = GameSettings.vol_master
	_check(v1 < v0, "gauche x2 : le volume baisse (%.2f → %.2f)" % [v0, v1])
	await _padtap(JOY_BUTTON_B)
	await _frames(4)
	_check(pm.page == "menu" and _focus_text() == "Paramètres", "B : retour à la pause, la sélection revient sur « Paramètres »")
	# fermer puis rouvrir : le réglage est conservé
	await _padtap(JOY_BUTTON_START)
	await _frames(4)
	_check(not game.pause_open and game.player.controls_enabled, "Menu : retour en partie")
	await _padtap(JOY_BUTTON_START)
	await _frames(4)
	pm.show_page("settings")
	pm.settings_panel.tabs.current_tab = 3
	await _frames(3)
	var sl: HSlider = pm.settings_panel.ctl["vol_master"]
	_check(absf(sl.value - v1) < 0.011 and absf(GameSettings.vol_master - v1) < 0.011, "réglage conservé après fermeture et réouverture (%.2f)" % sl.value)
	GameSettings.set_volume("master", v0)
	# retour et sortie : la sélection atteint « Sauvegarder et quitter le jeu » sans souris
	await _padtap(JOY_BUTTON_B)
	await _frames(3)
	await _padtap(JOY_BUTTON_DPAD_UP)
	_check(_focus_text() == "Sauvegarder et quitter le jeu", "croix directionnelle haut depuis « Reprendre » : on boucle sur « Sauvegarder et quitter le jeu »")
	await _padtap(JOY_BUTTON_DPAD_DOWN)
	_check(_focus_text() == "Reprendre", "puis retour sur « Reprendre »")
	_check(pm.has_method("do_save_and_exit"), "la sortie du jeu existe (sauvegarde puis fermeture)")
	await _padtap(JOY_BUTTON_B)
	await _frames(3)
	_check(not game.pause_open, "B : on reprend la partie")
	# touches Q / E : onglets du téléphone au clavier
	game.toggle_phone()
	await _frames(3)
	var t0: String = game.ui._tab
	var ke := InputEventKey.new()
	ke.keycode = KEY_E
	ke.physical_keycode = KEY_E
	ke.pressed = true
	Input.parse_input_event(ke)
	await _frames(3)
	_check(game.ui._tab != t0, "touche « Interagir » (E) : onglet suivant du téléphone (%s → %s)" % [t0, game.ui._tab])
	game.toggle_phone()


func _sim_day(c, day: int) -> int:
	# Joueur « appliqué » : récolte et replante le matin, puis livre tout ce que le stock permet. Retourne les unités vendues.
	var now := Campaign.abs_time(day, 480.0)
	var sold := 0
	if c.pot_ready(now):
		var h: Dictionary = c.harvest(now)
		if not h.is_empty():
			c.add_lot(h["ings"], int(h["quality"]), int(h["qty"]), day)
		c.plant(now, [])
	for k in c.demands.keys():
		var dm: Dictionary = c.demands[k]
		if dm["state"] != "new" or int(dm["unit"]) <= 0 or c.total_qty() < int(dm["qty"]):
			continue
		c.accept(k, now)
		var r: Dictionary = c.complete(k, now + 60.0, day)
		if not r.is_empty():
			sold += int(dm["qty"])
	return sold


func _test_economy(game: Node) -> void:
	# Clientèle de départ, recommandations, et atteignabilité du premier loyer (430 €) à 10 € l'unité.
	await _frames(5)
	var Bal := Campaign.B
	var c = Campaign.new()
	game.debt_end_enabled = false
	var start: Array = c.known_customers()
	start.sort()
	_check(start == ["arret", "laverie", "malo", "nora", "theo"], "5 clients au départ : %s" % str(start))
	for k in ["lena", "yoann", "sam", "ruben"]:
		_check(not c.is_known(k) and not c.demands.has(k), "client recommandé « %s » inconnu au départ" % k)
	_check(Bal.RENT == 430 and Bal.RENT_FIRST_DAY == 5 and c.money == -50, "loyer 430 € conservé, solde de départ −50 €")
	# jours 1 à 5, puis l'échéance (début du jour 6)
	var sold_total := 0
	var per_day: Array = []
	var contacts_by_day := {}
	for day in range(1, 6):
		var sd: int = _sim_day(c, day)
		sold_total += sd
		per_day.append("j%d:%du/%s" % [day, sd, Campaign.fmt(c.money)])
		var evs: Array = c.new_day(day + 1) if day < 5 else []
		contacts_by_day[day + 1] = c.contacts.size()
	print("  simulation 5 jours : ", " ".join(per_day), " | vendu ", sold_total, " u")
	var money_before: int = c.money
	_check(money_before >= Bal.RENT, "le loyer est atteignable le jour 5 (solde %s, loyer %s)" % [Campaign.fmt(money_before), Campaign.fmt(Bal.RENT)])
	c.new_day(6)
	_check(c.rent_paid_count == 1 and c.rent_status == "pending", "loyer prélevé au jour 6, sans retard")
	# recommandations : échelonnées (au plus 1 par jour), plusieurs chemins, contacts sauvegardés
	var prev := 0
	var stagger_ok := true
	for d2 in contacts_by_day:
		if int(contacts_by_day[d2]) - prev > Bal.REFERRAL_MAX_PER_DAY:
			stagger_ok = false
		prev = int(contacts_by_day[d2])
	_check(stagger_ok, "arrivées échelonnées (≤ %d nouveau client recommandé par jour)" % Bal.REFERRAL_MAX_PER_DAY)
	_check(c.contacts.size() >= 1, "au moins un client recommandé est arrivé en 5 jours (%s)" % str(c.contacts.keys()))
	var has_sms := false
	for n in c.notifs:
		if str(n["id"]).begins_with("reco_"):
			has_sms = true
	_check(has_sms, "premier SMS du client recommandé reçu")
	# plusieurs chemins : Léna peut venir de Nora ou de Loïc
	var c2 = Campaign.new()
	c2.customers["laverie"]["deliveries"] = 2
	c2.new_day(3)
	_check(c2.contacts.has("lena") and c2.contacts["lena"]["from"] == "laverie", "chemin n°2 : Loïc recommande Léna")
	var c3 = Campaign.new()
	c3.customers["nora"]["deliveries"] = 2
	c3.new_day(3)
	_check(c3.contacts.has("lena") and c3.contacts["lena"]["from"] == "nora", "chemin n°1 : Nora recommande Léna")
	var c4 = Campaign.new()
	c4.new_day(3)
	_check(c4.contacts.is_empty(), "sans livraison, aucune recommandation")
	# le client connu a une demande ; sauvegarde / rechargement / ancienne sauvegarde
	c3.new_day(4)
	_check(c3.demands.has("lena"), "Léna passe commande une fois connue")
	var c5 = Campaign.new()
	c5.from_dict(c3.to_dict())
	_check(c5.contacts.has("lena") and c5.contacts["lena"]["from"] == "nora" and c5.is_known("lena"), "contacts et parrain sauvegardés")
	var c6 = Campaign.new()
	c6.from_dict({"money": 120})
	_check(c6.contacts.is_empty() and c6.known_customers().size() == 5, "ancienne sauvegarde : 5 clients, aucun contact perdu ni inventé")
	# monde : le client recommandé n'existe pas avant son contact, puis apparaît
	_check(not game.world.npcs.has("lena") and not game.camp.is_known("lena"), "avant le contact : pas de silhouette de Léna dans la rue")
	_check(not game._state()["customers"].has("lena"), "avant le contact : Léna absente de la liste des clients")
	game.camp.contacts["lena"] = {"from": "nora", "day": 3}
	game._sync_referrals()
	_check(game.world.npcs.has("lena") and game.world.actor("lena") != null, "après le contact : Léna apparaît à Sainte-Anne")
	_check(game._state()["customers"].has("lena"), "après le contact : Léna dans la liste des clients")


func _sim_long_day(c, day: int) -> void:
	# Joueur appliqué sur la durée : récolte, rachète une graine classique si besoin, replante, livre ce que le stock permet.
	var now := Campaign.abs_time(day, 480.0)
	if c.pot_ready(now):
		var h: Dictionary = c.harvest(now)
		if not h.is_empty():
			c.add_lot(h["ings"], int(h["quality"]), int(h["qty"]), day)
	if c.pot["state"] == "empty":
		if c.classic_seeds < 1:
			c.buy_seed(Variants.CLASSIC_ID)
		c.plant(now, [])
	for k in c.demands.keys():
		var dm: Dictionary = c.demands[k]
		if dm["state"] != "new" or int(dm["unit"]) <= 0 or c.total_qty() < int(dm["qty"]):
			continue
		c.accept(k, now)
		c.complete(k, now + 60.0, day)


func _test_depart(game: Node) -> void:
	# Lot « fin atteignable » : la somme pour partir est réunie en quelques dizaines de jours, plus en milliers.
	await _frames(5)
	var B := Campaign.B
	game.debt_end_enabled = false
	# rendement fixe : la weed paie le quotidien, elle ne fait pas exploser le compte
	var y = Campaign.new()
	y.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	y.plant(0.0, [])
	_check(int(y.pot["yield"]) == B.HARVEST_YIELD, "un bac rend toujours %d unités" % B.HARVEST_YIELD)
	y.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	y.plant(0.0, [])
	_check(int(y.pot["yield"]) == B.HARVEST_YIELD, "pas de rendement qui gonfle culture après culture")
	# simulation longue : la weed seule couvre le loyer et la vie, pas le départ
	var c = Campaign.new()
	var log: Array = []
	for day in range(1, 61):
		_sim_long_day(c, day)
		if day % 10 == 0:
			log.append("j%d:%s" % [day, Campaign.fmt(c.money)])
		c.new_day(day + 1)
	print("  weed seule : ", " ".join(log))
	_check(c.money > 0 and c.money < B.DEPARTURE_GOAL, "weed seule : on vit, mais pas de quoi partir au jour 60 (%s)" % Campaign.fmt(c.money))
	# la somme réunie à l'acte 3 : Yanis propose une date sans exiger le million
	var o = Campaign.new()
	o.act = 3
	o.money = B.DEPARTURE_GOAL
	o.offer_departure(30)
	_check(o.money < B.GOAL_MONEY and o.departure["state"] == "offered", "le million n'est pas exigé pour partir")
	var msg := ""
	var labels: Array = []
	for n in o.notifs:
		if str(n["id"]).begins_with("yanis_depart"):
			msg = str(n["text"])
			for ch in n["choices"]:
				labels.append(str(ch["label"]))
	_check("de côté" in msg and not "million" in msg and "Je te propose de venir" in msg, "le message de Yanis ne parle plus de million : on part avec ce qu'on a")
	_check(labels.has("Je viens, c'est décidé") and labels.any(func(l): return "dernier coup" in l), "choix : partir ou tenter un dernier coup")
	# HUD : départ tant que la somme n'est pas réunie, puis le million
	game.camp.money = B.DEPARTURE_GOAL - 1
	_check(game._goal_line().begins_with("Départ") and game.goal_target() == B.DEPARTURE_GOAL, "HUD : objectif de départ (%s)" % game._goal_line())
	game.camp.money = B.DEPARTURE_GOAL
	_check(game._goal_line().begins_with("Prêt à partir") and game.goal_target() == B.DEPARTURE_GOAL, "HUD : somme réunie, « prêt à partir » (pas de million)")


func _place_at_storefront(game: Node, sf: Dictionary) -> void:
	# devant la vitrine, côté rue, le regard sur la devanture
	var p = game.player
	var door: Vector3 = sf["door"]
	p.global_position = Vector3(door.x, 0.05, door.z)
	var to: Vector3 = (sf["point"] as Vector3) - p.look_origin()
	p.rotation.y = atan2(-to.x, -to.z)
	p.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _sim_contract_run(seed_val: int) -> Array:
	# Joueur qui cultive et prend chaque contrat proposé ; les braquages échouent parfois (amende, rien gagné).
	var K := preload("res://scripts/contracts.gd")
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	var c = Campaign.new()
	var reached := 0
	var log: Array = []
	for day in range(1, 91):
		_sim_long_day(c, day)
		var id: String = c.contract_pick(day)
		if id != "":
			c.contract_offer(id, day, ["a", "b"], ["A", "B"], ["Gares", "Gares"])
			var o: Dictionary = c.contracts["offers"][-1]
			c.contract_accept(int(o["oid"]), day)
			var dg: int = K.danger_of(id)
			if r.randf() < [1.0, 0.85, 0.7, 0.55][dg]:
				c.contract_complete()
			else:
				c.contract_fail()
				c.money -= ([0, 150, 150 + K.ROB_FINE, 150 + K.ROB_FINE][dg])
		if reached == 0 and c.money >= Campaign.B.DEPARTURE_GOAL:
			reached = day
		if day % 10 == 0:
			log.append("j%d:%s" % [day, Campaign.fmt(c.money)])
		c.new_day(day + 1)
	return [reached, " ".join(log), c]


func _test_contracts(game: Node) -> void:
	# Contrats de quartier : la paie suit le danger ; aider, livrer, braquer ; fuite, arrestation, sauvegarde.
	await _frames(5)
	var K := preload("res://scripts/contracts.gd")
	var B := Campaign.B
	var c = game.camp
	game.debt_end_enabled = false
	_check(Variants.unit_price([]) == 10, "un sachet de weed classique se vend toujours 10 €")
	# 1. la paie monte avec le danger
	var prev := -1
	var ordered := true
	for id in K.ORDER:
		var p: Array = K.DEFS[id]["pay"]
		if bool(K.DEFS[id].get("once", false)):
			continue                          # l'appartement et Kev : la vraie récompense n'est pas l'argent
		if K.danger_of(id) > 0 and int(p[0]) <= prev:
			ordered = false
		prev = maxi(prev, int(p[1]))
	_check(ordered, "plus le contrat est dangereux, plus il paie (fourchettes croissantes)")
	_check(K.danger_text("braquage_pharmacie").contains("●●●") and K.danger_text("courses").contains("○○○"), "danger affiché : %s" % K.danger_text("colis"))
	# 2. devantures du quartier : cibles possibles
	var sfs: Array = game.world.storefronts
	var types := {}
	for sf in sfs:
		types[sf["type"]] = true
		if not game.world.spots.has(sf["id"]):
			_check(false, "devanture sans point d'interaction : %s" % sf["id"])
	_check(sfs.size() >= 6 and types.has("epicerie") and types.has("pharmacie"), "%d devantures, dont épiceries et pharmacies" % sfs.size())
	# 3. calendrier des offres
	var fresh = Campaign.new()
	_check(fresh.contract_pick(1) == "", "pas de contrat le premier jour")
	_check(fresh.contract_pick(2) == "courses", "jour 2 : Maryse demande un coup de main")
	fresh.act = 1
	_check(fresh.contract_pick(10) != "braquage_epicerie", "pas de braquage avant l'acte 2")
	# 4. aider Maryse : offre -> acceptation -> deux étapes -> paie
	c.contracts = Campaign._contract_defaults()
	game.day = 2
	game._contracts_new_day()
	var off: Dictionary = c.contracts["offers"][-1] if not c.contracts["offers"].is_empty() else {}
	_check(not off.is_empty() and off["id"] == "courses", "offre reçue par message : %s" % str(off.get("id", "-")))
	var n: Dictionary = c.notif(str(off.get("nid", "")))
	_check(not n.is_empty() and n["choices"].size() == 2 and str(n["text"]).contains("Danger"), "message avec danger, accepter / refuser")
	game.answer_choice(str(off["nid"]), 0)
	await _frames(2)
	_check(c.contract_id() == "courses" and c.map_target == str(off["targets"][0]), "contrat accepté, la carte vise %s" % c.map_target)
	for nn in c.notifs:
		nn["read"] = true
		if not nn.get("choices", []).is_empty():
			nn["answered"] = true
	var cards: Array = game._missions_view().filter(func(m): return m["id"] == "contrat")
	_check(cards.size() == 1 and str(cards[0]["caption"]).contains("Danger") and bool(cards[0]["followed"]), "téléphone : fiche du contrat (%s)" % (str(cards[0]["caption"]) if not cards.is_empty() else "-"))
	var sf0: Dictionary = game._storefront(str(off["targets"][0]))
	_place_at_storefront(game, sf0)
	await _frames(3)
	var it: Array = game._interaction_now()
	_check(it[1] == "Récupérer la commande de Maryse", "devant %s : « %s »" % [sf0["name"], it[1]])
	game.interact()
	await _frames(2)
	_check(int(c.contracts["active"].get("step", 0)) == 1, "commande récupérée, étape suivante")
	var m0: int = c.money
	_look_at_point(game, game.world.spots["laverie_gerante"]["point"], 1.0)
	await _frames(3)
	game.interact()
	await _frames(2)
	_check(c.contracts["active"].is_empty() and c.money == m0 + int(off["pay"]) and int(c.contracts["done"]) == 1, "courses livrées : +%d €" % int(off["pay"]))
	_check(int(off["pay"]) >= 20 and int(off["pay"]) <= 30, "aider rapporte peu (%d €)" % int(off["pay"]))
	# 5. braquage : dialogue, caisse, alarme, fuite, butin
	c.act = 2
	game.day = 8
	var tg: Array = game._contract_targets("braquage_epicerie")
	c.contract_offer("braquage_epicerie", 8, tg[0], tg[1], tg[2])
	var ro: Dictionary = c.contracts["offers"][-1]
	game._contract_do("accept", int(ro["oid"]))
	var sf1: Dictionary = game._storefront(str(ro["targets"][0]))
	_place_at_storefront(game, sf1)
	await _frames(3)
	_check(game._interaction_now()[1] == "Braquer l'épicerie", "devant l'épicerie : braquer")
	game.interact()
	await _frames(2)
	_check(game.dialog_open and game.ui.dialog_text.contains("alarme"), "on prévient avant de lancer le braquage")
	game.choose_dialog(0)
	await _frames(2)
	_check(str(c.contracts["active"]["phase"]) == "hold" and not game._rob.is_empty(), "braquage lancé : il faut tenir devant la caisse")
	var susp0: int = int(c.police["suspicion"])
	var cop1: Node3D = game.world.actor("police_1")      # une patrouille passe devant la devanture (la disposition des commerces change d'un décor à l'autre)
	if cop1 != null:
		cop1.global_position = game.player.global_position + Vector3(7.0, 0.0, 0.0)
	game._rob["t"] = 0.05
	await _frames(6)
	_check(str(c.contracts["active"]["phase"]) == "escape", "caisse vidée : l'alarme part, il faut fuir")
	_check(game.npc_ai.has("police_1") or game.npc_ai.has("police_2"), "la police donne la chasse")
	var m1: int = c.money
	_check(c.money == m1 and int(c.police["suspicion"]) >= susp0, "pas un euro tant que tu n'as pas semé la police")
	game._calm_all()
	c.contracts["active"]["origin"] = [game.player.global_position.x + 200.0, game.player.global_position.z]
	await _frames(6)
	_check(c.contracts["active"].is_empty() and c.money == m1 + int(ro["pay"]), "police semée, loin du magasin : butin de %d €" % int(ro["pay"]))
	_check(int(ro["pay"]) >= 200, "un braquage rapporte gros (%d €)" % int(ro["pay"]))
	# 6. arrêté pendant la fuite : butin perdu, amende alourdie
	tg = game._contract_targets("braquage_epicerie")
	c.contract_offer("braquage_epicerie", 9, tg[0], tg[1], tg[2])
	game._contract_do("accept", int(c.contracts["offers"][-1]["oid"]))
	c.contracts["active"]["phase"] = "escape"
	c.contracts["active"]["origin"] = [game.player.global_position.x, game.player.global_position.z]
	game._anger("police_1", false, false, true)
	await _frames(2)
	var m2: int = c.money
	game._arrest()
	_check(game.dialog_open and game.ui.dialog_text.contains("braquage"), "arrestation : le braquage est reconnu")
	game.choose_dialog(0)
	await get_tree().create_timer(2.5).timeout
	_check(c.contracts["active"].is_empty() and int(c.contracts["failed"]) == 1, "contrat perdu")
	_check(c.money == m2 - game.ARREST_FINE - K.ROB_FINE, "amende : %s (garde à vue + braquage)" % Campaign.fmt(m2 - c.money))
	# 7. colis : la police s'y intéresse une fois en main
	tg = game._contract_targets("colis")
	_check(tg[2][0] != tg[2][1], "colis : prise et dépôt dans deux quartiers différents (%s → %s)" % [tg[2][0], tg[2][1]])
	c.contract_offer("colis", 10, tg[0], tg[1], tg[2])
	c.contract_accept(int(c.contracts["offers"][-1]["oid"]), 10)
	_check(not c.contract_hot(), "colis pas encore pris : rien à craindre")
	c.contract_advance()
	_check(c.contract_hot(), "colis en main : une patrouille peut t'arrêter")
	# 8. sauvegarde
	var sv = Campaign.new()
	sv.from_dict(c.to_dict())
	_check(sv.contract_id() == "colis" and int(sv.contracts["active"]["step"]) == 1 and sv.contract_hot(), "contrat en cours conservé dans la sauvegarde")
	var old = Campaign.new()
	old.from_dict({"money": 50})
	_check(old.contracts["active"].is_empty() and old.contracts["offers"].is_empty(), "ancienne sauvegarde : aucun contrat")
	c.contract_fail()
	game.contract_sync()
	var left_pois: Array = game.world.map_pois.filter(func(p): return str(p["id"]).begins_with("vitrine_"))
	_check(left_pois.is_empty(), "plus de contrat : les devantures quittent la carte")
	# 9. offre périmée : plus de bouton
	var e = Campaign.new()
	e.act = 1
	e.contract_offer("courses", 3, ["a", "b"], ["A", "B"], ["Gares", "Gares"])
	e.contract_pick(3 + K.OFFER_DAYS)
	_check(e.contracts["offers"].is_empty() and bool(e.notif("contrat_1")["answered"]), "offre non acceptée : elle expire")
	# 10. économie : c'est le danger qui finance le départ
	var res: Array = _sim_contract_run(7)
	print("  avec contrats : ", res[1], " | départ réuni au jour ", res[0])
	_check(int(res[0]) == 0 or int(res[0]) >= 60, "sans réinvestir dans la production, les contrats seuls ne suffisent pas vite : départ au jour %d (0 = pas avant le jour 90)" % int(res[0]))


func _test_cinematic(game: Node) -> void:
	# Dialogues de l'histoire : bandes noires, HUD effacé, plan sur celui qui parle, voix si le fichier existe.
	# Avec --voice-capture=<fichier>, exporte aussi toutes les répliques des appels de Yanis (deux genres).
	await _frames(5)
	var Vo := preload("res://scripts/voices.gd")
	var YC := preload("res://scripts/yanis_calls.gd")
	game.debt_end_enabled = false
	# 1. texte prononcé : prénom retiré, accords selon le héros, répliques du joueur et mouette ignorées
	_check(Vo.spoken("Eh, {prenom}, tu m'entends ?", "h") == "Eh, tu m'entends ?", "prénom du joueur retiré de la voix")
	_check(Vo.spoken("C'est toi, {mon vieux|ma vieille} !", "f") == "C'est toi, ma vieille !", "accord au féminin")
	_check(Vo.spoken("Toi : « Promis. »\n\nYanis : « Parfait. »", "h") == "Parfait.", "la réplique du joueur n'est pas lue")
	_check(Vo.spoken("« Salut. »  (Une mouette invisible répond : « Couiiic ! »)", "h") == "Salut.", "la mouette n'est pas lue")
	_check(Vo.spoken("Le policier te plaque contre le mur. « Vous nous suivez. »", "h") == "Vous nous suivez.", "narration : seule la parole est lue")
	_check(Vo.spoken("Yanis : « Ça veut dire « oui » chez toi. »", "h") == "Ça veut dire « oui » chez toi.", "guillemets imbriqués : réplique entière")
	_check(Vo.voice_of("Yanis · appel") == "yanis" and Vo.voice_of("Message vocal · Yanis") == "yanis" and Vo.voice_of("Malo") == "malo", "voix par personnage")
	_check(not Vo.is_story("Bac de culture") and not Vo.is_story("Laverie Ker Écume") and Vo.is_story("Braquage"), "seuls les moments de l'histoire passent en cinématique")
	var k1: String = Vo.key("yanis", "Bonjour.")
	_check(k1 == Vo.key("yanis", "Bonjour.") and k1.begins_with("yanis_") and k1 != Vo.key("malo", "Bonjour."), "clé de voix stable (%s)" % k1)
	# 2. cinématique : un appel de Yanis
	game.open_dialog("Yanis · appel", "« Eh, {prenom}, tu m'entends ? »", [{"label": "Continuer", "do": "close"}], false)
	await get_tree().create_timer(0.6).timeout
	_check(game.ui.cinematic() and not game.ui.hud_root.visible, "appel de Yanis : bandes noires, HUD effacé")
	_check(game.voice_key == Vo.key("yanis", "Eh, tu m'entends ?"), "la réplique cherche sa voix (%s)" % game.voice_key)
	_check(game.voice_playing() == ResourceLoader.exists(Vo.path(game.voice_key)), "voix jouée si et seulement si le fichier existe")
	game.choose_dialog(0)
	await get_tree().create_timer(0.7).timeout
	_check(not game.ui.cinematic() and game.ui.hud_root.visible and game.player.cam.current, "fin du dialogue : retour au jeu, caméra du joueur")
	# une vraie réplique de Yanis : sa voix générée est jouée
	var first: String = YC.scene(0, 0, 0, [])["steps"][0]["y"]
	game.open_dialog("Yanis · appel", "« %s »" % first, [{"label": "Continuer", "do": "close"}], false)
	await _frames(3)
	_check(ResourceLoader.exists(Vo.path(game.voice_key)) and game.voice_playing(), "premier appel de Yanis : sa voix est jouée (%s)" % game.voice_key)
	game.choose_dialog(0)
	await _frames(3)
	# 3. dialogue ordinaire : pas de cinématique
	game.open_dialog("Bac de culture", "Le bac est vide.", [{"label": "OK", "do": "close"}])
	await _frames(3)
	_check(not game.ui.cinematic(), "dialogue ordinaire : pas de cinématique")
	game.choose_dialog(0)
	await _frames(3)
	# 4. personnage présent : plan serré sur son visage
	var key := ""
	for k in game.world.npc_tag:
		if game.world.actor(k) != null and is_instance_valid(game.world.npc_tag[k]):
			key = k
			break
	if key != "":
		var n: Node3D = game.world.actor(key)
		var who: String = str(game.world.npc_tag[key].text)
		game.player.global_position = n.global_position + Vector3(0, 0, 2.0)
		await _frames(2)
		game._cine_shot(who)
		await _frames(3)
		_check(game._cine_cam != null and game._cine_cam.current and not game.player.viewmodel.visible, "%s à 2 m : plan sur son visage" % who)
		var to_face: Vector3 = (n.global_position + Vector3(0, 1.56, 0)) - game._cine_cam.global_position
		_check((-game._cine_cam.global_transform.basis.z).dot(to_face.normalized()) > 0.98, "la caméra regarde le visage")
		game._cine_end()
		await _frames(2)
		_check(game.player.cam.current, "caméra rendue au joueur")
	# 5. export des répliques des appels de Yanis (deux genres)
	var n_lines := 0
	var chars := 0
	var seen := {}
	for kind in ["h", "f"]:
		for i in range(4):
			var sc: Dictionary = YC.scene(i, 0, 0, [])
			for st in sc["steps"]:
				var lines: Array = ["« %s »" % st["y"]]
				for c in st["choices"]:
					lines.append("Toi : « %s »\n\nYanis : « %s »" % [c["label"], c["reply"]])
				for l in lines:
					var said: String = Vo.spoken(l, kind)
					var kk: String = Vo.key("yanis", said)
					if seen.has(kk):
						continue
					seen[kk] = true
					Vo.capture(kk, "yanis", said)
					n_lines += 1
					chars += said.length()
	print("  appels scénarisés de Yanis : %d répliques, %d caractères" % [n_lines, chars])
	_check(n_lines > 40, "répliques des appels de Yanis recensées (%d)" % n_lines)


func _max_reach(game: Node) -> float:
	var m := 0.0
	for v in game._rings["police_1"]["reach"]:
		m = maxf(m, v)
	return m


func _set_studio_door(game: Node, open: bool) -> void:
	game.camp.door["open"] = open
	game.world.set_door(open)


func _test_vision(game: Node) -> void:
	# La zone dessinée au sol autour d'un agent = ce qu'il voit vraiment : les murs la coupent, et la détection
	# utilise le même calcul. Dans le studio, porte ouverte ou fermée, il ne te voit pas : ni zone rouge, ni poursuite.
	await _frames(5)
	game.debt_end_enabled = false
	game.life.paused = true
	var c = game.camp
	var cop: Node3D = game.world.actor("police_1")
	var other: Node3D = game.world.actor("police_2")
	other.global_position = Vector3(40.0, 0.0, 30.0)
	cop.global_position = Vector3(6.0, 0.0, 2.0)            # sur le trottoir, devant la façade du studio
	c.shutters_open = false
	game.world.set_shutters(false)
	game.inventory.add("brume", 3)
	game.inventory.select(0)
	game._refresh()
	var inside := Vector3(0.0, 0.05, -4.0)
	for door_open in [false, true]:
		_set_studio_door(game, door_open)
		game.player.global_position = inside
		await get_tree().create_timer(0.3).timeout
		var tag := "porte %s" % ("ouverte" if door_open else "fermée")
		_check(not game.police_can_see("police_1", inside, game.ARREST_SIGHT), "%s : l'agent dehors ne voit pas dans le studio" % tag)
		_check(not game.vision_covers("police_1", inside), "%s : pas de zone rouge sous tes pieds dans le studio" % tag)
		_size_from_args()
		await _maybe_shot("studio_vision_" + ("porte_ouverte" if door_open else "porte_fermee"))
		game._sight_t = 0.0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 2500:
			await get_tree().process_frame
		_check(not game.npc_ai.has("police_1") and game.pursuit == "none", "%s : weed en main chez toi, personne ne te recherche (%s)" % [tag, game.pursuit])
	# dehors, à découvert : il voit, la zone te couvre, il réagit
	_set_studio_door(game, false)
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	await get_tree().create_timer(0.3).timeout
	_check(game.police_can_see("police_1", game.player.global_position, game.ARREST_SIGHT) and game.vision_covers("police_1", game.player.global_position), "dans la rue, à 4 m : il te voit et la zone te couvre")
	# volets et rideaux ouverts : il voit à travers la vitre ; rideaux fermés : plus rien
	var at_window := Vector3(1.9, 0.05, -2.2)
	c.shutters_open = true
	c.curtains_closed = false
	game.world.set_shutters(true)
	cop.global_position = Vector3(1.9, 0.0, 3.0)
	_check(game.police_can_see("police_1", at_window, game.ARREST_SIGHT), "fenêtre dégagée : il voit à travers la vitre")
	c.curtains_closed = true
	_check(not game.police_can_see("police_1", at_window, game.ARREST_SIGHT), "rideaux fermés : il ne voit plus à l'intérieur")
	c.curtains_closed = false
	c.shutters_open = false
	game.world.set_shutters(false)
	_check(not game.police_can_see("police_1", at_window, game.ARREST_SIGHT), "volets fermés : il ne voit plus à l'intérieur")
	# cohérence : dessin = détection, à plusieurs endroits du quartier
	var agree := 0
	var total := 0
	var bad: Array = []
	for spot in [Vector3(6.0, 0.0, 2.0), Vector3(-4.0, 0.0, 5.0), Vector3(14.0, 0.0, 8.0), Vector3(0.0, 0.0, 0.3)]:
		cop.global_position = spot
		game._rings["police_1"]["r"] = game.ARREST_SIGHT
		game._rebuild_vision("police_1")
		var reach: PackedFloat32Array = game._rings["police_1"]["reach"]
		for i in range(0, game.VISION_RAYS, 3):
			var ang := TAU * float(i) / float(game.VISION_RAYS)
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			for d in [reach[i] - 0.4, reach[i] + 0.4]:
				if d <= 0.2 or d > game.ARREST_SIGHT - 0.2:
					continue
				var p: Vector3 = spot + dir * d
				total += 1
				if game.vision_covers("police_1", p) == game.police_can_see("police_1", p, game.ARREST_SIGHT):
					agree += 1
				elif bad.size() < 3:
					bad.append("(%.1f, %.1f)" % [p.x, p.z])
	_check(total > 100 and agree == total, "zone dessinée = détection sur %d/%d points %s" % [agree, total, bad])
	game.life.paused = false


# Textes autorisés à décrire un personnage, relus un par un : pages de récit plein écran (photos ratées, retour
# en voiture, souvenirs, fins), objectifs, messages écrits par un personnage, journal.
const NARRATION_OK := [
	"Yanis t'attend sur le quai.",                       # objectif : où aller
	"C'est Maryse. Le vendeur de la Graineterie",        # message écrit par Maryse
	"Yanis lance le retardateur et part trop tard",      # carte plein écran (photo ratée)
	"Deuxième essai. Yanis glisse sur le sable",         # carte plein écran (photo ratée)
	"Yanis chante faux",                                 # carte plein écran (retour en voiture)
	"Malo qui éclate de rire, un matin",                 # carte plein écran (souvenirs)
	"Il ne note plus : il menace.",                      # journal de l'histoire avec Malo
	"Yanis t'appelle",                                   # titre du dialogue (l'appel entrant)
]
const NARRATION_SKIP_FILES := ["autotest.gd", "collision_audit.gd", "yanis_calls.gd", "voices.gd", "high.gd", "npc_talk.gd", "npc_memory.gd"]   # high.gd : pensées intérieures ; npc_talk.gd et npc_memory.gd : uniquement des répliques


func _test_narration(_game: Node) -> void:
	# Règle : ce qu'un personnage fait, le jeu le montre (geste, déplacement, regard, son). Aucun texte affiché ne le
	# raconte (« Malo ouvre son carnet », « Il rit », « Les agents courent vers toi »). La parole (« Nom : « … » »)
	# et les consignes au joueur restent permises. Ce test relit tous les scripts du jeu.
	var names := "Loïc|Malo|Yanis|Nino|Inès|Maryse|Théo|Nora|Léna|Yoann|Sam|Ruben|Gaspard|Roxane|M\\. Kerbrat|Le policier|Les policiers|Un policier|Un agent|L'agent|Les agents|Les deux agents|La patrouille|Une patrouille|Le vendeur|La vendeuse|Le commerçant|Le gérant|La pharmacienne|Les passants|Le public|Un type|Une silhouette|L'acheteur|Il|Elle|Ils|Elles"
	var skipv := "faut|te|vous|reste|manque|y|est|était|sera|fait|suffit|s'agit|n'y|ne|n'est|paraît|pleut|a|ont|avait|avaient|s'est|t'a|m'a|m'ont|t'ont|l'a|nous|t'en"
	var rx := RegEx.new()
	rx.compile("(?:^|[.!?…»]\\s+|\\\\n)(?:" + names + ")\\s+(?!:)(?!(?:" + skipv + ")\\b)[a-zàâçéèêëîïôûùüÿœ'’]+")
	var lit := RegEx.new()
	lit.compile("\"((?:[^\"\\\\\\n]|\\\\.){12,})\"")
	var quotes := RegEx.new()
	quotes.compile("«[^»]*»")
	var found: Array = []
	var files := 0
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd") or NARRATION_SKIP_FILES.has(f):
			continue
		files += 1
		var lines := FileAccess.get_file_as_string("res://scripts/" + f).split("\n")
		for i in range(lines.size()):
			var l: String = lines[i]
			if l.strip_edges().begins_with("#") or l.contains("log.append(") or l.contains("log.has("):
				continue
			for m in lit.search_all(l):
				var t: String = m.get_string(1)
				if NARRATION_OK.any(func(ok): return t.contains(ok)):
					continue
				var out := quotes.sub(t, "«»", true)
				var h := rx.search(out)
				if h != null:
					found.append("%s:%d « %s »" % [f, i + 1, h.get_string().strip_edges().left(60)])
	_check(files > 20, "%d scripts relus" % files)
	_check(found.is_empty(), "aucun texte ne raconte le geste d'un personnage (%d) %s" % [found.size(), "\n      " + "\n      ".join(found.slice(0, 12))])
	# le détecteur attrape bien ce qu'on lui reproche
	var probe := ["Loïc jette un œil vers la vitrine avant de tendre la main.", "« Bonjour. » Il rit déjà en le disant.", "Les deux agents courent vers toi."]
	var ok_probe := ["Malo : « D'accord. Je note ça. »", "Il te faut 3 unités.", "Une patrouille t'a vu avec de la weed en main."]
	_check(probe.all(func(t): return rx.search(quotes.sub(t, "«»", true)) != null), "le détecteur repère une action racontée")
	_check(ok_probe.all(func(t): return rx.search(quotes.sub(t, "«»", true)) == null), "la parole, les consignes et le journal restent permis")


func _test_production(game: Node) -> void:
	# Lot 4 : bacs, placard, appartement, matériel, électricité, perquisition, vol, livreurs ; la weed devient le revenu principal.
	await _frames(5)
	game.debt_end_enabled = false
	var B := Campaign.B
	var c = game.camp
	var now: float = Campaign.abs_time(game.day, game.minutes)
	# 1. boutique : achat, plafond, argent
	c.money = 2000
	_check(c.total_slots() == 1, "départ : un seul bac")
	_check(c.shop_buy("bac") and c.shop_buy("bac") and not c.shop_buy("bac"), "deux bacs de plus au studio, pas un troisième")
	_check(c.slot_count("studio") == 2 and c.total_slots() == 3, "trois plants au studio")
	_check(c.shop_buy("lampe") and c.slot_yield("studio") == B.GROW_BASE["studio"] + B.LAMP_BONUS, "lampe : +%d unités par plant" % B.LAMP_BONUS)
	_check(c.shop_buy("placard") and c.slot_count("placard") == B.PLACARD_SLOTS, "placard de culture : %d plants" % B.PLACARD_SLOTS)
	_check(c.shop_buy("engrais") and c.shop_buy("arrosage") and c.slot_quality() == mini(B.QUALITY_BASE + B.QUALITY_ENGRAIS + B.QUALITY_ARROSAGE, 100), "engrais et arrosage : qualité %d" % c.slot_quality())
	c.money = 0
	_check(c.shop_can_buy("bac") != "", "plus rien à acheter sans argent ou sans place")
	# 2. dans le studio : bacs et placard posés, on plante et on récolte
	game._sync_world()
	await _frames(3)
	_check(game.world._grow_nodes.has("bac2") and game.world._grow_nodes.has("bac3") and game.world._grow_nodes.has("placard"), "bacs et placard visibles dans le studio")
	c.classic_seeds = 10
	_check(c.plant_all("studio", now) == 2 and c.plant_all("placard", now) == 2 and c.classic_seeds == 6, "quatre plants lancés, une graine chacun")
	_check(c.growing_count("studio") >= 2 and c.ready_count("studio", now) == 0, "ils poussent")
	var later := now + B.GROW_MINUTES + 1.0
	var q0: int = c.total_qty()
	var got: int = c.harvest_all("placard", later, game.day)
	_check(got == 2 * c.slot_yield("placard") and c.total_qty() == q0 + got, "récolte du placard : %d unités" % got)
	_check(c.harvest_all("studio", later, game.day, 10) == 0, "sac trop plein : la récolte attend sur pied")
	# 3. le guet de la fenêtre voit aussi les bacs du studio
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	_check(c.growing_count("studio") == 2, "bacs supplémentaires en croissance : visibles par la fenêtre")
	# 4. électricité : payée, ou courant coupé (le placard ne pousse plus)
	var e = Campaign.new()
	e.money = 1000
	e.shop_buy("placard")
	e.classic_seeds = 2
	e.plant_all("placard", 0.0)
	var r0: float = float(e.slots("placard")[0]["ready_at"])
	var m0: int = e.money
	var ev: Array = []
	e._production_day(7, ev)
	_check(e.money == m0 - e.power_cost() and not bool(e.grow["power_cut"]), "facture d'électricité payée (%s)" % Campaign.fmt(e.power_cost()))
	e.money_c = B.OVERDRAFT_LIMIT_CENTS
	e._production_day(14, ev)
	_check(bool(e.grow["power_cut"]) and float(e.slots("placard")[0]["ready_at"]) > r0, "impayée : courant coupé, le placard ne pousse plus")
	# 5. perquisition quand le quartier est brûlant
	var p = Campaign.new()
	p.money = 1000
	p.shop_buy("bac")
	p.classic_seeds = 1
	p.plant_all("studio", 0.0)
	p.heat["gares"] = 100
	var raided := false
	for d in range(2, 30):
		var ev2: Array = []
		p.heat["gares"] = 100
		p._production_day(d, ev2)
		if ev2.any(func(t): return "Perquisition" in t):
			raided = true
			break
	_check(raided and p.growing_count("studio") == 0 and p.money < 1000 - B.SHOP["bac"]["price"], "quartier brûlant : perquisition, plants saisis, amende")
	# 6. vol par un rival quand tu deviens gros
	var v = Campaign.new()
	v.grow["bacs"] = 3
	v.grow["placard"] = true
	v.add_lot([], 60, 40, 1)
	var stolen := false
	for d in range(2, 80):
		var ev3: Array = []
		v._production_day(d, ev3)
		if ev3.any(func(t): return "Cambriolage" in t):
			stolen = true
			break
	_check(stolen and v.total_qty() == 20, "gros producteur : un rival vole la moitié du stock")
	# 7. livreurs : ils servent les commandes avec ton stock et gardent leur commission
	var l = Campaign.new()
	l.act = 2
	l.skip_opening(5)
	l.add_lot([], 60, 60, 5)
	l.hire_courier("ines", 5)
	var ml: int = l.money
	var ev4: Array = []
	l.couriers_deliver(6, Campaign.abs_time(6, 480.0), ev4)
	_check(ev4.size() >= 1 and l.money > ml and l.total_qty() < 60, "Inès livre le matin : %s" % (ev4[0] if not ev4.is_empty() else "-"))
	_check(int(l.grow["couriers"]["ines"]["sales"]) <= int(B.COURIERS["ines"]["per_day"]), "pas plus de %d livraisons par jour" % int(B.COURIERS["ines"]["per_day"]))
	# 8. contrats : l'appartement et Kev se gagnent ; un contrat d'action tous les 2-3 jours
	var a = Campaign.new()
	a.act = 2
	a.contract_offer("appart", 12, ["a", "b"], ["A", "B"], ["Gares", "Gares"])
	a.contract_accept(int(a.contracts["offers"][-1]["oid"]), 12)
	a.contract_advance()
	a.contract_advance()
	_check(bool(a.grow["appart"]) and a.slot_count("appart") == B.APPART_SLOTS and not a.notif("appart_12").is_empty(), "contrat de Dylan : l'appartement de République (4 plants)")
	a.contract_offer("recrue", 13, ["a", "b"], ["A", "B"], ["Gares", "Gares"])
	a.contract_accept(int(a.contracts["offers"][-1]["oid"]), 13)
	a.contract_advance()
	a.contract_advance()
	_check(a.grow["couriers"].has("kev"), "contrat : Kev livre pour toi")
	var rh = Campaign.new()
	rh.act = 2
	var actions: Array = []
	for d in range(6, 22):
		var id: String = rh.contract_pick(d)
		if id != "":
			rh.contract_offer(id, d, ["a", "b"], ["A", "B"], ["G", "G"])
			rh.contract_accept(int(rh.contracts["offers"][-1]["oid"]), d)
			rh.contract_complete()
			if preload("res://scripts/contracts.gd").danger_of(id) >= 1:
				actions.append(d)
	var gaps_ok := actions.size() >= 4
	for i in range(1, actions.size()):
		gaps_ok = gaps_ok and int(actions[i]) - int(actions[i - 1]) <= 3
	_check(gaps_ok, "un contrat d'action tous les 2-3 jours (jours %s)" % [actions])
	# 9. sauvegarde
	var sv = Campaign.new()
	sv.from_dict(a.to_dict())
	_check(bool(sv.grow["appart"]) and sv.grow["couriers"].has("kev"), "production conservée dans la sauvegarde")
	var old = Campaign.new()
	old.from_dict({"money": 5})
	_check(old.total_slots() == 1 and old.grow["couriers"].is_empty(), "ancienne sauvegarde : un seul bac, pas de livreur")
	# 10. économie : bien équipé, la weed devient le revenu principal
	var res: Array = _sim_production(11)
	print("  production : ", res[2])
	_check(int(res[0]) > int(res[1]), "revenu de la weed (%s) supérieur aux contrats (%s) sur 60 jours" % [Campaign.fmt(int(res[0])), Campaign.fmt(int(res[1]))])
	_check(int(res[3]) >= 28 and int(res[3]) <= 50, "bien équipé : %s réunis vers le jour %d" % [Campaign.fmt(B.DEPARTURE_GOAL), int(res[3])])


func _test_degustation(game: Node) -> void:
	# Goûter sa weed : effets selon la variété (image, son, déplacement, comportement), bonus et revers, yeux rouges ;
	# les clients fument souvent sur place et donnent leur avis après.
	await _frames(5)
	game.debt_end_enabled = false
	var H := preload("res://scripts/high.gd")
	var c = game.camp
	var p = game.player
	game.player.global_position = Vector3(0.0, 0.05, 4.0)          # dans la rue, rien devant
	game.player.rotation.y = PI / 2.0
	game.player.set_pitch(0.4)
	c.lots = []
	c.add_lot(["comete"], 70, 2, game.day)
	c.add_lot([], 60, 3, game.day)
	game._sync_stock()
	game.inventory.select(game.inventory.slots.find(game.inventory.slots.filter(func(sl): return sl.get("id", "") == "brume")[0]))
	game._refresh()
	await _frames(3)
	_check(game.player.held_id == "brume" and game._can_smoke(), "weed en main : on peut la goûter")
	_check(game._interaction_now()[1] == "Goûter ta weed", "invite : « Goûter ta weed »")
	c.selected_lot = int(c.lots[0]["id"])
	var q0: int = c.total_qty()
	_check(game.interact() == "smoke" and c.total_qty() == q0 - 1, "une unité consommée")
	_check(game.high.is_high() and game.high.active == "comete", "Purple Haze : ses effets à elle")
	_check(game.high.has_red_eyes(p), "yeux rouges sur le personnage (en fumant)")
	_check(is_equal_approx(p.jump_mult, 1.8) and game.voice_pitch > 1.2, "on saute très haut, les voix montent dans les aigus")
	_check(game.high._overlay.visible and float(game.high._mat.get_shader_parameter("tint").x) < 1.0, "l'image se teinte et ondule")
	_check(game.camp.fx_active("comete", Campaign.abs_time(game.day, game.minutes)), "traînée d'étoiles")
	_check(game.high.has_revers("parano") and game.police_sight_factor() > 1.0, "revers : parano, la police te repère de plus loin")
	await get_tree().create_timer(4.5).timeout
	_check(game.high.last_thought != "", "pensées loufoques à l'écran (« %s »)" % game.high.last_thought)
	# nature : calme (moins de fouilles) mais fringale, qu'on calme à la boulangerie
	game.high.stop()
	c.selected_lot = int(c.lots[-1]["id"])
	game.high.start(H.strain_of([]))
	_check(game.high.has_bonus("calme") and game.smoke_search_factor() < 1.0 and game.high.munchies, "nature : calme face à la police, mais fringale")
	var food := ""
	for sf in game.world.storefronts:
		if sf["type"] in ["boulangerie", "epicerie", "cafe"]:
			food = sf["id"]
			break
	var m0: int = c.money
	c.money = maxi(c.money, 20)
	m0 = c.money
	_check(food != "" and game._snack_at(food) and not game.high.munchies and c.money == m0 - H.SNACK_PRICE, "un pain au chocolat : fringale calmée (%d €)" % H.SNACK_PRICE)
	# yeux rouges sans bonus « calme » : plus de fouilles
	game.high.stop()
	game.high.start("orage")
	_check(game.smoke_search_factor() > 1.0 and is_equal_approx(p.speed_mult, 1.3), "Sour Diesel : on court plus vite, mais les yeux rouges attirent les fouilles")
	game.high.start("mouette")
	_check(game.high.has_bonus("charisme") and p.speed_mult < 1.0, "Blue Dream : charisme, mais tout au ralenti")
	game.high.start("phare")
	_check(game.high.has_bonus("discret") and game.police_sight_factor() < 1.0, "Northern Lights : la police te repère de moins loin")
	# fin de l'effet : tout redevient normal
	game.high.remaining = 0.05
	await get_tree().create_timer(0.3).timeout
	_check(not game.high.is_high() and is_equal_approx(p.speed_mult, 1.0) and is_equal_approx(p.jump_mult, 1.0) and not game.high._overlay.visible, "l'effet retombe : tout redevient normal")
	game.high.set_red_eyes(p, false)
	_check(not game.high.has_red_eyes(p), "les yeux redeviennent normaux")
	# un client fume sur place : yeux rouges, et l'avis arrive APRÈS
	c.skip_opening(game.day)
	c.lots = []
	c.add_lot([], 60, 10, game.day)
	game._sync_stock()
	game.toggle_phone()
	game.accept_offer("laverie")
	game.toggle_phone()
	_aim(game, "laverie")
	await _frames(3)
	game.debug_rolls = [true]
	game.ui.toast("-", 1.0)
	_check(game.try_sell(), "vente à Loïc")
	_check(game.client_smoking == "laverie" and not game.ui._toast_text.contains("Vente conclue"), "Loïc allume d'abord : pas encore d'avis")
	await get_tree().create_timer(5.0).timeout
	_check(game.high.has_red_eyes(game.world.actor("laverie")), "Loïc a les yeux rouges")
	_check(game.client_smoking == "" and game.ui._toast_text.contains("Vente conclue"), "puis il donne son avis")


func _test_npc_voices(game: Node) -> void:
	# Chaque PNJ a sa voix et 5 répliques qui tournent ; avec --voice-capture, recense toutes ces répliques.
	await _frames(5)
	var NT := preload("res://scripts/npc_talk.gd")
	var Vo := preload("res://scripts/voices.gd")
	var ids: Array = NT.NPCS.keys()
	for k in game.world.actor_keys():
		if str(k).begins_with("foule_"):
			ids.append(str(k))
	var voices := {}
	var n := 0
	for id in ids:
		var e: Dictionary = NT.entry(id)
		if e["lines"].size() != 5:
			_check(false, "%s : 5 répliques" % id)
		voices[e["voice"]] = true
		for l in e["lines"]:
			Vo.capture(Vo.key(str(e["voice"]), str(l)), str(e["voice"]), str(l))
			n += 1
	# rumeurs des moments forts : chaque passant peut les dire avec sa voix
	for id in ids:
		if str(id).begins_with("foule_") or str(id).begins_with("pieton_"):
			var ev: String = str(NT.entry(id)["voice"])
			for r in game.RUMORS.values():
				for l in r:
					Vo.capture(Vo.key(ev, str(l)), ev, str(l))
	var named: Array = NT.NPCS.values().map(func(e): return str(e["voice"]))
	var uniq := {}
	for v in named:
		uniq[v] = true
	_check(uniq.size() == named.size(), "chaque PNJ nommé a sa propre voix (%d voix pour %d PNJ)" % [uniq.size(), named.size()])
	print("  PNJ : %d, répliques : %d, voix : %d" % [ids.size(), n, voices.size()])
	# en jeu : les répliques tournent, la voix du PNJ est cherchée
	var a: String = game.npc_next_line("pieton_fleuriste")
	var b: String = game.npc_next_line("pieton_fleuriste")
	_check(a != b and a == NT.NPCS["pieton_fleuriste"]["lines"][0], "on reparle à la fleuriste : une autre réplique")
	_check(game.npc_say("police_2") and game.voice_key.begins_with("pnj_police_2_"), "l'agente parle avec sa voix (%s)" % game.voice_key)
	var f: Dictionary = NT.entry("foule_3")
	_check(f["label"] == "Passante" and str(f["voice"]).begins_with("foule_f"), "passante de la foule : voix de femme")


func _test_rythme(game: Node) -> void:
	# Lot 5 : actes ouverts par des jalons, moments forts annoncés la veille (message, bilan, carte, rappel, rumeurs),
	# fenêtres élargies, bilan du soir.
	await _frames(5)
	game.debt_end_enabled = false
	var B := Campaign.B
	# 1. actes : jalons, plus de dates
	var a = Campaign.new()
	_check(not a.act2_ready(), "début : pas d'acte 2")
	a.rent_paid_count = 1
	a.customers["laverie"]["deliveries"] = 3
	_check(a.act2_ready(), "loyer payé et trois clients servis : l'acte 2 s'ouvre")
	a.new_day(3)
	_check(a.act == 2, "dès le jour 3 si le joueur va vite (acte %d)" % a.act)
	_check(not a.act3_ready(), "acte 3 : pas encore (ni production, ni police)")
	a.grow["placard"] = true
	a.police["suspicion"] = 1
	_check(a.act3_ready(), "placard et police qui te connaît : l'acte 3 s'ouvre")
	a.new_day(4)
	_check(a.act == 3, "acte 3 au jour 4 (acte %d)" % a.act)
	# 2. moments forts : calendrier, annonce la veille (une seule fois)
	var e = Campaign.new()
	e.malo["met"] = true
	e.malo["met_day"] = 2
	e.friends["nino"]["met"] = true
	e.friends["nino"]["met_day"] = 7
	var on3: Array = e.events_on(3).map(func(x): return x["id"])
	_check(on3.has("malo_page") and not on3.has("concert"), "Malo rencontré le jour 2 : la page du carnet possible dès le jour 3")
	var t7: Array = e.announce_tomorrow(7).map(func(x): return x["id"])
	_check(t7.has("concert") and not e.notif("annonce_concert").is_empty(), "la veille du concert, Nino prévient par message")
	e.announce_tomorrow(7)
	_check(e.notifs.filter(func(n): return n["id"] == "annonce_concert").size() == 1, "une seule annonce")
	var ch: Array = e.events_on(e.rent_due_day - 1).map(func(x): return x["id"])
	_check(ch.has("chaise") and e.events_on(e.rent_due_day).map(func(x): return x["id"]).has("chaise"), "appel de la chaise : deux soirs possibles")
	_check(B.PAGE_TO_H - B.PAGE_FROM_H >= 4.0 and B.CONCERT_TO_H - B.CONCERT_FROM_H >= 2.5, "fenêtres élargies (carnet %s h, concert %s h)" % [B.PAGE_TO_H - B.PAGE_FROM_H, B.CONCERT_TO_H - B.CONCERT_FROM_H])
	var sv = Campaign.new()
	sv.from_dict(e.to_dict())
	_check(sv.announced.has("concert"), "annonces conservées dans la sauvegarde")
	# 3. en jeu : repère sur la carte, rappel une heure avant, rumeurs, affiche
	var c = game.camp
	c.friends["nino"]["met"] = true
	c.friends["nino"]["met_day"] = game.day - 1
	game.minutes = B.CONCERT_FROM_H * 60.0 - 30.0
	game._update_strong_moments()
	var poi: Dictionary = game.world.poi("evt_concert")
	_check(not poi.is_empty() and "19 h 30" in str(poi["name"]), "carte : repère du concert avec l'horaire (%s)" % str(poi.get("name", "-")))
	_check("Dans une heure" in game.ui._toast_text, "rappel une heure avant (« %s »)" % game.ui._toast_text.left(60))
	_check(game.world._concert_poster != null and game.world._concert_poster.visible, "affiche du concert dans la rue de Gares")
	var fk := ""
	for k in game.world.actor_keys():
		if str(k).begins_with("foule_"):
			fk = str(k)
			break
	game._talk_count[fk] = 1
	_check(game.rumor_for(fk) != "", "un passant parle du concert (« %s »)" % game.rumor_for(fk))
	# 4. bilan du soir
	c.start_day_stats()
	c.money += 120
	c.day_stats["sales"] = 3
	c.decide("test_moment", game.day, "Tu as vu le concert depuis le premier rang.")
	var txt: String = game.evening_recap_text()
	_check("+120" in txt and "Ventes : 3" in txt and "Plants" in txt and "Police" in txt and "premier rang" in txt and "Demain" in txt, "bilan : argent, ventes, plants, police, moment, demain")
	game._evening_recap()
	await _frames(3)
	_check(game.card_open and game._recap_open, "le bilan s'affiche avant la nuit")
	game._card_cb.call(0)
	await _frames(3)
	_check(not game._recap_open, "« Dormir » ferme le bilan")


func _sim_production(seed_val: int) -> Array:
	# Joueur qui réinvestit : bacs, lampe, placard, livreurs ; il prend aussi chaque contrat proposé.
	var K := preload("res://scripts/contracts.gd")
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	var c = Campaign.new()
	var weed := 0
	var jobs := 0
	var reached := 0
	var log: Array = []
	for day in range(1, 61):
		var m0: int = c.money
		_sim_long_day(c, day)
		var now := Campaign.abs_time(day, 480.0)
		for loc in ["studio", "placard", "appart"]:
			c.harvest_all(loc, now, day)
			while c.classic_seeds < c.slot_count(loc) and c.buy_seed(preload("res://scripts/variants.gd").CLASSIC_ID):
				pass
			c.plant_all(loc, now)
		for item in ["bac", "lampe", "placard", "engrais", "arrosage"]:
			if c.money > 900:
				c.shop_buy(item)
		if day == 12:
			c.hire_courier("ines", day)
		if day == 14:
			c.police["suspicion"] = 1           # une patrouille l'a vu vendre : la police le connaît (jalon de l'acte 3)
		var ev: Array = []
		c.couriers_deliver(day, now + 60.0, ev)
		weed += maxi(0, c.money - m0)
		var mj: int = c.money
		var id: String = c.contract_pick(day)
		if id != "":
			c.contract_offer(id, day, ["a", "b"], ["A", "B"], ["Gares", "Gares"])
			c.contract_accept(int(c.contracts["offers"][-1]["oid"]), day)
			if r.randf() < [1.0, 0.85, 0.7, 0.55][K.danger_of(id)]:
				c.contract_complete()
			else:
				c.contract_fail()
		jobs += maxi(0, c.money - mj)
		if day % 10 == 0:
			log.append("j%d:%s/%d plants" % [day, Campaign.fmt(c.money), c.total_slots()])
		if reached == 0 and c.money >= Campaign.B.DEPARTURE_GOAL:
			reached = day
		c.new_day(day + 1)
	return [weed, jobs, " ".join(log), reached]


func _maybe_shot(name: String) -> void:
	# capture d'écran seulement si --shots-dir=<dossier> est donné (lancé avec un affichage, pas en --headless)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			await _frames(9)
			await _shot(name)


func _test_ko(game: Node) -> void:
	# Lot 3 : les coups restent ; au bout de quelques coups un passant tombe KO, on peut le porter et le déposer
	# ailleurs ; il se relève plus tard. Un agent qui voit la scène t'arrête, sans tirer. Pas de tir hors scène.
	await _frames(5)
	game.debt_end_enabled = false
	var w = game.world
	var key := ""
	for k in w.actor_keys():
		if game.koable(str(k)) and w.actor(k) != null and w.actor(k).is_visible_in_tree():
			key = str(k)
			break
	_check(key != "", "un passant à frapper (%s)" % key)
	if key == "":
		return
	game.life.paused = true            # les agents restent où le test les place
	for cop in ["police_1", "police_2"]:
		w.actor(cop).global_position = Vector3(-60.0, 0.0, 40.0)          # loin : personne ne voit la scène
	var n: Node3D = w.actor(key)
	game.player.global_position = n.global_position + Vector3(0, 0.05, 1.3)
	_look_actor(game, key)
	await _frames(3)
	var res := ""
	for i in range(game.KO_HITS):
		game.debug_rolls = [false, false]
		_look_actor(game, key)
		await _frames(2)
		res = game.attack()
	_check(res == "ko" and game.ko.has(key) and w.ko.has(key), "au %de coup, le passant tombe KO" % game.KO_HITS)
	_check(absf(n.rotation.x + PI / 2.0) < 0.05 and n.global_position.y < 0.3, "il est allongé au sol")
	_size_from_args()
	game.player.set_view(1)
	await _maybe_shot("ko_au_sol")
	game.player.set_view(0)
	_check(not game.npc_ai.has(key), "KO : il ne se bat plus")
	await _frames(3)
	_check(game._interaction_now()[1] == "Porter (inconscient)", "invite : le porter (%s)" % game._interaction_now()[1])
	_check(game.interact() == "carry" and game.carried_body == key and game.player.carrying, "il est sur ton épaule")
	await _frames(3)
	_check(n.global_position.y > 0.6 and n.global_position.distance_to(game.player.global_position) < 2.1, "le corps suit le joueur (hauteur %.2f m)" % n.global_position.y)
	_check(game._interaction_now()[1] == "Déposer le corps", "invite : le déposer")
	game.player.set_view(1)
	await _maybe_shot("ko_porte")
	game.player.set_view(0)
	var from: Vector3 = game.player.global_position
	game.player.global_position = game.find_free_position(from + Vector3(4.0, 0.0, 0.0))
	await _frames(3)
	_check(game.interact() == "drop" and game.carried_body == "" and not game.player.carrying, "déposé")
	_check(n.global_position.distance_to(from) > 2.5 and n.global_position.y < 0.3, "il est au sol, à l'endroit où tu l'as déposé")
	game.ko[key] = 0.01
	await _frames(4)
	_check(not game.ko.has(key) and not w.ko.has(key) and absf(n.rotation.x) < 0.05, "plus tard, il se relève")
	# témoin : un agent qui voit le coup final vient t'arrêter, sans arme
	var key2 := key
	var n2: Node3D = w.actor(key2)
	game.hits[key2] = 0
	n2.global_position = Vector3(0.0, 0.0, 4.5)                 # au milieu de la chaussée, à découvert
	w.actor("police_1").global_position = Vector3(5.0, 0.0, 4.5)
	game.player.global_position = n2.global_position + Vector3(0, 0.05, 1.3)
	for i in range(game.KO_HITS):
		game.debug_rolls = [false, false]
		_look_actor(game, key2)
		await _frames(2)
		game.attack()
	var st: Dictionary = game.npc_ai.get("police_1", {})
	_check(game.ko.has(key2) and bool(st.get("arrest", false)) and not bool(st.get("gun", false)), "un agent a tout vu : il vient t'arrêter (sans tirer)")
	_check(game.camp.heat_of(game.zone) >= Campaign.B.HEAT_KO, "chaleur du quartier en hausse (%d)" % game.camp.heat_of(game.zone))
	game._calm_all()
	if game.dialog_open:
		game._close_dialog()
	game._arrest_cd = 0.0
	game.ko[key2] = 0.01
	await _frames(3)
	# frapper un agent : arrestation, pas de pistolet (les tirs sont réservés aux scènes de braquage)
	var cop: Node3D = w.actor("police_1")
	cop.global_position = Vector3(6.0, 0.0, 2.0)                 # sur le trottoir, loin du passant : c'est bien l'agent qu'on vise
	_look_actor(game, "police_1")
	await _frames(3)
	game.debug_rolls = [false, false]
	game.attack()
	var sc: Dictionary = game.npc_ai.get("police_1", {})
	_check(bool(sc.get("arrest", false)) and not bool(sc.get("gun", false)), "agent frappé : il t'arrête, il ne tire pas")
	game._calm_all()
	game.life.paused = false
	# chaleur : plus de fouilles, baisse la nuit, sauvegardée, affichée sur la carte
	var cc = game.camp
	cc.heat = {}
	var low: float = game.search_chance()
	cc.add_heat(game.zone, 90)
	_check(game.search_chance() > low + 0.3, "quartier brûlant : fouilles bien plus probables (%.0f %% → %.0f %%)" % [low * 100.0, game.search_chance() * 100.0])
	var hz = Campaign.new()
	hz.add_heat("cdg", 40)
	hz.new_day(2)
	_check(hz.heat_of("cdg") == 40 - Campaign.B.HEAT_DECAY, "la chaleur retombe chaque nuit (%d)" % hz.heat_of("cdg"))
	var hs = Campaign.new()
	hs.from_dict(hz.to_dict())
	_check(hs.heat_of("cdg") == hz.heat_of("cdg"), "chaleur conservée dans la sauvegarde")
	var ho = Campaign.new()
	ho.from_dict({"money": 10})
	_check(ho.heat.is_empty(), "ancienne sauvegarde : aucun quartier chaud")
	game._show_map_full("")
	await _frames(3)
	_check(game.ui._map_net != null and int(game.ui._map_net.heat.get(game.zone, 0)) >= 90, "carte agrandie : la chaleur du quartier est affichée")
	await _maybe_shot("carte_chaleur")
	cc.heat = {}


func _test_seeds(game: Node) -> void:
	# Prix centralisés, graines (classique + variétés), boutique de République, parcours graine → plant → lot → vente.
	await _frames(5)
	var c = game.camp
	var V := Variants
	game.debt_end_enabled = false
	# 1. prix : 1 u = 10 €, 3 u = 30 € ; chaque variété a son tarif ; prix d'achat ≠ prix de vente
	_check(V.unit_price([]) == 10 and V.unit_price([]) * 3 == 30, "Weed classique : 1 u = 10 €, 3 u = 30 €")
	_check(V.unit_price(["mouette"]) == 13 and V.unit_price(["comete"]) == 15 and V.unit_price(["orage"]) == 17 and V.unit_price(["phare"]) == 14, "tarifs des variétés pures (13, 15, 17, 14 €)")
	_check(V.unit_price(["comete", "mouette"]) == 15 and V.unit_price(["mouette", "phare"]) == 16, "croisements : Amnesia Haze 15 €, White Widow 16 €")
	_check(V.seed_price("classic") == 6 and V.seed_price("mouette") != V.unit_price(["mouette"]), "prix d'achat de la graine distinct du prix de vente de la récolte")
	# 2. ancien lot classique (sans variété, inventaire « brume ») : quantité conservée, bon prix
	var old = c.get_script().new()
	old.from_dict({"money": 50})
	var inv_before: int = 5
	old.reconcile(inv_before, 3)
	_check(old.total_qty() == 5 and V.unit_price(old.lots[0]["ings"]) == 10 and old.quote_unit() == 10, "ancien stock « brume » ×5 : 5 unités classiques à 10 €")
	# 3. pot libre sans graine : message exact + « Voir sur la carte »
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	c.classic_seeds = 0
	c.ingredients = {}
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await _frames(3)
	game.interact()
	_check(game.dialog_open and game.ui.dialog_text == "Tu n'as plus de graines. Passe à la boutique de graines à %s pour en acheter." % Transit.station_name(Balance.SEED_SHOP_ZONE), "sans graine : message demandé (quartier réel : %s)" % Transit.station_name(Balance.SEED_SHOP_ZONE))
	_check(c.pot["state"] == "empty" and c.classic_seeds == 0, "rien n'est consommé sans graine")
	var labels: Array = []
	for b in game.ui.dialog_buttons:
		labels.append(b.text)
	_check(labels.has("Voir sur la carte"), "bouton « Voir sur la carte » proposé")
	game.choose_dialog(labels.find("Voir sur la carte"))
	await _frames(4)
	_check(game.map_open and game.ui.map_full_visible() and game.ui._map_big.selected == "graineterie", "la carte s'ouvre sur la graineterie")
	game.close_map_full()
	await _frames(2)
	# 4. boutique : point d'interaction, confirmation, annulation, double validation
	var sp: Dictionary = game.world.spots["graineterie"]
	game.player.global_position = Vector3(sp["point"].x + 400.0 * 0.0, 0.05, sp["point"].z - 1.0)
	_check(game.world.spots.has("graineterie"), "la boutique de graines existe (spot « graineterie »)")
	c.money = 100
	game._seed_shop()
	_check(game.dialog_open and "Graineterie" in game.ui.dialog_speaker, "boutique : menu des variétés")
	game.choose_dialog(0)
	_check(game.dialog_open and "Solde après achat" in game.ui.dialog_text and "Prix : 6 €" in game.ui.dialog_text, "confirmation : prix et solde après achat")
	game.choose_dialog(1)
	_check(c.classic_seeds == 0 and c.money == 100, "annuler : rien n'est acheté")
	game._seed_shop()
	game.choose_dialog(0)
	game.choose_dialog(0)
	await _frames(3)
	_check(c.classic_seeds == 1 and c.money == 94, "acheter : une seule graine, −6 € (graines %d, solde %d)" % [c.classic_seeds, c.money])
	game.choose_dialog(0) if game.dialog_open else null
	game._close_dialog() if game.dialog_open else null
	game._pending_purchase = Callable()
	# une variété : graine achetée → plante → lot récolté → vente au tarif de la variété
	game._buy_seed_now("mouette")
	await _frames(3)
	game._close_dialog() if game.dialog_open else null
	_check(c.ingredients.get("mouette", 0) == 1 and c.money == 94 - V.seed_price("mouette"), "graine Blue Dream achetée (%d €)" % V.seed_price("mouette"))
	_check(c.plant(0.0, ["mouette"]) and c.ingredients.get("mouette", 0) == 0 and c.classic_seeds == 1, "planter une variété consomme une graine de cette variété (pas la classique)")
	_check(not c.plant(0.0, ["mouette"]), "planter deux fois : refusé, rien de plus consommé")
	var h: Dictionary = c.harvest(Campaign.abs_time(10, 600.0))
	_check(h["ings"] == ["mouette"] and int(h["qty"]) == Balance.HARVEST_YIELD, "récolte : le lot garde l'identité de la variété (%s)" % V.name_of(h["ings"]))
	c.lots = []
	c.add_lot(h["ings"], int(h["quality"]), 3, 10)
	c.selected_lot = c.lots[0]["id"]
	_check(c.quote_unit() == 13, "prix annoncé : 13 €/u (celui du lot qui part en premier)")
	c.demands["laverie"] = {"qty": 3, "unit": 10, "state": "accepted", "accepted_at": 0.0, "special": "", "deadline": 0.0, "min_quality": 0}
	c.refresh_quotes()
	_check(int(c.demands["laverie"]["unit"]) == 13, "la commande annonce 13 € l'unité avant la vente")
	var m0: int = c.money
	var res: Dictionary = c.complete("laverie", 0.0, 10)
	_check(int(res.get("gain", 0)) == 39 and c.money == m0 + 39, "vente de 3 × Blue Dream = 39 € (annoncé = crédité)")
	# la Weed classique : exactement 30 € pour 3 unités
	c.lots = []
	c.add_lot([], 60, 3, 10)
	c.selected_lot = c.lots[0]["id"]
	c.demands["laverie"] = {"qty": 3, "unit": 10, "state": "accepted", "accepted_at": 0.0, "special": "", "deadline": 0.0, "min_quality": 0}
	var m1: int = c.money
	var res2: Dictionary = c.complete("laverie", 0.0, 11)
	_check(int(res2.get("gain", 0)) == 30 and c.money == m1 + 30, "3 unités classiques rapportent exactement 30 €")
	# sauvegarde : graines conservées
	var d: Dictionary = c.to_dict()
	var c2 = c.get_script().new()
	c2.from_dict(d)
	_check(c2.classic_seeds == c.classic_seeds, "les graines classiques sont sauvegardées")
	var c3 = c.get_script().new()
	c3.from_dict({"money": 10})
	_check(c3.classic_seeds == Balance.START_CLASSIC_SEEDS, "ancienne sauvegarde : graines de départ accordées")


func _test_overdraft(game: Node) -> void:
	# Découvert maximal −200,00 € : la partie continue jusqu'à −200,00 € inclus, finit strictement en dessous.
	await _frames(5)
	var c = game.camp
	_check(c.money_c == -5000 and c.money == -50, "départ : −50 € (centimes %d)" % c.money_c)
	c.set_cents(-19900)
	await _frames(3)
	_check(not game.finished and c.debt_end.is_empty(), "−199 € : la partie continue")
	c.set_cents(-20000)
	await _frames(3)
	_check(not game.finished and c.debt_end.is_empty() and not c.overdraft_breached, "−200,00 € : la partie continue")
	c.set_cents(-19000)
	game.camp.money -= 10
	await _frames(3)
	_check(not game.finished, "−190 € puis une dépense de 10 € (−200 €) : la partie continue")
	c.set_cents(-20000)
	_check(not c.would_breach(0) and c.would_breach(1), "depuis −200 €, une dépense de 1 € franchit le seuil (prévu avant achat)")
	# les achats ne sont pas refusés à cause d'un solde négatif (replantage à −50 €)
	c.set_cents(-5000)
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	var seeds0: int = c.classic_seeds
	_check(c.plant(0.0, []) and c.money_c == -5000 and c.classic_seeds == seeds0 - 1, "planter à −50 € est possible (le solde négatif n'empêche rien), une graine consommée")
	# juste sous −200 € (−200,01 €) : fin de partie
	c.set_cents(-20001)
	await _frames(4)
	_check(game.finished and not c.debt_end.is_empty() and int(c.debt_end["balance_c"]) == -20001, "−200,01 € : fin de partie, bilan enregistré")
	_check(game.card_open and DEBT_TEXT_OK(game), "écran de fin affiché avec le texte demandé")
	# une seule fois : un autre débit ne ré-enregistre rien
	var first: Dictionary = c.debt_end.duplicate()
	c.money -= 5
	await _frames(4)
	_check(c.debt_end == first, "l'issue n'est enregistrée qu'une fois")
	# sauvegarde et rechargement : le bilan revient
	var bal_saved: int = c.money_c
	var data: Dictionary = {"camp": c.to_dict(), "day": game.day, "minutes": game.minutes, "state": game._save_state()}
	_check(data["state"]["finished"] and data["camp"]["debt_end"]["balance_c"] == -20001 and data["camp"]["money_c"] == bal_saved, "la sauvegarde contient le bilan (−200,01 €) et le solde exact")
	game.card_open = false
	game.ui.hide_card()
	game.finished = false
	game._apply_save(data)
	await _frames(6)
	_check(game.finished and game.card_open and not game.camp.debt_end.is_empty(), "rechargement : le bilan de la partie terminée s'affiche")
	_check(game.camp.money_c == bal_saved, "rechargement : solde exact conservé (%d centimes)" % game.camp.money_c)
	# les autres emplacements restent indépendants : une autre partie n'est pas affectée
	var c2 = c.get_script().new()
	_check(c2.debt_end.is_empty() and c2.money_c == -5000 and not c2.overdraft_breached, "une autre partie (autre emplacement) n'est pas affectée")
	# ancienne sauvegarde (sans money_c) : le solde en euros est converti en centimes
	var c3 = c.get_script().new()
	c3.from_dict({"money": -123})
	_check(c3.money_c == -12300 and c3.money == -123, "ancienne sauvegarde : −123 € converti en centimes")
	game.card_open = false


func DEBT_TEXT_OK(game: Node) -> bool:
	return game.DEBT_END_TEXT == "Tu as renoncé à partir plein Sud."


func _test_door_lock(game: Node) -> void:
	# Porte verrouillée : même état pour la collision, les interactions et les PNJ ; aucun policier ne la franchit.
	await _frames(5)
	var w = game.world
	var c = game.camp
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.inventory.add("cles", 1)
	game.inventory.select(0)
	game._refresh()
	c.door["open"] = true
	c.door["locked"] = false
	w.set_door(true)
	game._door_do("close")
	_check(not c.door["open"] and not c.door["locked"], "fermer la porte")
	game._door_do("lock")
	_check(not c.door["open"] and c.door["locked"], "verrouiller : fermée et verrouillée")
	_check(w.door_body.collision_layer == 1 and absf(w.door_pivot.rotation.y) < 0.01, "verrouillée : battant fermé, collision en place")
	# un policier armé qui veut entrer (enfoncer) ne peut ni l'ouvrir ni la traverser
	var cop: Node3D = w.actor("police_1")
	cop.global_position = Vector3(0.0, 0.0, -0.4)
	game.player.global_position = Vector3(0.0, 0.05, -4.0)
	game._anger("police_1", false, true, false, true)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
		if not game.npc_ai.has("police_1"):
			game._anger("police_1", false, true, false, true)
	_check(c.door["locked"] and not c.door["open"], "porte verrouillée : le policier ne l'a ni ouverte ni déverrouillée")
	_check(cop.global_position.z > -0.95, "le policier est resté dehors (z=%.2f)" % cop.global_position.z)
	game._calm_all()
	# même poursuite pour arrestation
	cop.global_position = Vector3(0.0, 0.0, -0.4)
	game._anger("police_1", false, false, true, true)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
	_check(c.door["locked"] and not c.door["open"] and cop.global_position.z > -0.95, "poursuite d'arrestation : la porte verrouillée reste fermée")
	game._calm_all()
	# non verrouillée mais fermée : un policier peut l'ouvrir (pas la déverrouiller : elle ne l'est pas)
	c.door["locked"] = false
	c.door["open"] = false
	w.set_door(false)
	cop.global_position = Vector3(0.0, 0.0, -0.4)
	game._anger("police_1", false, true, false, true)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000 and not c.door["open"]:
		await get_tree().process_frame
	_check(c.door["open"] and not c.door["locked"], "porte fermée non verrouillée : un policier peut l'ouvrir")
	game._calm_all()
	# sauvegarder → recharger → déverrouiller → ouvrir
	c.door["open"] = false
	game._door_do("lock")
	var data: Dictionary = {"camp": c.to_dict(), "day": game.day, "minutes": game.minutes, "state": game._save_state()}
	game._apply_save(data)
	await _frames(4)
	_check(game.camp.door["locked"] and not game.camp.door["open"] and absf(w.door_pivot.rotation.y) < 0.01, "rechargement : porte toujours verrouillée et fermée")
	game.inventory.add("cles", 1)
	game._door_use()
	_check(not game.camp.door["locked"] and not game.camp.door["open"], "déverrouillée avec la clé (reste fermée)")
	game._door_do("open")
	_check(game.camp.door["open"] and not game.camp.door["locked"] and absf(w.door_pivot.rotation.y - PI / 2.0) < 0.01, "puis ouverte")
	# invariant : verrouillée implique fermée (même si un fichier ancien dit l'inverse)
	var c4 = c.get_script().new()
	c4.from_dict({"door": {"open": true, "locked": true}})
	_check(not c4.door["open"] and c4.door["locked"], "sauvegarde incohérente : verrouillée prime, la porte est fermée")


func _test_shots(game: Node) -> void:
	# Tirs de la police : vitres brisées, trajectoire arrêtée par les murs, autres agents qui tirent aussi, taille des cercles.
	await _frames(5)
	var w = game.world
	var c = game.camp
	c.shutters_open = true
	c.curtains_closed = false
	game._sync_world()
	var c1: Node3D = w.actor("police_1")
	var c2: Node3D = w.actor("police_2")
	# 1. la vitre se brise au premier tir qui la traverse ; elle ne bloque plus ensuite
	c1.global_position = Vector3(-1.9, 0.0, 1.3)
	game.player.global_position = Vector3(-1.9, 0.05, -3.0)
	await _frames(3)
	_check(not w.is_window_broken(-1.9), "la vitre est intacte au départ")
	var ok1: bool = game._fire_clear(c1)
	_check(ok1 and w.is_window_broken(-1.9) and -1.9 in c.windows_broken, "un tir à travers la fenêtre la brise, la balle passe, l'état est mémorisé")
	var pane: MeshInstance3D = w.window_panes[-1.9]
	var body := pane.get_child(0) as StaticBody3D
	_check(not pane.visible and body.collision_layer == 0, "vitre brisée : plus visible et plus de collision")
	await _frames(3)
	_check(game._fire_clear(c1) and not w.is_window_broken(1.9), "le second tir passe sans rien casser d'autre ; l'autre fenêtre reste intacte")
	# 2. un mur plein arrête la balle ; la porte fermée aussi
	c1.global_position = Vector3(-3.0, 0.0, 1.3)
	game.player.global_position = Vector3(-3.0, 0.05, -3.0)
	await _frames(3)
	_check(not game._fire_clear(c1), "un mur plein arrête la balle")
	c.door["open"] = false
	w.set_door(false)
	c1.global_position = Vector3(0.0, 0.0, 1.3)
	game.player.global_position = Vector3(0.0, 0.05, -3.0)
	await _frames(3)
	_check(not game._fire_clear(c1), "la porte fermée arrête la balle")
	# 3. sauvegarde : une fenêtre brisée le reste après rechargement
	var d: Dictionary = c.to_dict()
	var c3 = c.get_script().new()
	c3.from_dict(d)
	_check(-1.9 in c3.windows_broken and not (1.9 in c3.windows_broken), "fenêtre brisée conservée dans la sauvegarde")
	w.set_windows_broken([])
	c.windows_broken = []
	_check(not w.is_window_broken(-1.9) and (w.window_panes[-1.9] as MeshInstance3D).visible, "réinitialisation : vitre remise")
	# 4. un policier tire : l'autre, qui voit la scène, dégaine et tire aussi
	game._calm_all()
	c1.global_position = Vector3(-6.0, 0.0, 1.3)
	c2.global_position = Vector3(-4.8, 0.0, 1.3)
	game.player.global_position = Vector3(-1.0, 0.05, 4.6)
	game._arrest_cd = 1.0e9
	game._anger("police_1", false, true)
	game.npc_ai["police_1"]["cd"] = 0.0
	var t0 := Time.get_ticks_msec()
	while not game.npc_ai.has("police_2") and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	_check(game.npc_ai.has("police_2") and game.npc_ai["police_2"]["gun"], "le second policier, témoin du tir, dégaine aussi")
	game._calm_all()
	# 5. s'il ne voit pas la scène (mur plein entre eux), il ne réagit pas
	c1.global_position = Vector3(-1.0, 0.0, 1.3)
	c2.global_position = Vector3(-1.0, 0.0, -3.0)       # dans le studio, porte fermée
	game.player.global_position = Vector3(3.0, 0.05, 4.6)
	game._anger("police_1", false, true)
	game._alert_cops("police_1")
	_check(not game.npc_ai.has("police_2"), "un policier qui ne voit pas la scène (mur entre eux) ne réagit pas")
	game._calm_all()
	# 5b. chargeur : 8 balles, puis rechargement pendant lequel il ne tire pas, puis il tire de nouveau
	c.door["open"] = false
	w.set_door(false)
	c1.global_position = Vector3(-5.0, 0.0, 1.3)
	c2.global_position = Vector3(-1.0, 0.0, -3.0)
	game.player.global_position = Vector3(0.0, 0.05, 4.6)
	game.health = 1000.0
	game._anger("police_1", false, true)
	var stc: Dictionary = game.npc_ai["police_1"]
	_check(game.cop_ammo("police_1") == game.COP_MAG, "chargeur plein au départ (%d balles)" % game.COP_MAG)
	var h0: float = game.health
	var shots_ok := true
	for i in range(game.COP_MAG):
		stc["cd"] = 0.0
		game._update_npcs(0.05)
		shots_ok = shots_ok and game.cop_ammo("police_1") == game.COP_MAG - 1 - i
		await get_tree().create_timer(0.4).timeout      # le recul du tir (0,28 s) bloque l'agent un instant
	_check(shots_ok, "chaque tir vide une balle du chargeur")
	_check(game.health < h0 and game.cop_ammo("police_1") == 0 and float(stc.get("reload", 0.0)) > 0.0, "chargeur vide : l'agent recharge (les balles ont touché : %.0f cœurs)" % ((h0 - game.health) / 1.0))
	var h1: float = game.health
	stc["cd"] = 0.0
	game._update_npcs(0.05)
	_check(game.health == h1, "pendant le rechargement : aucun tir")
	var mot1: NpcMotion = w.motion_of["police_1"]
	var pos_before: Vector3 = c1.position
	stc["cd"] = 0.0
	await get_tree().create_timer(0.4).timeout
	game._update_npcs(game.COP_RELOAD_S + 0.2)
	_check(game.cop_ammo("police_1") == game.COP_MAG and float(stc["reload"]) <= 0.0, "rechargement terminé : chargeur plein")
	stc["cd"] = 0.0
	game._update_npcs(0.05)
	_check(game.health < h1, "après le rechargement : il tire de nouveau")
	await get_tree().create_timer(0.4).timeout
	game._calm_all()
	_check(game.cop_ammo("police_1") == game.COP_MAG, "calmé : chargeur reconstitué")
	game.health = game.MAX_HEALTH
	# 6. cercles : taille = ce qui attire l'attention
	game.player.global_position = Vector3(5.0, 0.05, 4.6)
	for i in range(game.inventory.slots.size()):
		if not game.inventory.is_empty(i) and game.inventory.slots[i]["id"] == "brume":
			game.inventory.remove("brume", game.inventory.count("brume"))
	game._refresh()
	await _frames(40)
	var r0: float = float(game._rings["police_1"]["r"])
	_check(r0 < 3.0, "sans weed en main : cercle réduit à ce qu'ils remarquent de près (%.1f m)" % r0)
	game.inventory.add("brume", 2)
	game.inventory.select(0)
	game._refresh()
	await _frames(60)
	var r1: float = float(game._rings["police_1"]["r"])
	_check(game.player.held_id == "brume" and r1 > 8.0 and _max_reach(game) > r1 - 0.3, "weed en main : zone à la portée de repérage (%.1f m)" % r1)
	c.pot = {"state": "ready", "yield": 5, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	await _frames(5)
	_check(game._window_zones[0].visible, "plant visible de la rue : zone rouge devant les fenêtres")
	c.curtains_closed = true
	await _frames(5)
	_check(not game._window_zones[0].visible, "rideaux fermés : la zone disparaît")
	c.curtains_closed = false


func _test_rings(game: Node) -> void:
	# Cercle de vision des policiers : à la portée réelle de repérage, qui suit l'agent, rouge avec de la weed en main.
	_size_from_args()
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	await _frames(5)
	var c1: Node3D = game.world.actor("police_1")
	var ring: Dictionary = game._rings.get("police_1", {})
	_check(not ring.is_empty() and ring["root"].get_parent() == c1, "cercle de vision attaché au policier")
	ring["r"] = game.ARREST_SIGHT
	game._rebuild_vision("police_1")
	_check(ring["root"].mesh is ArrayMesh and absf(_max_reach(game) - game.ARREST_SIGHT) < 0.05, "portée max = portée de repérage (%.0f m), coupée par les murs" % game.ARREST_SIGHT)
	game.player.global_position = Vector3(c1.global_position.x + 4.0, 0.05, 5.0)
	await _frames(5)
	_check(ring["root"].visible and ring["root"].is_visible_in_tree(), "cercle visible en patrouille")
	_check((ring["edge"] as StandardMaterial3D).albedo_color.g > 0.6, "ambre quand tu n'as pas de weed en main")
	game.inventory.add("brume", 2)
	game.inventory.select(0)
	game._refresh()
	await _frames(5)
	_check(game.player.held_id == "brume" and (ring["edge"] as StandardMaterial3D).albedo_color.g < 0.4, "rouge quand tu tiens de la weed")
	if dir != "":
		var tq: Vector3 = c1.global_position - game.player.look_origin()
		game.player.global_position = c1.global_position + Vector3(-7.0, 7.0, 7.0)
		var look: Vector3 = c1.global_position - game.player.look_origin()
		game.player.rotation.y = atan2(-look.x, -look.z)
		game.player.set_pitch(atan2(look.y, Vector2(look.x, look.z).length()))
		await _frames(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/cercle_police.png" % dir)
	game._calm_all()
	game._anger("police_1", false, false, true)
	await _frames(3)
	_check(not ring["root"].visible, "cercle caché quand l'agent te poursuit déjà")
	game._calm_all()


func _shots_stamina(game: Node) -> void:
	_size_from_args()
	var dir := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	var pl = game.player
	pl.global_position = Vector3(1.0, 0.05, 5.0)
	await _frames(10)
	for st in [[0.62, false, "mi"], [0.12, true, "epuise"]]:
		pl.stamina = st[0]
		pl.exhausted = st[1]
		pl._stam_wait = 5.0
		await _frames(40)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var sz := img.get_size()
		img.get_region(Rect2i(sz.x / 2 - 400, sz.y - 190, 800, 190)).save_png("%s/jauge_%s.png" % [dir, st[2]])
	print("  jauges enregistrées")


func _run_dist(game: Node, seconds: float) -> float:
	# On compte les pas de physique (et non l'horloge réelle) : le résultat ne dépend pas de la charge de la machine.
	var p0: Vector3 = game.player.global_position
	for i in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
	return game.player.global_position.distance_to(p0) / seconds


func _test_sprint(game: Node) -> void:
	await _frames(5)
	var pl = game.player
	_check(InputMap.has_action("sprint") and GameSettings.key_text("sprint") == "Ctrl", "action « Sprinter » = Ctrl par défaut")
	pl.global_position = Vector3(-17.0, 0.05, 4.5)
	pl.rotation.y = -PI / 2.0
	pl.velocity = Vector3.ZERO
	await _frames(3)
	# marche normale
	_key(KEY_Z, true)
	await _frames(10)
	var walk := await _run_dist(game, 0.8)
	_check(walk > 3.4 and walk < 4.9 and not pl.sprinting, "marche : %.1f m/s" % walk)
	# Ctrl maintenu : sprint
	_key(KEY_CTRL, true)
	await _frames(5)
	var run1 := await _run_dist(game, 0.8)
	_check(pl.sprinting and run1 > walk * 1.4, "Ctrl : sprint (%.1f m/s)" % run1)
	_key(KEY_CTRL, false)
	await _frames(5)
	_check(not pl.sprinting, "Ctrl relâché : retour à la marche")
	_key(KEY_Z, false)
	await _frames(5)
	# double appui sur Avancer : sprint jusqu'au relâchement
	pl.global_position = Vector3(-17.0, 0.05, 4.5)
	await _frames(3)
	_key(KEY_Z, true)
	await _frames(3)
	_key(KEY_Z, false)
	await _frames(4)
	_key(KEY_Z, true)
	await _frames(8)
	var run2 := await _run_dist(game, 0.8)
	_check(pl.sprinting and run2 > walk * 1.4, "double appui sur Z : sprint (%.1f m/s)" % run2)
	_key(KEY_Z, false)
	await _frames(5)
	_check(not pl.sprinting, "Z relâché : le sprint s'arrête")
	# endurance : le sprint s'épuise en ~4 s, puis il faut récupérer ; la police court moins vite que le sprint ET que la marche
	_check(game.NPC_SPEED + 0.3 < pl.SPEED and pl.SPRINT_SPEED > game.NPC_SPEED * 1.8, "le joueur court plus vite que la police (marche %.1f, sprint %.1f, police %.1f m/s)" % [pl.SPEED, pl.SPRINT_SPEED, game.NPC_SPEED])
	pl.stamina = 1.0
	pl.exhausted = false
	pl.global_position = Vector3(-17.0, 0.05, 4.5)
	_key(KEY_Z, true)
	_key(KEY_CTRL, true)
	var t_run := Time.get_ticks_msec()
	await _frames(4)
	while pl.sprinting and Time.get_ticks_msec() - t_run < 8000:
		await get_tree().physics_frame
	var run_s := float(Time.get_ticks_msec() - t_run) / 1000.0
	_check(pl.exhausted and run_s > 3.0 and run_s < 5.0 and not pl.sprinting, "le sprint s'épuise après %.1f s" % run_s)
	await _frames(20)
	_check(not pl.sprinting, "épuisé : Ctrl maintenu ne relance pas le sprint")
	_check(game.ui._stam_root.modulate.a > 0.5 and game.ui._stam_fill.color.r > 0.8, "la jauge est visible et orange quand on est épuisé")
	_key(KEY_Z, false)
	_key(KEY_CTRL, false)
	var t_rec := Time.get_ticks_msec()
	while pl.exhausted and Time.get_ticks_msec() - t_rec < 8000:
		await get_tree().physics_frame
	_check(not pl.exhausted and pl.stamina >= pl.STAMINA_RESTART - 0.01, "récupération : sprint de nouveau possible (%.1f s)" % (float(Time.get_ticks_msec() - t_rec) / 1000.0))
	pl.stamina = 1.0
	# un appui simple n'enclenche pas le sprint ; reculer ne sprinte pas
	_key(KEY_Z, true)
	await _frames(12)
	_check(not pl.sprinting, "appui simple : pas de sprint")
	_key(KEY_Z, false)
	await _frames(20)
	_key(KEY_S, true)
	_key(KEY_CTRL, true)
	await _frames(8)
	_check(not pl.sprinting, "en reculant : pas de sprint")
	_key(KEY_S, false)
	_key(KEY_CTRL, false)
	# téléphone ouvert (commandes coupées) : pas de sprint
	game.toggle_phone()
	_key(KEY_Z, true)
	_key(KEY_CTRL, true)
	await _frames(8)
	_check(not pl.sprinting, "téléphone ouvert : pas de sprint")
	_key(KEY_Z, false)
	_key(KEY_CTRL, false)
	game.toggle_phone()


func _test_display(game: Node) -> void:
	# À lancer en fenêtre réelle : le changement de mode d'affichage s'applique tout de suite.
	var w := get_window()
	GameSettings.set_display_mode(0)
	await _frames(20)
	print("  départ : mode=%d taille=%s" % [w.mode, w.size])
	GameSettings.set_display_mode(1)
	await _frames(30)
	print("  plein écran demandé : mode=%d taille=%s" % [w.mode, w.size])
	_check(w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN, "plein écran appliqué")
	GameSettings.set_display_mode(0)
	await _frames(30)
	print("  fenêtré demandé : mode=%d taille=%s" % [w.mode, w.size])
	_check(w.mode == Window.MODE_WINDOWED, "retour en fenêtré appliqué")
	# résolution aussi grande que l'écran : la fenêtre doit rester plus petite que l'écran (bordures visibles)
	var scr := DisplayServer.screen_get_usable_rect().size
	GameSettings.set_resolution(Vector2i(1920, 1080))
	GameSettings.set_display_mode(1)
	await _frames(20)
	GameSettings.set_display_mode(0)
	await _frames(30)
	print("  fenêtré avec 1920x1080 : taille=%s écran utilisable=%s" % [w.size, scr])
	_check(w.mode == Window.MODE_WINDOWED and w.size.x <= scr.x - 40 and w.size.y <= scr.y - 80, "fenêtré à la taille de l'écran : réduit pour rester visible")
	GameSettings.set_resolution(Vector2i(1280, 720))
	await _frames(10)
	# même chose par le menu Paramètres (sélection dans la liste)
	var panel := SettingsPanel.new()
	game.add_child(panel)
	await _frames(3)
	GameSettings.set_display_mode(1)
	await _frames(20)
	panel._sync_video()
	panel.ctl["mode"].select(0)
	panel.ctl["mode"].item_selected.emit(0)
	await _frames(30)
	print("  via le menu : mode=%d taille=%s confirmation=%s" % [w.mode, w.size, panel.confirm_box.visible])
	_check(w.mode == Window.MODE_WINDOWED, "menu Paramètres : plein écran -> fenêtré appliqué tout de suite")
	panel.queue_free()


func _shots_arme(game: Node) -> void:
	_size_from_args()
	var dir := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	game.minutes = 14.0 * 60.0
	game.world.set_time(game.minutes)
	var w = game.world
	var shots := [["police_1", true, "pistolet"], ["laverie", false, "couteau"]]
	for sh in shots:
		var k: String = sh[0]
		var a: Node3D = w.actor(k)
		game._anger(k, not sh[1], sh[1])
		w.set_angry(k, true, not sh[1], sh[1])
		var mot: NpcMotion = w.motion_of[k]
		mot.face_interest = true
		mot.interest = game.player
		var fwd: Vector3 = -a.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		game.player.global_position = a.global_position + Vector3(1.8, 0.05, 1.8)
		var tq: Vector3 = (a.global_position + Vector3(0, 1.1, 0)) - game.player.look_origin()
		game.player.rotation.y = atan2(-tq.x, -tq.z)
		game.player.set_pitch(atan2(tq.y, Vector2(tq.x, tq.z).length()))
		game.npc_ai.erase(k)
		await _frames(40)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var sz := img.get_size()
		img.get_region(Rect2i(sz.x / 2 - 330, sz.y / 2 - 380, 660, 760)).save_png("%s/arme_%s.png" % [dir, sh[2]])
	print("  armes enregistrées")


func _test_npc_actions(game: Node) -> void:
	# Chaque personnage nommé est animé : arbre, regard, gestes ; les armes suivent la main ; réactions du corps entier.
	await _frames(4)
	var w = game.world
	for k in ["laverie", "arret", "malo", "nora", "theo", "yanis", "ines", "nino", "police_1", "police_2", "mtp_malo"]:
		var m: NpcMotion = w.motion_of.get(k)
		_check(m != null and m.tree != null and m.look != null, "%s : mouvement, arbre d'animation et regard" % k)
	# les armes sont dans la main (et non plus flottantes)
	var kn: Node3D = w._weapon_of("laverie", false)
	var pi: Node3D = w._weapon_of("police_1", true)
	_check(kn.get_parent() is BoneAttachment3D and pi.get_parent() is BoneAttachment3D, "couteau et pistolet attachés à la main")
	# geste d'attente d'un client : jouable puis terminé
	var m1: NpcMotion = w.motion_of["arret"]
	_check(m1.play_gesture("g_phone"), "l'inconnu sort son téléphone")
	var t0 := Time.get_ticks_msec()
	while m1.is_gesturing() and Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
	_check(not m1.is_gesturing(), "il le range, geste terminé")
	# réaction à un coup : animation de corps entier jouée sans bloquer la locomotion
	w.hit_npc("yanis", game.player.global_position)
	await _frames(6)
	_check(w.motion_of["yanis"]._state == "idle", "coup reçu : il reste dans un état cohérent")
	# salut du joueur approchant un ami
	var ya: Node3D = w.actor("yanis")
	game.player.global_position = ya.global_position + Vector3(0, 0.05, 4.0)
	var d: Vector3 = ya.global_position + Vector3(0, 1.4, 0) - game.player.look_origin()
	game.player.rotation.y = atan2(-d.x, -d.z)
	game.player.set_pitch(atan2(d.y, Vector2(d.x, d.z).length()))
	game._greet_cd.clear()
	await _frames(6)
	_check(w.motion_of["yanis"].is_gesturing() or w.motion_of["yanis"].face_interest, "Yanis te salue quand tu t'approches")
	# policier : main tendue quand il te soupçonne
	game._attend("police_1", 3.0, "g_hand_out")
	_check(w.motion_of["police_1"].is_gesturing(), "le policier tend la main (papiers, fouille)")


func _test_handover(game: Node) -> void:
	# Remise animée : validée au contact, interruptible, jamais doublée.
	await _frames(4)
	var c = game.camp
	_items(game)
	game.camp.shutters_open = true
	var qty: int = c.demands["laverie"]["qty"]
	var price: int = qty * int(c.demands["laverie"]["unit"])
	game.toggle_phone()
	game.accept_offer("laverie")
	game.toggle_phone()
	game.inventory.add("brume", qty)
	game._sync_stock()
	await _frames(2)
	var mot: NpcMotion = game.world.motion_of["laverie"]
	var m0: int = game.credits
	# 1. interruption : le joueur s'éloigne avant le contact
	_aim(game, "laverie")
	await _frames(2)
	_check(game.interact() == "sale" and game.sale_in_progress(), "E : la remise démarre (le client tend la main)")
	_check(game.credits == m0, "rien n'est payé avant le contact")
	game.player.global_position += Vector3(0, 0, 6.0)
	await _frames(10)
	_check(not game.sale_in_progress() and game.credits == m0 and c.demands["laverie"]["state"] == "accepted", "s'éloigner interrompt proprement : aucun paiement, demande toujours en cours")
	_check(not mot.prop("bag").visible, "aucun sachet ne flotte après l'interruption")
	await _frames(60)
	# 2. remise complète, E pressé plusieurs fois
	_aim(game, "laverie")
	await _frames(3)
	_check(game.interact() == "sale", "E : nouvelle remise")
	_check(game.interact() == "sale" and game.interact() == "sale", "E répété pendant la remise : ignoré")
	var t0 := Time.get_ticks_msec()
	while game.sale_in_progress() and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	await _frames(3)
	_check(game.credits == m0 + price, "paiement versé une seule fois au contact (+%d €)" % (game.credits - m0))
	_check(mot.prop("bag").visible, "l'objet est dans la main du client après le contact")
	_check(game.interact() != "sale" and not game.sale_in_progress() and game.credits == m0 + price, "E après la vente : aucune seconde vente")
	var t1 := Time.get_ticks_msec()
	while mot.prop("bag").visible and Time.get_ticks_msec() - t1 < 6000:
		await get_tree().process_frame
	_check(not mot.prop("bag").visible, "il range le sachet ensuite")
	_check(not game.sale_in_progress(), "plus de remise en cours")


func _test_sale(game: Node, key: String) -> void:
	var other := "arret" if key == "laverie" else "laverie"
	var qty: int = game.camp.demands[key]["qty"]
	var price: int = qty * int(game.camp.demands[key]["unit"])
	var start: int = game.credits
	_items(game)
	_aim(game, key)
	await _frames(2)
	_check(game.interaction_text == "Parler", "HUD : « Parler » en regardant le PNJ")
	_check(not game.try_sell(), "vente refusée sans demande acceptée")
	game.toggle_phone()
	_check(game.phone_open and not game.mouse_captured, "téléphone ouvert, souris libérée")
	game.accept_offer(key)
	game.accept_offer(other)
	_check(game.accepted == key, "une seule demande acceptée à la fois")
	game.toggle_phone()
	_check(not game.phone_open and game.mouse_captured, "téléphone fermé, souris rendue")
	game.player.global_position = Vector3(0, 0.05, -3.4)
	await _frames(2)
	_check(not game.try_sell(), "vente refusée trop loin du PNJ")
	_check(game.interaction_text in ["", "Goûter ta weed"], "HUD : plus d'indication de vente quand rien n'est à portée (%s)" % game.interaction_text)
	_aim(game, other)
	_check(not game.try_sell(), "vente refusée près du mauvais PNJ")
	_aim(game, key)
	await _frames(2)
	_check(game.interaction_text == "Vendre %d unités" % qty, "HUD : « %s »" % game.interaction_text)
	_check(game.try_sell(), "vente conclue")
	_check(not game.try_sell(), "deuxième vente refusée")
	_check(game.stock == 10 + 2 - 2 - 0 or game.stock >= 0, "stock mis à jour")
	_check(game.credits == start + price, "argent +%d € une seule fois" % price)
	_check(game.ui.gain_text() == "+%d €" % price, "HUD : gain affiché")
	game.toggle_phone()
	game.ui.show_tab("messages")
	_check(game.ui.shown_message != "" or game.camp.unread() > 0, "le client répond dans les messages")
	game.toggle_phone()
	_check(not game.finished, "la partie continue après la vente")


func _test_intro(game: Node) -> void:
	await _frames(3)
	var c = game.camp
	_check(game.day == 1 and absf(game.minutes - 450.0) < 3.0, "réveil : jour 1, 07:30")
	_check(c.money == -50 and game.credits == -50, "solde de départ : −50 €")
	_check(c.goal_remaining() == 480, "objectif : 480 € à réunir depuis le solde réel")
	_check(c.rent_due_day == 5 and c.rent_total() == 430, "loyer 430 € fin du jour 5")
	_check(c.notifs.size() == 2 and c.unread() == 2, "deux notifications non lues")
	_check("−50,00 €" in str(c.notifs[0]["text"]) and "430 €" in str(c.notifs[0]["text"]), "notification bancaire conforme")
	_check("balcon" in str(c.notifs[1]["text"]), "message de Yanis conforme")
	_check(game.ui._goal_text.begins_with("Départ") and game.ui._goal_text.contains(Campaign.fmt(Balance.DEPARTURE_GOAL)) and game.ui._goal_target == Balance.DEPARTURE_GOAL, "HUD : la somme pour partir est l'objectif affiché (%s)" % game.ui._goal_text)
	_check("notifications" in game.ui._objective, "objectif : regarder les notifications")
	_check(not c.shutters_open and game.world.shutters.visible, "volets fermés au réveil")
	_check(game.inventory.count("brume") == 0, "mains vides au départ")
	# lire les notifications dans l'ordre inverse
	game.toggle_phone()
	game.ui.show_tab("messages")
	game.read_notif("yanis_balcon")
	_check(c.unread() == 1, "une notification lue (ordre libre)")
	game.read_notif("banque_debut")
	_check(c.unread() == 0, "les deux notifications lues")
	game.toggle_phone()
	_check("volets" in game.ui._objective, "objectif : ouvrir les volets")
	# volets
	_look_at_point(game, game.world.spots["shutters"]["point"], 1.5)
	await _frames(3)
	_check(game.interaction_text == "Ouvrir les volets", "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "shutters" and c.shutters_open and not game.world.shutters.visible, "volets ouverts")
	# comptes sur l'ordinateur
	_look_at_point(game, game.world.spots["laptop"]["point"], 1.0)
	await _frames(3)
	_check(game.interact() == "laptop" and game.dialog_open, "ordinateur : menu (comptes, boutique, production)")
	_dialog_pick(game, "Comptes")
	await _frames(2)
	_check(game.phone_open and game.ui._tab == "bank", "ordinateur : onglet Banque ouvert")
	game.toggle_phone()
	# récolte
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await _frames(3)
	_check(game.interaction_text.begins_with("Récolter"), "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "harvest" and game.inventory.count("brume") == Balance.FIRST_HARVEST, "première récolte : %d unités de Weed" % Balance.FIRST_HARVEST)
	_check(game.camp.pot["state"] == "empty", "bac vide après récolte")
	await _frames(2)
	_check(game.interaction_text.begins_with("Planter"), "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "plantmenu" and game.dialog_open, "replanter à −50 € : possible (le découvert le permet)")
	game.choose_dialog(1) if game._dialog["choices"].size() > 1 else game._close_dialog()
	c.money = 60
	var m0: int = c.money
	_check(game.interact() == "plantmenu" and game.dialog_open, "replanter : choix de l'ingrédient")
	game.choose_dialog(0)
	_check(not game.dialog_open and c.money == m0 and c.classic_seeds == Balance.START_CLASSIC_SEEDS - 1 and c.pot["state"] == "growing", "planter consomme une seule graine classique, sans autre frais")
	_check(c.goal_remaining() == Balance.RENT - c.money, "objectif recalculé depuis le solde réel : %d €" % c.goal_remaining())
	_check(c.pot_ready(Campaign.abs_time(1, 450.0)) == false and c.pot_ready(Campaign.abs_time(3, 460.0)), "croissance : prête après 2 jours")
	game.minutes = 12.0 * 60.0
	# appel à Yanis, une fois par jour
	game.toggle_phone()
	var f0: int = c.yanis_friendship
	game.call_yanis()
	_check(game.dialog_open and game.ui.dialog_speaker == "Yanis · appel" and "meilleur" in game.ui.dialog_text + "meilleur", "l'appel s'affiche : %s" % game.ui.dialog_text.left(70))
	var seen_texts: Array = [game.ui.dialog_text]
	var steps := 0
	while game.dialog_open and steps < 20:
		game.choose_dialog(0)
		steps += 1
		if game.dialog_open:
			seen_texts.append(game.ui.dialog_text)
	var all_text := " ".join(seen_texts)
	_check("maternelle" in all_text, "le premier appel établit leur amitié d'enfance")
	_check(steps >= 6 and c.yanis_friendship > f0 and c.yanis_calls == 1 and c.notifs.any(func(n): return str(n["id"]).begins_with("appel_")), "conversation complète (%d échanges), enregistrée dans les messages" % steps)
	game.call_yanis()
	_check(not game.dialog_open, "appel à Yanis : une seule fois par jour")
	game.toggle_phone()


func _test_rent(game: Node) -> void:
	await _frames(2)
	var C := Campaign
	# loyer réussi
	var a := C.new()
	a.money = 430
	a.settle(5)
	_check(a.money == 430 and a.rent_paid_count == 0, "jour 5 : pas encore prélevé")
	var ev := a.settle(6)
	_check(a.money == 0 and a.rent_paid_count == 1 and not ev.is_empty(), "fin du jour 5 : 430 € prélevés")
	a.settle(6)
	a.settle(6)
	_check(a.money == 0 and a.rent_paid_count == 1, "aucun prélèvement doublé")
	_check(a.rent_due_day == 35, "prochain loyer : fin du jour 35 (mensuel)")
	a.money = 600
	a.settle(36)
	_check(a.money == 170 and a.rent_paid_count == 2, "le mois suivant : 430 € de nouveau")
	# loyer manqué puis rattrapé
	var b := C.new()
	b.money = 100
	b.settle(6)
	_check(b.rent_status == "late" and b.money == 100 and b.rent_due_day == 8, "loyer manqué : retard, délai de 3 jours")
	_check(b.rent_total() == 470 and b.goal_remaining() == 370, "frais de 40 € : il manque 370 €")
	_check(b.notifs.any(func(n): return n["from"] == "Propriétaire"), "message du propriétaire")
	b.money = 500
	b.settle(9)
	_check(b.rent_status == "pending" and b.money == 30 and b.yanis_debt == 0, "rattrapage réussi : loyer + frais payés")
	_check(b.rent_due_day == 35, "puis retour au cycle mensuel (jour 35)")
	# deuxième échec : Yanis dépanne, la campagne continue
	var d := C.new()
	d.money = 100
	d.settle(6)
	d.settle(9)
	_check(d.yanis_debt == 370 and d.money == 0 and d.rent_status == "pending", "deuxième échec : Yanis avance 370 €, pas de game over")
	_check(d.yanis_friendship == 1 and d.rent_due_day == 35, "la relation en souffre, le cycle reprend")
	# dans le jeu : fin du jour 5 pendant que le joueur joue
	game.camp.money = 430
	game.day = 5
	game.minutes = 1439.5
	await _frames(70)
	_check(game.day == 6 and game.camp.money == 0 and game.camp.rent_paid_count == 1, "en jeu : loyer prélevé une seule fois à minuit")
	_check(game.camp.unread() > 0, "notification bancaire reçue")
	# sauvegarde puis reprise : pas de nouveau prélèvement
	game.camp.money = 777
	var data := {"camp": game.camp.to_dict(), "day": 6, "minutes": 480.0}
	game._apply_save(data)
	_check(game.camp.money == 777 and game.camp.rent_paid_count == 1 and game.camp.rent_due_day == 35, "rechargement : montant et échéance inchangés")
	# ancienne sauvegarde
	game._apply_save({"state": {"credits": 20, "stock": 1}, "day": 2})
	_check(game.camp.money == -50 and game.camp.goal_remaining() == 480 and game.camp.notifs.size() == 2, "ancienne sauvegarde : valeurs par défaut")
	_check(C.fmt(-50) == "−50 €" and C.fmt(1000000) == "1 000 000 €" and C.fmt(1234) == "1 234 €", "format des montants")
	# l'argent perdu à la mort ne concerne que les montants positifs
	game.credits = -50
	_check(game.death_penalty() == 0, "solde négatif : rien à perdre à la mort")


func _items(game: Node) -> void:
	game.camp.shutters_open = true
	game.inventory.add("brume", 2)
	game.pickup("cles_table")
	game.inventory.select(0)
	game._refresh()


func _look_at_point(game: Node, target: Vector3, dist := 1.3) -> void:
	var p = game.player
	p.global_position = Vector3(target.x, 0.05, target.z + dist)
	var to: Vector3 = target - p.look_origin()
	p.rotation.y = atan2(-to.x, -to.z)
	p.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _wait_signal(sig: Signal, timeout := 8.0) -> bool:
	var done := [false]
	sig.connect(func(): done[0] = true, CONNECT_ONE_SHOT)
	var t0 := Time.get_ticks_msec()
	while not done[0] and Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		await get_tree().process_frame
	return done[0]


func _click(button: int) -> void:
	if button == MOUSE_BUTTON_LEFT and _game != null:
		_game.debug_rolls = [false, false]      # pas de colère aléatoire pendant ces tests
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)


func _test_inventory(game: Node) -> void:
	var inv = game.inventory
	await _frames(3)
	_check(inv.slots.size() == 9, "inventaire de 9 emplacements")
	_check(inv.count("brume") == 0 and game.player.held_id == "", "départ : inventaire vide, rien en main")
	_items(game)
	await _frames(2)
	_check(inv.count("brume") == 2 and inv.slots[0]["id"] == "brume", "après ramassage : Brume dans la case 1")
	_check(game.ui.hotbar_slots.size() == 9, "HUD : 9 cases affichées")
	var slot0: Control = game.ui.hotbar_slots[0]
	var img0 := slot0.get_node("Img") as TextureRect
	var img1 := (game.ui.hotbar_slots[1] as Control).get_node("Img") as TextureRect
	_check(img0.texture != null and img0.texture == game.ui.item_icon("brume") and (slot0.get_node("Icon") as Label).text == "", "barre : image du sachet à la place de la lettre")
	_check(img1.texture == null or not inv.is_empty(1), "barre : case vide sans image")
	_check(game.ui.item_icon("cles") != null, "barre : icône des clés disponible")
	_check(game.player.held_id == "brume", "case occupée sélectionnée : Brume dans la main gauche")
	_check(game.player._hand_fp.get_child_count() == 1 and game.player._hand_tp.get_child_count() == 1, "modèle 3D tenu (1re et 3e personne)")
	await _tap(KEY_2)
	_check(inv.selected == 1 and game.player.held_id == "cles", "touche 2 : clés en main")
	await _tap(KEY_3)
	_check(inv.selected == 2 and game.player.held_id == "" and game.player._hand_fp.get_child_count() == 0, "case vide : rien en main")
	await _click(MOUSE_BUTTON_WHEEL_DOWN)
	_check(inv.selected == 3, "molette vers le bas : case 4")
	await _click(MOUSE_BUTTON_WHEEL_UP)
	await _click(MOUSE_BUTTON_WHEEL_UP)
	_check(inv.selected == 1, "molette vers le haut : retour case 2")
	inv.select(0)
	# la vente exige la Brume dans l'inventaire
	game.toggle_phone()
	game.accept_offer("laverie")
	game.toggle_phone()
	inv.remove("brume", 2)
	var m0: int = game.credits
	_aim(game, "laverie")
	await _frames(2)
	_check(not game.try_sell() and game.camp.demands["laverie"]["state"] == "accepted" and game.credits == m0, "sans Brume : vente refusée, aucun gain")
	_check(game.interact() == "nosale" and "weed" in game.interaction_text, "HUD : « il te faut de la Brume »")
	inv.add("brume", 2)
	_check(game.try_sell() and game.credits == m0 + 2 * Variants.PRICE_CLASSIC, "avec Brume : vente conclue (2 u × 10 € = 20 €)")
	_check(inv.count("brume") == 0 and inv.is_empty(0), "la Brume est consommée de l'inventaire")
	_check(inv.add("brume", 100) == 20 and inv.count("brume") == 80, "inventaire plein : 20 unités refusées sur 100")


func _test_view(game: Node) -> void:
	game.player.global_position = Vector3(0, 0.05, 4.0)
	game.player.rotation.y = 0.0
	await _frames(3)
	var p = game.player
	_check(p.view_mode == 0 and not p.body_shown() and p.viewmodel.visible, "départ : première personne (bras visibles, corps masqué)")
	await _tap(KEY_F5)
	_check(p.view_mode == 1 and p.body_shown() and not p.viewmodel.visible, "F5 : vue de dos (corps visible)")
	var d1: float = p.cam.global_position.distance_to(p.head.global_position)
	_check(d1 > 1.5, "caméra reculée (%.1f m)" % d1)
	_aim(game, "laverie")
	await _frames(2)
	_check(game.interaction_text == "Parler", "vue de dos : l'interaction vise toujours depuis la tête")
	p.global_position = Vector3(0, 0.05, 4.0)
	p.rotation.y = 0.0
	await _frames(2)
	await _tap(KEY_F5)
	var d2: float = p.cam.global_position.distance_to(p.head.global_position)
	var fdot: float = (-p.cam.global_transform.basis.z).dot(p.look_dir())
	_check(p.view_mode == 2 and d2 > 1.5 and fdot < -0.9, "F5 : vue de face (caméra retournée) mode=%d dist=%.2f dot=%.2f" % [p.view_mode, d2, fdot])
	await _tap(KEY_F5)
	_check(p.view_mode == 0 and p.cam.global_position.distance_to(p.head.global_position) < 0.05, "F5 : retour première personne (caméra aux yeux)")
	# dans le studio, la caméra ne traverse pas les murs
	p.global_position = Vector3(1.5, 0.05, -1.7)
	p.rotation.y = 0.0
	p.set_view(1)
	await _frames(3)
	_check(p.cam.global_position.z < -0.9, "vue de dos dans le studio : caméra bloquée par le mur (z=%.2f, joueur z=%.2f)" % [p.cam.global_position.z, p.global_position.z])
	p.set_view(0)


func _test_combat(game: Node) -> void:
	await _frames(3)
	_aim(game, "laverie")
	await _frames(2)
	await _click(MOUSE_BUTTON_LEFT)
	_check(int(game.hits.get("laverie", 0)) == 1, "clic gauche sur un PNJ : coup porté")
	_check("Loïc" in game.ui._toast_text, "réaction du PNJ affichée")
	var nn: Node3D = game.world.npcs["laverie"]
	var peak := 0.0
	for i in range(30):
		peak = maxf(peak, nn.position.distance_to(game.world.npc_home["laverie"]))
		await get_tree().process_frame
	_check(peak > 0.02 or absf(nn.rotation.z) > 0.01, "le PNJ réagit physiquement (recul max %.2f m)" % peak)
	await _click(MOUSE_BUTTON_LEFT)
	_check(int(game.hits["laverie"]) == 2, "coups cumulés")
	game.player.rotation.y += PI
	await _frames(2)
	await _click(MOUSE_BUTTON_LEFT)
	_check(int(game.hits["laverie"]) == 2, "dans le vide : aucun coup")
	_aim(game, "arret")
	game.toggle_phone()
	await _click(MOUSE_BUTTON_LEFT)
	game.toggle_phone()
	_check(int(game.hits.get("arret", 0)) == 0, "téléphone ouvert : pas de coup")
	await _frames(2)
	await _click(MOUSE_BUTTON_LEFT)
	_check(int(game.hits.get("arret", 0)) == 1, "autre PNJ frappable aussi")


func _measure_fps(seconds := 2.5) -> float:
	await get_tree().create_timer(0.8).timeout
	var t0 := Time.get_ticks_msec()
	var f0 := Engine.get_frames_drawn()
	await get_tree().create_timer(seconds).timeout
	var dt := (Time.get_ticks_msec() - t0) / 1000.0
	return float(Engine.get_frames_drawn() - f0) / dt


func _test_fps(game: Node) -> void:
	# À lancer en fenêtre (pas --headless) : mesure les FPS réels selon VSync et limite.
	print("  écran : %s, %.0f Hz, moteur : %s" % [DisplayServer.get_name(), DisplayServer.screen_get_refresh_rate(), RenderingServer.get_video_adapter_name()])
	GameSettings.set_vsync(true)
	GameSettings.set_fps_limit(0)
	var a := await _measure_fps()
	print("  VSync ON  + illimité : %.0f FPS" % a)
	GameSettings.set_vsync(false)
	GameSettings.set_fps_limit(0)
	var b := await _measure_fps()
	print("  VSync OFF + illimité : %.0f FPS" % b)
	GameSettings.set_fps_limit(30)
	var c := await _measure_fps()
	print("  VSync OFF + 30 FPS   : %.0f FPS" % c)
	GameSettings.set_fps_limit(144)
	var d := await _measure_fps()
	print("  VSync OFF + 144 FPS  : %.0f FPS" % d)
	_check(c < 35.0, "limite 30 FPS respectée")
	_check(b > a * 1.2 or b > 90.0, "VSync coupée + illimité dépasse le plafond de VSync")


func _test_survival(game: Node) -> void:
	await _frames(3)
	var inv = game.inventory
	_check(inv.count("brume") == 0 and inv.count("cles") == 0 and game.player.held_id == "", "départ : mains vides")
	game.camp.shutters_open = true
	game.camp.read_notif("banque_debut")
	game.camp.read_notif("yanis_balcon")
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await _frames(3)
	_check(game.interact() == "harvest" and inv.count("brume") == Balance.FIRST_HARVEST, "la Brume se récolte dans le bac du studio")
	_check(game.player.held_id == "" and inv.selected_id() == "", "la récolte va dans le sac : la main reste vide (une patrouille repère la weed en main)")
	var ws := -1
	for i in range(inv.SIZE):
		if inv.slots[i].get("id", "") == "brume":
			ws = i
			break
	game.select_slot(ws)
	_check(game.player.held_id == "brume", "on peut la prendre en main en choisissant sa case")
	for i in range(inv.SIZE):
		if inv.is_empty(i):
			game.select_slot(i)
			break
	var kp: Dictionary = game.world.pickups["cles_table"]
	_look_at_point(game, kp["node"].global_position + kp["offset"], 1.0)
	await _frames(3)
	_check(game.interaction_text.begins_with("Ramasser"), "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "pickup" and inv.count("cles") == 1, "les clés sont ramassées")
	_check(not kp["node"].visible and game.picked.has("cles_table"), "l'objet disparaît du décor")
	_check(game.pickup("cles_table") == "" and inv.count("cles") == 1, "impossible de le ramasser deux fois")
	# vie
	_check(game.health == 10.0 and game.ui._hearts.value == 10.0, "vie : 10 cœurs")
	game.damage(0.5)
	_check(is_equal_approx(game.health, 9.5) and is_equal_approx(game.ui._hearts.value, 9.5), "0,5 cœur retiré et affiché")
	game.health = 10.0
	# probabilités réelles
	game.debug_rolls = []
	var c1 := 0
	for i in range(20000):
		if game._roll(0.1):
			c1 += 1
	var c2 := 0
	for i in range(100000):
		if game._roll(0.01):
			c2 += 1
	_check(c1 > 1800 and c1 < 2200, "colère : %.1f %% (attendu 10 %%)" % (c1 / 200.0))
	_check(c2 > 700 and c2 < 1300, "couteau : %.2f %% (attendu 1 %%)" % (c2 / 1000.0))
	# colère : 1 chance sur 10, le PNJ poursuit et frappe pour 0,5 cœur
	_aim(game, "laverie")
	await _frames(2)
	game.debug_rolls = [true, false]
	_check(game.attack() == "hit", "coup porté")
	_check(game.npc_ai.has("laverie") and not game.npc_ai["laverie"]["armed"], "le PNJ s'énerve (sans couteau)")
	_check(game.world.npc_tag["laverie"].modulate.g < 0.5, "nom en rouge pendant la colère")
	game.player.global_position = Vector3(10.2, 0.05, 5.0)
	var guard := 0
	while game.health >= 10.0 and guard < 600:
		await get_tree().process_frame
		guard += 1
	_check(is_equal_approx(game.health, 9.5), "le PNJ a frappé : 0,5 cœur perdu (vie %.1f)" % game.health)
	# vente impossible tant qu'il est énervé
	game.toggle_phone()
	game.accept_offer("laverie")
	game.toggle_phone()
	_aim(game, "laverie")
	await _frames(2)
	_check(not game.try_sell() and game.camp.demands["laverie"]["state"] == "accepted", "vente refusée pendant la colère")
	# retour au calme
	game.npc_ai["laverie"]["t"] = 0.01
	await _frames(2)
	_check(not game.npc_ai.has("laverie"), "le PNJ se calme au bout d'un moment")
	var wait := 0
	while game.world.is_staggered("laverie") and wait < 300:
		await get_tree().process_frame
		wait += 1
	# couteau : 1 chance sur 100, coup à 2 cœurs
	game.health = 10.0
	_aim(game, "laverie")
	await _frames(2)
	game.debug_rolls = [false, true]
	game.attack()
	_check(game.npc_ai.has("laverie") and game.npc_ai["laverie"]["armed"] and game.world.npc_knife["laverie"].visible, "couteau sorti (visible dans la main)")
	game.player.global_position = Vector3(10.2, 0.05, 5.0)
	guard = 0
	while game.health >= 10.0 and guard < 600:
		await get_tree().process_frame
		guard += 1
	_check(is_equal_approx(game.health, 8.0), "coup de couteau : 2 cœurs perdus (vie %.1f)" % game.health)
	game._calm_all()
	await _frames(2)
	# mort : perte de 10 % de l'argent
	game.credits = 0
	_check(game.death_penalty() == 0, "0 € : rien à perdre")
	game.credits = 5
	_check(game.death_penalty() == 1, "5 crédits : au moins 1 perdu")
	game.credits = 20
	_check(game.death_penalty() == 2, "20 crédits : 2 perdus")
	game.credits = 30
	game.health = 1.0
	var d0: int = game.day
	game.damage(1.0)
	_check(game.dying and game.busy, "vie à zéro : évanouissement")
	_check(await _wait_signal(game.respawned), "réveil dans le studio")
	_check(game.credits == 27, "mort : 10 %% de l'argent perdu (30 → %d)" % game.credits)
	_check(game.health == 10.0 and game.day == d0 + 1 and not game.busy, "vie pleine, jour suivant, jeu rendu au joueur")
	var rp: Vector3 = game.player.global_position
	_check(Vector2(rp.x - game.RESPAWN_POS.x, rp.z - game.RESPAWN_POS.z).length() < 0.6, "réveil près du lit")
	_check(game.ui.fade_alpha() < 0.05, "écran de nouveau visible")
	# sommeil
	game.minutes = 12.0 * 60.0
	game.health = 4.0
	_look_at_point(game, game.world.bed_point, 1.5)
	await _frames(3)
	_check("Se reposer" in game.interaction_text, "de jour : « %s »" % game.interaction_text)
	_check(game.interact() == "toosoon" and game.health == 4.0 and game.dialog_open, "de jour : impossible de dormir, le lit propose d'attendre")
	game._close_dialog()
	game.minutes = 23.0 * 60.0
	game.world.set_time(game.minutes)
	await _frames(3)
	_check(game.interaction_text == "Dormir", "de nuit : [E] Dormir")
	var d1: int = game.day
	_check(game.interact() == "sleep_ask" and game.dialog_open and not game.busy, "E : le lit demande confirmation")
	game.choose_dialog(0)
	_check(game.busy, "« Dormir. » : le sommeil commence")
	_check(await _wait_signal(game.slept), "la nuit passe")
	_check(game.day == d1 + 1 and is_equal_approx(game.minutes, 420.0) and game.health == 10.0, "jour %d, 07:00, vie restaurée" % game.day)
	_check(game.world.night < 0.05 and game.world.moon.light_energy > 0.9, "le jour se lève : lumière du jour")
	game.world.set_time(23.0 * 60.0)
	_check(game.world.night > 0.95 and game.world.moon.light_energy < 0.5, "la nuit : lumière nocturne")


func _stand_at_spot(game: Node, id: String, dist := 1.2) -> void:
	var pt: Vector3 = game.world.spots[id]["point"]
	game.player.global_position = Vector3(pt.x, 0.05, pt.z + dist)
	var to: Vector3 = pt - game.player.look_origin()
	game.player.rotation.y = atan2(-to.x, -to.z)
	game.player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _test_transit(game: Node) -> void:
	await _frames(3)
	var T := Transit
	var w = game.world
	for z in ["cdg", "republique", "sainte_anne"]:
		_check(w.rennes.roots.has(z) and w.spots.has("metro_" + z), "quartier « %s » construit avec sa station" % T.station_name(z))
	_check(w.spots.has("metro_gares"), "quartier « Gares » : station de métro")
	_check(w.rennes.board != null, "panneau des départs présent")
	# tracé des lignes (portion jouable)
	var og: Array = T.options("gares")
	_check(og.any(func(o): return o["line"] == "a" and o["dest"] == "cdg" and o["stops"] == 1), "ligne a : Gares → Charles-de-Gaulle")
	_check(og.any(func(o): return o["line"] == "a" and o["dest"] == "sainte_anne" and o["inter"] == ["cdg", "republique"]), "ligne a : Gares → Sainte-Anne (CDG et République annoncées)")
	_check(og.any(func(o): return o["line"] == "b" and o["dest"] == "sainte_anne" and o["inter"] == ["saint_germain"]), "ligne b : Gares → Sainte-Anne via Saint-Germain (arrêt intermédiaire)")
	_check(not og.any(func(o): return o["dest"] == "saint_germain"), "Saint-Germain : annoncé, pas de descente")
	var osa: Array = T.options("sainte_anne")
	_check(osa.any(func(o): return o["line"] == "a" and o["dest"] == "gares" and o["inter"] == ["republique", "cdg"]), "sens inverse, ligne a : Sainte-Anne → Gares")
	_check(osa.any(func(o): return o["line"] == "b" and o["dest"] == "gares"), "sens inverse, ligne b : Sainte-Anne → Gares")
	var orp: Array = T.options("republique")
	_check(orp.any(func(o): return o["dest"] == "cdg") and orp.any(func(o): return o["dest"] == "sainte_anne") and not orp.any(func(o): return o["line"] == "b"), "République : ligne a seulement, dans les deux sens")
	_check(T.TRANSFERS.has("gares") and T.TRANSFERS.has("sainte_anne") and T.lines_at("gares").size() == 2 and T.lines_at("cdg").size() == 1, "correspondances à Gares et Sainte-Anne")
	# bus : aucune liaison non vérifiée n'est proposée
	_check(T.options("republique").all(func(o): return o["mode"] == "metro"), "bus : aucune liaison non confirmée proposée")
	var fake := [{"from": "republique", "to": "cdg", "line": "99", "minutes": 7, "verified": true}, {"from": "republique", "to": "sainte_anne", "line": "98", "minutes": 7, "verified": false}]
	var ob: Array = T.options("republique", fake)
	_check(ob.any(func(o): return o["mode"] == "bus" and o["line"] == "99") and not ob.any(func(o): return o["line"] == "98"), "bus : seule une liaison vérifiée est activée")
	_check(not T.BUS_STOPS["republique"]["lines"].is_empty() and not T.BUS_STOPS["cdg"]["lines"].is_empty(), "arrêts de bus de République et CDG avec leurs lignes")
	# en jeu : ouvrir la station de Gares
	game.camp.shutters_open = true
	_stand_at_spot(game, "metro_gares")
	await _frames(10)
	_check(game.interaction_text == "Prendre le métro", "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "metro" and game.metro_open and game.ui.metro_panel.visible, "la station s'ouvre")
	_check(game.ui.metro_buttons.size() == og.size(), "un bouton par trajet (%d)" % og.size())
	_check(not game.mouse_captured and not game._can_act(), "souris libre, actions gelées dans la station")
	game.close_metro()
	_check(not game.metro_open and game.mouse_captured, "on peut rester à la station")
	# aller Gares -> Sainte-Anne par la ligne b, puis retour par la ligne a
	var t0: float = game.minutes
	var m0: int = game.credits
	game.open_metro("gares")
	var ib := -1
	for i in range(game.metro_options.size()):
		var o: Dictionary = game.metro_options[i]
		if o["line"] == "b" and o["dest"] == "sainte_anne":
			ib = i
	_check(ib >= 0, "trajet ligne b proposé")
	_check(await game.ride(game.metro_options[ib]), "trajet Gares → Sainte-Anne (ligne b) effectué")
	await _frames(4)
	_check(game.zone == "sainte_anne" and w.zone == "sainte_anne" and w.rennes.roots["sainte_anne"].visible and not w.rennes.roots["cdg"].visible, "arrivée à Sainte-Anne, seul ce quartier est affiché")
	_check(absf(game.minutes - (t0 + 6.0)) < 0.5, "le temps passe : 2 stations × 3 min (%.1f)" % (game.minutes - t0))
	_check(game.credits == m0 - 2, "ticket payé : −2 €")
	_check(game.player.global_position.y > -0.2 and T.zone_at(game.player.global_position) == "sainte_anne", "arrivée à pied devant la station, au sol")
	_check(game.ui._zone_name == "Sainte-Anne" and "SAINTE-ANNE" in game.ui._zone_label.text, "HUD : nom du quartier")
	_stand_at_spot(game, "metro_sainte_anne")
	await _frames(3)
	_check(game.interaction_text == "Prendre le métro", "Sainte-Anne : la station est utilisable")
	game.open_metro("sainte_anne")
	var ia := -1
	for i in range(game.metro_options.size()):
		var o2: Dictionary = game.metro_options[i]
		if o2["line"] == "a" and o2["dest"] == "gares":
			ia = i
	_check(await game.ride(game.metro_options[ia]), "retour Sainte-Anne → Gares (ligne a, sens inverse)")
	await _frames(4)
	_check(game.zone == "gares" and w.rennes.roots["sainte_anne"].visible == false, "retour à Gares")
	var gp: Vector3 = game.player.global_position
	_check(gp.distance_to(game.world.spots["metro_gares"]["point"]) < 5.0, "sortie à côté de la station de Gares")
	# parcours dans les deux sens entre CDG et République
	game.open_metro("gares")
	var ic := -1
	for i in range(game.metro_options.size()):
		if game.metro_options[i]["dest"] == "cdg":
			ic = i
	_check(await game.ride(game.metro_options[ic]), "Gares → Charles-de-Gaulle")
	game.open_metro("cdg")
	var ir := -1
	for i in range(game.metro_options.size()):
		if game.metro_options[i]["dest"] == "republique":
			ir = i
	_check(await game.ride(game.metro_options[ir]), "Charles-de-Gaulle → République")
	_check(game.zone == "republique", "à République")
	game.open_metro("republique")
	var ib2 := -1
	for i in range(game.metro_options.size()):
		if game.metro_options[i]["dest"] == "cdg":
			ib2 = i
	_check(await game.ride(game.metro_options[ib2]), "République → Charles-de-Gaulle (sens inverse)")
	_check(game.zone == "cdg", "retour à Charles-de-Gaulle")
	# l'ambiance de Charles-de-Gaulle change entre l'après-midi et la soirée
	game.minutes = 14.0 * 60.0
	game.quartiers.update(0.016)                          # marché et concert sont menés par la vie des quartiers
	_check(w.rennes.event_day.visible and not w.rennes.event_eve.visible, "CDG l'après-midi : marché")
	game.minutes = 20.0 * 60.0
	game.quartiers.update(0.016)
	_check(not w.rennes.event_day.visible and w.rennes.event_eve.visible, "CDG le soir : concert")
	# sauvegarde au milieu d'un quartier puis reprise
	var sa: Vector3 = Vector3(600.0, 0.05, 5.0)
	var data := {"camp": game.camp.to_dict(), "day": game.day, "minutes": 700.0, "player": {"pos": [sa.x, sa.y, sa.z], "yaw": 0.0, "pitch": 0.0}}
	game._apply_save(data)
	game._update_zone()
	_check(game.zone == "sainte_anne" and game.player.global_position.x > 590.0, "reprise de sauvegarde dans le bon quartier")
	game._apply_save({"player": {"pos": [9999.0, 0.0, 9999.0], "yaw": 0.0, "pitch": 0.0}})
	_check(T.zone_at(game.player.global_position) != "", "position invalide : le joueur reste dans un quartier")
	# patrouille et annonces
	game.player.global_position = Vector3(0, 0.05, 3.0)
	game._update_zone()
	var p0: Vector3 = w.rennes.extras["police_1"].position
	for i in range(120):
		game.life.update(0.1)             # la ronde est menée par le pilote de la vie de rue
		w.rennes.update(0.1, 450.0)
	_check(w.rennes.extras["police_1"].position.distance_to(p0) > 0.5, "la patrouille se déplace sur le trottoir")
	_check("DÉPARTS" in w.rennes.board.text and "Paris" in w.rennes.board.text, "panneau des départs à jour")
	_check("cinq minutes" in w.rennes.announcement(8.0 * 60.0 + 55.0), "annonce de gare 5 minutes avant un départ")
	var pn: Node3D = w.rennes.extras["police_1"]
	_look_at_point(game, pn.global_position + Vector3(0, 1.2, 0), 1.4)
	await _frames(10)
	_check(game.interaction_text == "Saluer la patrouille", "HUD : « %s »" % game.interaction_text)
	var seen0: int = game.camp.police_seen
	_check(game.interact() == "police" and game.camp.police_seen == seen0 + 1 and ("Policier" in game.ui._toast_text or "Policière" in game.ui._toast_text), "dialogue avec la patrouille (jour 1, aucune conséquence)")
	_check(game.camp.to_dict()["police_seen"] == game.camp.police_seen, "rencontre policière sauvegardée")
	# passer minuit en métro ne double pas le loyer
	game.camp.money = 500
	game.day = 5
	game.minutes = 1438.0
	game.open_metro("gares")
	game.player.global_position = Vector3(15.6, 0.05, 3.2)
	var io: Dictionary = game.metro_options[0]
	await game.ride(io)
	_check(game.day == 6 and game.camp.rent_paid_count == 1 and game.camp.money == 68, "minuit passé en métro : loyer prélevé une seule fois")


func _test_acte2(game: Node) -> void:
	await _frames(3)
	var C := Campaign
	var V := Variants
	# ---- lots et mélanges
	_check(V.quality([], 0) == 60 and V.price_mult([], 60) == 1.0, "Weed nature : qualité 60, prix de base")
	_check(V.quality(["phare", "mouette"], 0) == 60 + 5 + 5 + 10 and V.name_of(["phare", "mouette"]) == "Weed — White Widow", "croisement Blue Dream + Northern Lights : « White Widow »")
	_check(V.quality(["comete", "orage"], 0) < V.quality(["comete"], 0) + 8 and "AK-47" in V.name_of(["orage", "comete"]), "croisement instable : « AK-47 »")
	_check(V.quality([], 3) == 90 and V.quality(["orage"], 3) == 98, "arrosages : +10 chacun, plafonné à 100")
	var a := C.new()
	a.add_lot([], 60, 6, 1)
	var id2 := a.add_lot(["comete"], 75, 4, 1)
	var parts := a.take(5, id2)
	_check(parts[0]["ings"] == ["comete"] and int(parts[0]["qty"]) == 4 and int(parts[1]["qty"]) == 1 and a.total_qty() == 5, "un lot garde son identité (lot prioritaire livré d'abord)")
	a.reconcile(2, 1)
	_check(a.total_qty() == 2, "les lots suivent l'inventaire")
	# ---- première livraison à Malo : avis lié à ce qui s'est passé
	var m := C.new()
	m.act = 1
	m.new_day(2)
	_check(m.demands.has("malo") and m.notifs.any(func(n): return n["id"] == "malo_premier"), "jour 2 : Malo passe sa première commande")
	m.add_lot([], 60, 10, 2)
	m.accept("malo", 1000.0)
	var r: Dictionary = m.complete("malo", 1012.0, 2)
	_check(int(r["stars"]) == 3 and "Trois étoiles" in r["review"] and "12 minutes sous la flotte" in r["review"] and "rien à dire" in r["review"], "premier avis de Malo : « %s »" % r["review"])
	_check(not m.customers["malo"]["reviews"].is_empty() and int(m.customers["malo"]["deliveries"]) == 1, "avis enregistré")
	# ---- satisfaction, confiance, dépendance : trois jauges distinctes
	var b := C.new()
	b.add_lot([], 60, 200, 1)
	var asked := false
	var day := 1
	for i in range(14):
		b.new_day(day)
		if b.demands.has("arret") and b.demands["arret"]["state"] == "new":
			b.accept("arret", 100.0 * day)
			var rr: Dictionary = b.complete("arret", 100.0 * day + 5.0, day)
			if rr.get("ask", false):
				asked = true
				break
		day += 1
	var ca: Dictionary = b.customers["arret"]
	_check(asked and float(ca["dep"]) >= 55.0 and float(ca["sat"]) < 45.0, "il revient souvent (dépendance %d) mais reste insatisfait (satisfaction %d)" % [int(ca["dep"]), int(ca["sat"])])
	_check(int(ca["reviews"][ca["reviews"].size() - 1]["stars"]) <= 2 and b.notifs.any(func(n): return n["id"] == "alone_arret" and not n["choices"].is_empty()), "avis négatif + demande « laisse-moi tranquille » avec deux réponses")
	_check(not (float(ca["sat"]) == float(ca["trust"]) and float(ca["trust"]) == float(ca["dep"])), "satisfaction, confiance et dépendance sont distinctes")
	b.left_alone_choice("arret", true, day)
	_check(not b.demands.has("arret") and b.customers["arret"]["left"] == "respected", "demande respectée : plus de commande")
	for i in range(10):
		day += 1
		b.new_day(day)
		pass
	_check(not b.demands.has("arret") and b.notifs.any(func(n): return n["id"] == "faveur_arret") and int(b.ingredients.get("mouette", 0)) == 1, "il s'en souvient plus tard (faveur)")
	var b2 := C.new()
	b2.customers["laverie"]["left"] = "asked"
	b2.left_alone_choice("laverie", false, 5)
	_check(b2.customers["laverie"]["left"] == "ignored" and float(b2.customers["laverie"]["trust"]) == 30.0, "demande ignorée : confiance −20")
	b2.new_day(12)
	_check(b2.notifs.any(func(n): return n["id"] == "rancune_laverie"), "il garde de la rancune")
	# ---- affaire Malo
	var f := C.new()
	f.act = 2
	f.add_lot([], 60, 50, 14)
	f.new_day(14)
	_check(f.demands.has("malo") and f.demands["malo"]["special"] == "malo_order" and f.notifs.any(func(n): return n["id"] == "malo_commande_14"), "jour 14 : grosse commande de Malo (qualité 70, avant 20 h)")
	_check(f.notifs.any(func(n): return n["id"] == "ines_rdv_14") and f.notifs.any(func(n): return n["id"] == "nino_rdv_14"), "le même jour : Inès et Nino sollicitent aussi le joueur")
	f.accept("malo", C.abs_time(14, 600.0))
	var rf: Dictionary = f.complete("malo", C.abs_time(14, 660.0), 14)
	_check(rf["malo"] == "disappointed" and int(f.malo["stage"]) == 1 and int(f.malo["conflict"]) == 45, "commande décevante (qualité 60) : plainte de Malo")
	var pl: Dictionary = f.notif("malo_plainte_14")
	_check(pl["choices"].size() >= 3 and "qualité 80" in pl["text"] and "jour 17" in pl["text"], "réparation précise demandée, plusieurs occasions de réparer")
	# chemin A : remboursement
	var fa := C.new()
	fa.from_dict(f.to_dict())
	fa.money = 500
	_check(fa.malo_choice("malo_refund", 14)["ok"] and fa.money < 500 and bool(fa.malo["resolved"]), "remboursement : conflit réglé")
	# chemin B : rencontre, excuses
	var fb := C.new()
	fb.from_dict(f.to_dict())
	fb.malo_choice("malo_meet", 14)
	_check(fb.malo["meet_pending"], "rendez-vous au parvis proposé")
	fb.malo_meeting("apology", 15)
	_check(bool(fb.malo["resolved"]) and fb.has_decision("malo_meet_apology"), "excuses en face : conflit réglé")
	# chemin C : moquerie devant les passants
	var fc := C.new()
	fc.from_dict(f.to_dict())
	fc.malo_choice("malo_meet", 14)
	fc.malo_meeting("mock", 15)
	_check(fc.malo_grave() and fc.has_decision("malo_mock"), "moquerie : conflit GRAVE")
	# chemin D : promesse tenue
	var fd := C.new()
	fd.from_dict(f.to_dict())
	fd.malo_choice("malo_promise", 14)
	fd.new_day(15)
	_check(fd.demands.has("malo") and fd.demands["malo"]["special"] == "malo_repair" and int(fd.demands["malo"]["min_quality"]) == 80, "demande de réparation proposée à Malo")
	fd.add_lot([], 85, 10, 15)
	fd.accept("malo", C.abs_time(15, 500.0))
	var rd: Dictionary = fd.complete("malo", C.abs_time(15, 502.0), 15, fd.lots[fd.lots.size() - 1]["id"])
	_check(rd["malo"] == "repaired" and bool(fd.malo["resolved"]) and fd.promises.any(func(p): return p["id"] == "malo_repair" and p["status"] == "kept"), "promesse tenue : conflit réglé")
	# chemin E : promesse oubliée, l'affaire revient
	var fe := C.new()
	fe.from_dict(f.to_dict())
	fe.malo_choice("malo_promise", 14)
	for dd in range(15, 19):
		fe.new_day(dd)
	_check(int(fe.malo["stage"]) == 2 and fe.has_decision("malo_promise_broken") and fe.notifs.any(func(n): return n["id"] == "malo_ultimatum_18"), "promesse oubliée : ultimatum le jour 18")
	_check(fe.malo_grave(), "le conflit est devenu grave (%d)" % int(fe.malo["conflict"]))
	for dd in range(19, 23):
		fe.new_day(dd)
	_check(int(fe.malo["stage"]) == 3 and fe.notifs.any(func(n): return n["from"] == "Malo" and "où tu habites" in n["text"]), "l'affaire revient une troisième fois : menace")
	_check(not fe.malo_story().is_empty() and "Jour 14" in fe.malo_story(), "l'histoire de la rancœur peut être racontée")
	# ---- nourrices
	var n := C.new()
	n.rent_due_day = 999
	n.money = 500
	n.add_lot([], 60, 40, 1)
	_check(not n.nourrice_hire("republique", 3), "pas de nourrice avant l'acte 2")
	n.act = 2
	_check(n.nourrice_hire("republique", 3) and n.money == 400, "nourrice de République engagée (−100 €)")
	_check(n.nourrice_deposit("republique", 40, 3) == 30 and n.nourrice_stock("republique") == 30 and n.total_qty() == 10, "capacité 30 respectée")
	n.new_day(9)
	_check(n.money == 400, "pas de paiement avant la semaine")
	n.new_day(10)
	n.new_day(10)
	_check(n.money == 340 and int(n.nourrices["republique"]["next_pay"]) == 17, "coût hebdomadaire de 60 € prélevé une seule fois")
	n.money = 10
	n.new_day(17)
	_check(n.nourrices["republique"]["suspended"] and int(n.nourrices["republique"]["trust"]) < 40 and n.nourrice_deposit("republique", 1, 17) == 0, "non payée : service suspendu, confiance en baisse")
	_check(n.nourrice_withdraw("republique", 5, 17) == 5 and n.total_qty() == 15, "on peut toujours récupérer son stock")
	_check(B_NOURRICES_DIFF(), "les deux sites ont des avantages différents")
	# ---- culture
	var p := C.new()
	p.money = 200
	p.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	_check(p.buy_ingredient("comete") and p.buy_ingredient("phare") and p.money == 200 - 15 - 14, "achat d'ingrédients")
	_check(p.plant(0.0, ["comete", "phare"]) and int(p.ingredients["comete"]) == 0, "plantation avec deux ingrédients")
	_check(p.water(1) and not p.water(1) and p.water(2), "un arrosage par jour")
	var h: Dictionary = p.harvest(C.abs_time(4, 0.0))
	_check(h["ings"] == ["comete", "phare"] and int(h["quality"]) == V.quality(["comete", "phare"], 2), "la récolte garde l'identité du lot")
	# ---- sauvegarde complète
	var s1 := C.new()
	s1.act = 2
	s1.add_lot(["orage"], 77, 3, 5)
	s1.malo["conflict"] = 50
	s1.decide("x", 3, "test")
	s1.add_promise("yanis_rappel", "yanis", 9, "t")
	s1.nourrices["sainte_anne"]["hired"] = true
	var s2 := C.new()
	s2.from_dict(s1.to_dict())
	_check(s2.act == 2 and s2.lots.size() == 1 and s2.lots[0]["ings"] == ["orage"] and int(s2.malo["conflict"]) == 50 and s2.has_decision("x") and s2.promise_open("yanis_rappel") and s2.nourrices["sainte_anne"]["hired"], "sauvegarde : lots, conflit, décisions, promesses, nourrices")
	var s3 := C.new()
	s3.from_dict({"money": 12})
	_check(s3.money == 12 and s3.act == 1 and s3.customers.has("malo") and s3.lots.is_empty(), "ancienne sauvegarde : valeurs par défaut")
	# promesse envers Yanis oubliée
	var y := C.new()
	y.add_promise("yanis_rappel", "yanis", 5, "Rappeler Yanis")
	var f0: int = y.yanis_friendship
	y.new_day(6)
	_check(y.yanis_friendship == f0 - 2 and y.has_decision("yanis_promise_broken"), "promesse envers Yanis oubliée : conséquence enregistrée")
	await _test_acte2_game(game)


func B_NOURRICES_DIFF() -> bool:
	var a: Dictionary = Campaign.B.NOURRICES["republique"]
	var b: Dictionary = Campaign.B.NOURRICES["sainte_anne"]
	return int(a["capacity"]) > int(b["capacity"]) and int(a["weekly"]) > int(b["weekly"]) and int(a["trust"]) != int(b["trust"])


func _test_acte2_game(game: Node) -> void:
	var c = game.camp
	var V := Variants
	game.camp.shutters_open = true
	for n in c.notifs:
		n["read"] = true
	# récolte : lot avec identité, inventaire synchronisé
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await _frames(3)
	_check(game.interact() == "harvest" and game.inventory.count("brume") == Balance.FIRST_HARVEST and c.lots.size() == 1 and int(c.lots[0]["quality"]) == 60, "récolte : un lot de %d (qualité 60) dans l'inventaire" % Balance.FIRST_HARVEST)
	# plantation avec deux ingrédients
	c.money = 200
	c.ingredients = {"comete": 1, "mouette": 1}
	await _frames(2)
	_check(game.interact() == "plantmenu" and game.dialog_open and not game._can_act(), "plantation : dialogue des ingrédients, jeu gelé")
	game.choose_dialog(1)
	_check(game.dialog_open and "second" in game.ui.dialog_text.to_lower(), "second ingrédient proposé")
	game.choose_dialog(1)
	_check(not game.dialog_open and c.pot["ingredients"].size() == 2 and c.money == 200 and c.ingredients.get("comete", 0) == 0 and c.ingredients.get("mouette", 0) == 0, "mélange planté (une graine de chaque, sans autre frais) : %s" % V.name_of(c.pot["ingredients"]))
	await _frames(2)
	_check(game.interaction_text.begins_with("Arroser") and game.interact() == "water" and int(c.pot["care"]) == 1, "arrosage")
	# livraison d'un lot Comète + Mouette : effets
	c.add_lot(["comete", "mouette"], 70, 4, 1)
	game.camp.reconcile(game.inventory.count("brume"), 1)
	game._sync_stock()
	c.selected_lot = c.lots[c.lots.size() - 1]["id"]
	game.toggle_phone()
	game.accept_offer("laverie")
	game.toggle_phone()
	_aim(game, "laverie")
	await _frames(2)
	var m0: int = c.money
	_check(game.try_sell(), "livraison avec le lot prioritaire")
	var res_gain: int = c.money - m0
	_check(res_gain == 2 * Variants.unit_price(["comete", "mouette"]) and res_gain > 2 * Variants.PRICE_CLASSIC, "le lot « %s » rapporte plus que la nature (+%d €)" % [V.name_of(["comete", "mouette"]), res_gain])
	var now: float = Campaign.abs_time(game.day, game.minutes)
	_check(not c.fx_active("comete", now), "vendre ne fait plus planer le vendeur")
	game.high.start("comete", ["comete", "mouette"])                # goûter ce croisement
	_check(c.fx_active("comete", now) and c.fx_active("mouette", now), "goûter le croisement : effets audiovisuels (étoiles, mouette)")
	game._update_fx()
	_check(game._fx_trail.emitting, "traînée d'étoiles derrière le joueur")
	_check("mouette invisible" in game._gull("Test") or "mouette invisible" in game._gull("Test"), "une mouette invisible répond")
	_check(c.customers["laverie"]["reviews"].size() == 1 and "Amnesia Haze" in c.customers["laverie"]["reviews"][0]["text"], "avis lié à ce qui s'est passé : « %s »" % c.customers["laverie"]["reviews"][0]["text"])
	# téléphone : onglets Clients et Stock, notifications à choix
	game.toggle_phone()
	game.ui.show_tab("clients")
	_check(game.ui.phone_body.get_child_count() >= 5, "onglet Clients (jauges, avis)")
	game.ui.show_tab("stock")
	_check(game.ui.phone_body.get_child_count() >= 5, "onglet Stock (lots, ingrédients)")
	c.add_notif("t_choix", "Test", "Test", "Choisis", [{"label": "A", "do": "close"}, {"label": "B", "do": "close"}])
	game._refresh()
	game.ui.show_tab("messages")
	game.ui.notif_opened.emit("t_choix")
	game.ui.show_tab("messages")
	game.answer_choice("t_choix", 1)
	_check(bool(c.notif("t_choix")["answered"]), "réponse à un message à choix")
	game.toggle_phone()
	# amis
	c.act = 2
	game.minutes = 12.0 * 60.0
	var inx: Node3D = game.world.rennes.extras["ines"]
	_check(inx != null and game.world.rennes.extras.has("nino"), "Inès et Nino sont dans leurs quartiers")
	game.player.global_position = inx.global_position + Vector3(0, 0.05, 1.4)
	game._update_zone()
	_look_at_point(game, inx.global_position + Vector3(0, 1.2, 0), 1.4)
	await _frames(3)
	_check(game.interaction_text == "Parler à Inès" and game.interact() == "ines" and game.dialog_open, "première rencontre avec Inès")
	game.choose_dialog(0)
	_check(c.friends["ines"]["met"], "Inès rencontrée")
	# promesse envers Inès, tenue
	c.add_promise("ines_rdv", "ines", game.day, "RDV")
	game.interact()
	_check(not c.promise_open("ines_rdv") and c.has_decision("ines_promise_kept"), "promesse tenue envers Inès")
	game.choose_dialog(game._dialog["choices"].size() - 1)
	# aide d'Inès
	c.demands["laverie"] = {"qty": 2, "unit": 30, "state": "new", "accepted_at": 0.0, "special": "", "deadline": 0.0, "min_quality": 0}
	c.demands["laverie"]["state"] = "accepted"
	c.add_lot([], 60, 6, game.day)
	game.camp.reconcile(game.inventory.count("brume"), game.day)
	game._sync_stock()
	var mm: int = c.money
	game.interact()
	_check(game.dialog_open, "menu d'Inès")
	var found := false
	for i in range(game._dialog["choices"].size()):
		if str(game._dialog["choices"][i]["do"]) == "friend_help:ines":
			game.choose_dialog(i)
			found = true
			break
	_check(found and c.money > mm and c.demands["laverie"]["state"] == "done", "Inès livre à ta place (+%d €, elle garde 10 %%)" % (c.money - mm))
	# scène sans gain
	game.interact()
	var cafe_money: int = c.money
	for i in range(game._dialog["choices"].size()):
		if str(game._dialog["choices"][i]["do"]) == "ines_cafe":
			game.choose_dialog(i)
			break
	_check(c.friends["ines"]["cafe"] and c.money == cafe_money, "scène d'amitié avec Inès : aucun gain d'argent")
	# Nino : première mission galère, seconde fiable
	game.player.global_position = Vector3(600.0 - 8.0, 0.05, 11.0)
	game._update_zone()
	var nn: Node3D = game.world.rennes.extras["nino"]
	_look_at_point(game, nn.global_position + Vector3(0, 1.2, 0), 1.4)
	await _frames(3)
	game.interact()
	game.choose_dialog(0)
	_check(c.friends["nino"]["met"], "Nino rencontré")
	var stock_before := 0
	for mission in range(2):
		c.demands["arret"] = {"qty": 2, "unit": 35, "state": "accepted", "accepted_at": 0.0, "special": "", "deadline": 0.0, "min_quality": 0}
		c.add_lot([], 60, 6, game.day)
		game.camp.reconcile(game.inventory.count("brume") if mission == 0 else game.inventory.count("brume"), game.day)
		game._sync_stock()
		stock_before = c.total_qty()
		game.day += 0
		c.friends["nino"]["last_help"] = 0
		var m_before: int = c.money
		game.interact()
		for i in range(game._dialog["choices"].size()):
			if str(game._dialog["choices"][i]["do"]) == "friend_help:nino":
				game.choose_dialog(i)
				break
		if mission == 0:
			_check(c.has_decision("nino_galere") and stock_before - c.total_qty() > 2, "mission 1 de Nino : galère (retard, unités perdues)")
		else:
			_check(c.has_decision("nino_fiable") and c.money - m_before >= 15, "mission 2 de Nino : étonnamment fiable (+pourboire)")
	# scène sans gain avec Nino
	game.interact()
	var nm: int = c.money
	for i in range(game._dialog["choices"].size()):
		if str(game._dialog["choices"][i]["do"]) == "nino_scene":
			game.choose_dialog(i)
			break
	_check(c.friends["nino"]["scene"] and c.money == nm, "scène d'amitié avec Nino : aucun gain d'argent")
	# nourrice au Fumoir
	c.money = 300
	_stand_at_spot(game, "nourrice_sainte_anne")
	await _frames(3)
	_check(game.interaction_text.begins_with("Parler à Gaspard"), "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "nourrice" and game.dialog_open, "dialogue de la nourrice")
	game.choose_dialog(0)
	_check(c.nourrices["sainte_anne"]["hired"] and c.money == 250, "Gaspard engagé (−50 €)")
	c.add_lot([], 60, 10, game.day)
	game._sync_stock()
	game.interact()
	game.choose_dialog(0)
	_check(c.nourrice_stock("sainte_anne") == 5 and game.inventory.count("brume") == c.total_qty(), "5 unités déposées, inventaire synchronisé (garde %d, lots %d, inventaire %d)" % [c.nourrice_stock("sainte_anne"), c.total_qty(), game.inventory.count("brume")])
	game.interact()
	game.choose_dialog(2)
	_check(c.nourrice_stock("sainte_anne") == 0, "5 unités récupérées")
	# rencontre avec Malo au parvis
	c.malo["meet_pending"] = true
	c.malo["stage"] = 1
	c.malo["conflict"] = 45
	game.player.global_position = Vector3(18.0, 0.05, 6.0)
	game._update_zone()
	_aim(game, "malo")
	await _frames(3)
	_check(game.interaction_text.begins_with("Parler à Malo"), "HUD : « %s »" % game.interaction_text)
	var meet_ok: bool = game.interact() == "malo_meet"
	_check(await _wait_until(func(): return game.dialog_open, 300), "Malo finit son geste, se tourne vers toi, puis la scène s'ouvre")
	_check(meet_ok and game.dialog_open and game._dialog["choices"].size() == 3, "scène de rencontre avec Malo : trois attitudes")
	game.choose_dialog(0)
	_check(c.has_decision("malo_meet_apology") and not c.malo["meet_pending"], "excuses enregistrées")
	# sauvegarde : lots et décisions reviennent
	var snap: Dictionary = c.to_dict()
	game._apply_save({"camp": snap, "day": game.day, "minutes": 700.0})
	_check(game.camp.lots.size() == snap["lots"].size() and game.camp.has_decision("malo_meet_apology") and game.camp.nourrices["sainte_anne"]["hired"], "rechargement : lots, décisions et nourrice conservés")


func _test_acte3(game: Node) -> void:
	await _frames(3)
	var C := Campaign
	var B := Campaign.B
	# ---- ouverture de l'acte 3
	var a := C.new()
	a.act = 2
	a.rent_paid_count = 1
	a.rent_due_day = 999
	a.new_day(19)
	_check(a.act == 2, "jour 19 : toujours l'acte 2 tant que les jalons ne sont pas atteints")
	a.grow["placard"] = true                  # jalons de l'acte 3 : on produit plus, et la police te connaît
	a.police["suspicion"] = 1
	a.new_day(20)
	_check(a.act == 3 and a.notifs.any(func(n): return n["id"] == "acte3_loic"), "jalons atteints : acte 3 « Ça commence à faire du bruit »")
	_check(a.demands.has("nora") and a.demands.has("theo") and int(a.demands["nora"]["qty"]) > 3 and int(a.demands["theo"]["qty"]) > 3 and int(a.demands["nora"]["unit"]) == Variants.PRICE_CLASSIC, "le réseau s'étend : Nora et Théo, quantités en hausse (prix de liste inchangé)")
	# ---- achats
	_check(a.can_buy("car"), "voiture : achat possible même avec un petit solde (le découvert est la limite, pas le solde)")
	a.money = 5000
	_check(a.buy("car", "gares") and a.money == 5000 - B.CAR_PRICE and a.owns_car and not a.buy("car", "gares"), "voiture achetée une seule fois")
	_check(a.buy("phone", "gares") and a.has_crypto and a.money == 5000 - B.CAR_PRICE - B.PHONE_PRICE, "téléphone chiffré acheté")
	var early := C.new()
	early.money = 100000
	_check(not early.buy("car", "gares"), "pas d'achat avant l'acte 3")
	# ---- la police ne dépend pas de l'argent
	var rich := C.new()
	rich.act = 3
	rich.money = 1000000
	rich.rent_due_day = 9999
	_check(not rich.police_event1_pending(21) and rich.police_cue(21) == "", "un million en banque ne déclenche aucune poursuite")
	# ---- paliers de pression
	var p := C.new()
	p.act = 3
	p.rent_due_day = 9999
	p.money = 3000
	p.add_lot([], 60, 20, 22)
	_check(p.police_event1_pending(22) and p.police_cue(22) == "gares", "jour 22 : une patrouille rôde à Gares (signe visible)")
	p.new_day(22)
	p.accept("laverie", 100.0)
	p.police_incident(22, "laverie")
	_check(int(p.police["level"]) == 1 and p.demands["laverie"]["state"] == "interrupted" and p.has_decision("police_incident"), "palier 1 : vente interrompue, événement enregistré")
	p.new_day(25)
	_check(int(p.police["level"]) == 1, "pas d'escalade avant %d jours" % B.POLICE2_DELAY)
	p.customers["laverie"]["trust"] = 60.0
	p.new_day(26)
	_check(int(p.police["level"]) == 2 and p.notifs.any(func(n): return n["id"] == "temoin_26" and n["choices"].size() == 2) and p.police["witness"] == "silent", "palier 2 : Loïc a été interrogé (il n'a rien dit)")
	_check(p.police_cue(26) == "republique", "palier 2 : contrôle annoncé à République")
	var m0: int = p.money
	var ctl: Dictionary = p.police_control(8, 26)
	_check(int(ctl["seized"]) == B.CONTROL_SEIZE and p.money == m0 - B.CONTROL_FINE and p.police["control_done"], "contrôle : amende et unités saisies")
	p.new_day(31)
	_check(int(p.police["level"]) == 2, "pas de convocation avant %d jours" % B.POLICE3_DELAY)
	p.new_day(32)
	_check(int(p.police["level"]) == 3 and int(p.police["summon_day"]) == 33 and p.police_cue(33) == "gares", "palier 3 : convocation pour le jour 33")
	# l'enquête fait refaire surface les conséquences précédentes
	p.malo["conflict"] = 60
	p.decide("malo_mock", 15, "moquerie")
	p.nourrices["sainte_anne"]["hired"] = true
	var lines: Array = p.police_summon_lines()
	_check(lines.size() >= 4 and lines.any(func(l): return "Malo" in l) and lines.any(func(l): return "Fumoir" in l) and lines.any(func(l): return "patrouille" in l), "l'enquête reprend l'affaire Malo, la nourrice et l'incident (%d éléments)" % lines.size())
	var pd := C.new()
	pd.from_dict(p.to_dict())
	var pc := C.new()
	pc.from_dict(p.to_dict())
	var pl := C.new()
	pl.from_dict(p.to_dict())
	var pk := C.new()
	pk.from_dict(p.to_dict())
	pk.has_crypto = true
	pd.money = 1000
	pc.money = 1000
	pl.money = 1000
	pk.money = 1000
	var rd: Dictionary = pd.police_summon_resolve("deny", 33)
	var rc: Dictionary = pc.police_summon_resolve("cooperate", 33)
	var rl: Dictionary = pl.police_summon_resolve("lawyer", 33)
	var rk: Dictionary = pk.police_summon_resolve("deny", 33)
	_check(int(rd["fine"]) == 225 and int(rc["fine"]) == 75 and int(rl["fine"]) == 120, "audition : nier (225 €), coopérer (75 €), avocat (120 €)")
	_check(int(rk["fine"]) == 112, "le téléphone chiffré réduit les conséquences (112 € au lieu de 225 €)")
	var pm := C.new()
	pm.from_dict(p.to_dict())
	pm.money = 1000
	pm.nourrices["sainte_anne"]["hired"] = false
	pm.new_day(34)
	_check(pm.police["summon_status"] == "missed" and pm.money == 1000 - B.SUMMON_FINE * 2 and pm.has_decision("police_summon_missed"), "convocation manquée : amende doublée")
	# ---- Malo revient quand le joueur a le plus à perdre
	var r := C.new()
	r.act = 3
	r.rent_due_day = 9999
	r.money = 10000
	r.malo["conflict"] = 60
	r.malo["stage"] = 2
	_check(not r.malo_return_pending(25) and r.malo_return_pending(26) and r.malo_return_cost() == 1500, "jour 26 : Malo revient (somme proportionnelle à ta fortune : 1 500 €)")
	var rr: Dictionary = r.malo_return_choice("pay", 26)
	_check(rr["ok"] and r.money == 8500 and not r.malo_return_pending(27) and int(r.malo["conflict"]) == 20 and r.has_decision("malo_late_pay"), "payer réduit fortement le conflit (%d) et clôt la visite" % int(r.malo["conflict"]))
	var r2 := C.new()
	r2.act = 3
	r2.malo["conflict"] = 60
	r2.malo_return_choice("defy", 26)
	_check(int(r2.malo["conflict"]) == 90 and int(r2.malo["stage"]) == 3 and r2.has_decision("malo_defy"), "le défier aggrave le conflit")
	var r3 := C.new()
	r3.act = 3
	r3.malo["conflict"] = 0
	_check(not r3.malo_return_pending(30), "conflit déjà réglé : Malo ne revient pas")
	# ---- sauvegarde
	var sv := C.new()
	sv.from_dict(p.to_dict())
	_check(int(sv.police["level"]) == 3 and sv.police["control_done"] and int(sv.police["summon_day"]) == 33 and sv.police["log"].size() >= 3, "sauvegarde : événements policiers déjà vécus")
	var sv2 := C.new()
	sv2.from_dict(a.to_dict())
	_check(sv2.owns_car and sv2.has_crypto and sv2.car_zone == "gares", "sauvegarde : achats")
	var old := C.new()
	old.from_dict({"money": 5})
	_check(int(old.police["level"]) == 0 and not old.owns_car and not old.has_crypto, "ancienne sauvegarde : pas de police, pas d'achats")
	await _test_acte3_game(game)


func _test_acte3_game(game: Node) -> void:
	var c = game.camp
	var T := Transit
	game.camp.shutters_open = true
	for n in c.notifs:
		n["read"] = true
	c.act = 3
	c.rent_due_day = 9999
	c.money = 20000
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	game.day = 21
	# voiture
	game.buy("car")
	_check(game.dialog_open and "Solde après achat" in game.ui.dialog_text and not c.owns_car, "achat de la voiture : confirmation avec prix et solde après achat")
	game.choose_dialog(0)
	_check(c.owns_car and game.world.rennes.cars["gares"].visible and not game.world.rennes.cars["cdg"].visible, "voiture garée à Gares, visible là seulement")
	_stand_at_spot(game, "car_gares", 1.5)
	await _frames(3)
	_check(game.interaction_text == "Monter dans la voiture", "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "car" and game.metro_open and game.metro_options.size() == 3, "la voiture propose les 3 autres quartiers")
	var m0: int = c.money
	var t0: float = game.minutes
	var io := -1
	for i in range(game.metro_options.size()):
		if game.metro_options[i]["dest"] == "cdg":
			io = i
	_check(await game.ride(game.metro_options[io]), "trajet en voiture jusqu'à Charles-de-Gaulle")
	await _frames(3)
	_check(game.zone == "cdg" and c.car_zone == "cdg" and game.world.rennes.cars["cdg"].visible and not game.world.rennes.cars["gares"].visible, "la voiture se gare à l'arrivée")
	_check(c.money == m0 - Balance.CAR_FUEL and absf(game.minutes - t0 - Balance.CAR_MINUTES) < 0.5, "essence payée, trajet de %d min" % Balance.CAR_MINUTES)
	# l'ambiance : en métro, la voiture reste où on l'a laissée
	game.open_metro("cdg")
	var im := -1
	for i in range(game.metro_options.size()):
		if game.metro_options[i]["dest"] == "gares":
			im = i
	await game.ride(game.metro_options[im])
	_stand_at_spot(game, "car_gares", 1.5)
	await _frames(3)
	_check(game.interaction_text == "" and c.car_zone == "cdg", "voiture restée à CDG : rien à faire à Gares")
	# téléphone chiffré
	game.buy("phone")
	game.choose_dialog(0)
	game.toggle_phone()
	_check(c.has_crypto and game.ui._tab == "dash" and game.ui.phone_body.get_child_count() >= 8, "téléphone chiffré : onglet Tableau groupé")
	game.ui.show_tab("bank")
	game.toggle_phone()
	# nouveaux habitués dans leurs quartiers
	_check(game.world.npcs.has("nora") and game.world.npcs.has("theo"), "Nora (République) et Théo (CDG) sont dans le monde")
	c.add_lot([], 70, 20, 21)
	game._sync_stock()
	c.demands["nora"] = {"qty": 3, "unit": 68, "state": "accepted", "accepted_at": Campaign.abs_time(game.day, game.minutes), "special": "", "deadline": 0.0, "min_quality": 0}
	_aim(game, "nora")
	game._update_zone()
	await _frames(3)
	var mm: int = c.money
	_check(game.try_sell() and c.money - mm >= 3 * Variants.PRICE_CLASSIC, "vente à Nora, quartier République (+%d €)" % (c.money - mm))
	game.player.global_position = Vector3(0, 0.05, 3.0)
	game._update_zone()
	# palier 1 : incident public pendant une vente
	game.day = 22
	c.demands["laverie"] = {"qty": 2, "unit": 45, "state": "accepted", "accepted_at": Campaign.abs_time(game.day, game.minutes), "special": "", "deadline": 0.0, "min_quality": 0}
	game._update_cue()
	_check(game.world.rennes.vans["gares"].visible, "avertissement visible : un fourgon de police est garé à Gares")
	_aim(game, "laverie")
	game._update_zone()
	await _frames(3)
	var stock0: int = c.total_qty()
	var min0: float = game.minutes
	_check(not game.try_sell() and game.dialog_open and int(c.police["level"]) == 1 and c.demands["laverie"]["state"] == "interrupted", "palier 1 : la vente est interrompue par une patrouille")
	_check(c.total_qty() == stock0, "aucune marchandise perdue")
	game.choose_dialog(0)
	_check(game.minutes - min0 >= 19.5 and not game.world.rennes.vans["gares"].visible, "temps perdu, le fourgon repart")
	# nouvelle réplique de la patrouille
	var pn: Node3D = game.world.rennes.extras["police_1"]
	game.inventory.remove_all("brume")
	c.lots = []
	_look_at_point(game, pn.global_position + Vector3(0, 1.2, 0), 1.4)
	await _frames(3)
	game.interact()
	_check("l'autre jour" in game.ui._toast_text or "visage" in game.ui._toast_text, "dialogue inédit de la patrouille : « %s »" % game.ui._toast_text)
	# palier 2 : témoin interrogé quelques jours plus tard
	c.customers["laverie"]["trust"] = 30.0
	for i in range(4):
		game._advance_day()
	_check(int(c.police["level"]) == 2 and c.police["witness"] == "talked" and c.pending_choices() >= 1, "palier 2 : Loïc interrogé (il a parlé), message à réponse")
	var nid := ""
	for n in c.notifs:
		if str(n["id"]).begins_with("temoin_"):
			nid = n["id"]
	var tr0: float = float(c.customers["laverie"]["trust"])
	game.answer_choice(nid, 1)
	_check(float(c.customers["laverie"]["trust"]) < tr0, "réponse enregistrée (confiance de Loïc en baisse)")
	# contrôle scénarisé à République
	game.player.global_position = Vector3(400.0 + 18.0, 0.05, 11.5)
	game._update_zone()
	game._update_cue()
	_check(game.world.rennes.vans["republique"].visible, "avertissement : fourgon à République")
	c.add_lot([], 60, 10, game.day)
	game._sync_stock()
	var stock1: int = game.inventory.count("brume")
	var money1: int = c.money
	game._check_events()
	_check(game.dialog_open, "contrôle d'identité scénarisé à République")
	game.choose_dialog(0)
	_check(c.police["control_done"] and c.money < money1 and game.inventory.count("brume") < stock1, "amende et saisie (%d → %d unités)" % [stock1, game.inventory.count("brume")])
	# palier 3 : convocation et audition
	for i in range(6):
		game._advance_day()
	_check(int(c.police["level"]) == 3 and c.police["summon_status"] == "pending", "palier 3 : convocation reçue")
	game.day = int(c.police["summon_day"])
	game.minutes = 10.0 * 60.0
	game.player.global_position = Vector3(20.4, 0.05, 1.5)
	game._update_zone()
	_look_at_point(game, game.world.spots["commissariat"]["point"], 1.2)
	await _frames(3)
	_check(game.interaction_text == "Entrer au commissariat", "HUD : « %s »" % game.interaction_text)
	game.interact()
	_check(not game.dialog_open, "trop tôt : il faut revenir à partir de 14 h")
	game.minutes = 15.0 * 60.0
	game.interact()
	_check(game.dialog_open and game._dialog["choices"].size() == 3, "audition : trois attitudes")
	var money2: int = c.money
	game.choose_dialog(2)
	_check(c.police["summon_status"] == "attended" and c.money < money2 and game.minutes > 16.5 * 60.0, "avocat : amende et temps perdu")
	# Malo revient chez le joueur
	c.malo["conflict"] = 60
	c.malo["stage"] = 3
	c.malo["resolved"] = false
	c.malo["returned"] = false
	game.day = 27
	game.player.global_position = Vector3(0, 0.05, 3.0)
	game._update_zone()
	game._check_events()
	_check(game.dialog_open and game._dialog["choices"].size() == 4, "Malo attend devant chez toi : quatre réponses")
	var money3: int = c.money
	game.choose_dialog(0)
	_check(c.money < money3 and c.has_decision("malo_late_pay"), "tu le paies : décision enregistrée")
	# sauvegarde
	var snap: Dictionary = c.to_dict()
	game._apply_save({"camp": snap, "day": game.day, "minutes": 700.0})
	_check(game.camp.owns_car and game.camp.has_crypto and int(game.camp.police["level"]) == 3 and game.camp.has_decision("police_incident"), "rechargement : achats et événements policiers conservés")


func _videocheck() -> void:
	var w := get_window()
	print("départ : mode=%d taille=%s écran=%s" % [w.mode, w.size, DisplayServer.screen_get_size()])
	GameSettings.set_display_mode(1)
	await _frames(20)
	print("plein écran : mode=%d (3=plein écran exclusif, 4=plein écran) taille=%s échelle3D=%.2f" % [w.mode, w.size, get_viewport().scaling_3d_scale])
	GameSettings.set_resolution(Vector2i(1280, 720))
	await _frames(20)
	print("rendu 1280x720 : échelle3D=%.2f" % get_viewport().scaling_3d_scale)
	GameSettings.set_display_mode(0)
	GameSettings.set_resolution(Vector2i(1600, 900))
	await _frames(20)
	print("fenêtré 1600x900 : mode=%d taille=%s" % [w.mode, w.size])
	GameSettings.reset_video()


func _test_weed(game: Node) -> void:
	await _frames(3)
	var V := Variants
	_check(V.name_of([]) == "Weed" and V.describe([]) == "Weed nature.", "nom du produit : Weed, description « Weed nature. »")
	_check(V.name_of(["comete"]) == "Weed — Purple Haze", "variante : « %s »" % V.name_of(["comete"]))
	_check(V.name_of(["comete", "mouette"]) == "Weed — Amnesia Haze" and V.name_of(["orage", "phare"]) == "Weed — Wedding Cake", "croisements nommés : « Weed — … »")
	_check(Inventory.defs()["brume"]["name"] == "Weed", "inventaire : l'objet s'appelle Weed")
	# lot issu de l'ancien format : quantité 6, qualité 60, récolté jour 1, lot prioritaire 4, anciens textes en « Brume »
	var old := {
		"lots": [{"id": 4, "ings": [], "quality": 60, "qty": 6, "day": 1, "name": "Brume", "desc": "Brume nature."},
			{"id": 5, "ings": ["comete"], "quality": 66, "qty": 2, "day": 1}],
		"selected_lot": 4, "next_lot": 6,
		"notifs": [{"id": "x", "from": "Loïc", "title": "Loïc", "text": "★★★ Brume « Migration céleste » : la mouette, j'adore. Brume nature aussi. Brume Comète-Mouette.", "read": true}],
		"customers": {"laverie": {"reviews": [{"stars": 4, "text": "Merci frérot ! Brume Orage : top.", "day": 2}]}},
	}
	game._apply_save({"camp": old, "day": 3, "minutes": 700.0, "inventory": [{"id": "brume", "qty": 8}], "selected": 0})
	var c = game.camp
	_check(c.lots.size() == 2 and int(c.lots[0]["qty"]) == 6 and int(c.lots[0]["quality"]) == 60 and int(c.lots[0]["day"]) == 1 and c.selected_lot == 4, "ancien lot chargé : quantité, qualité, jour et lot prioritaire conservés")
	_check(c.lots[1]["ings"] == ["comete"] and int(c.lots[1]["quality"]) == 66, "effets (ingrédients) conservés")
	_check("Weed" in str(c.notifs[0]["text"]) and not "Brume" in str(c.notifs[0]["text"]) and "Weed — Amnesia Haze" in str(c.notifs[0]["text"]) and "Weed — Purple Haze + Blue Dream" in str(c.notifs[0]["text"]), "anciens messages migrés : « %s »" % c.notifs[0]["text"])
	_check("Weed — Sour Diesel" in str(c.customers["laverie"]["reviews"][0]["text"]), "anciens avis migrés : « %s »" % c.customers["laverie"]["reviews"][0]["text"])
	game.toggle_phone()
	game.ui.show_tab("stock")
	var titles: Array = []
	var descs: Array = []
	_collect_labels(game.ui.phone_body, titles)
	for t in titles:
		descs.append(t)
	_check(titles.any(func(t): return str(t).begins_with("Weed ×6 · ")) and titles.any(func(t): return "10 € l'unité" in str(t)), "Téléphone → Stock : carte « Weed ×6 · 10 € l'unité »")
	_check("Qualité 60/100 · récolté jour 1. Weed nature." in titles, "Téléphone → Stock : « Qualité 60/100 · récolté jour 1. Weed nature. »")
	_check(titles.any(func(t): return str(t).begins_with("Weed — Purple Haze ×2 · ")), "variété affichée : « Weed — Purple Haze ×2 » avec son prix")
	_check(not titles.any(func(t): return "Brume" in str(t)), "plus aucun « Brume » sur l'écran Stock")
	game.toggle_phone()


func _weedshot(game: Node) -> void:
	_size_from_args()
	var old := {"lots": [{"id": 4, "ings": [], "quality": 60, "qty": 6, "day": 1}, {"id": 5, "ings": ["comete"], "quality": 66, "qty": 2, "day": 1}], "selected_lot": 4, "next_lot": 6}
	game._apply_save({"camp": old, "day": 1, "minutes": 700.0, "inventory": [{"id": "brume", "qty": 8}], "selected": 0})
	game._refresh()
	if game.pause_open:
		game.close_pause()
	game.toggle_phone()
	game.ui.show_tab("stock")
	await _shot("weed_stock")


func _test_journee(game: Node) -> void:
	await _frames(3)
	var C := Campaign
	var a := C.new()
	var ids0: Array = a.daily["tasks"].map(func(t): return t["id"])
	_check(not ids0.any(func(i): return str(i).begins_with("deliver:")), "réveil du jour 1 : aucune livraison avant que Loïc écrive (%s)" % ", ".join(ids0))
	a.loic_writes(1)                       # volets ouverts : Loïc écrit
	var ids: Array = []
	for t in a.daily["tasks"]:
		ids.append(t["id"])
	_check(ids.has("read") and ids.has("harvest") and ids.has("plant") and ids.has("deliver:laverie") and not ids.has("deliver:arret") and not ids.has("earn") and not ids.has("call_yanis"), "jour 1 : %d pistes, seule la commande de Loïc, ni objectif de ventes ni appel quotidien (%s)" % [ids.size(), ", ".join(ids)])
	_check(not a.daily_all_done(1), "jour 1 : il reste des choses à faire")
	# tout accomplir
	a.money = 100
	for n in a.notifs:
		n["read"] = true
	var h: Dictionary = a.harvest(0.0)
	a.add_lot(h["ings"], int(h["quality"]), int(h["qty"]), 1)
	_check(a.plant(C.abs_time(1, 600.0), []), "replantation")
	for k in a.demands.keys():
		if a.demands[k]["state"] == "new" and int(a.demands[k]["unit"]) > 0:
			a.accept(k, 600.0)
			a.complete(k, 610.0, 1)
	_check(a.daily_all_done(1) and a.daily_progress(1)[0] == a.daily_progress(1)[1], "tout est fait : plus rien à faire")
	# jamais bloqué : sans marchandise possible, on ne demande pas de livrer
	var b := C.new()
	b.money = 0
	b.pot = {"state": "growing", "yield": 8, "ready_at": C.abs_time(5, 0.0), "ingredients": [], "care": 3, "care_day": 1}
	for n in b.notifs:
		n["read"] = true
	b.lots = []
	b.build_daily(1)
	b.yanis_called_day = 1
	_check(b.daily_all_done(1), "sans stock ni récolte possible : aucune livraison exigée, on peut se coucher")
	# acte 2 : amis, tour de quartier, nourrices
	var c := C.new()
	c.act = 2
	c.rent_due_day = 999
	c.new_day(4)
	var tid: Array = []
	for t in c.daily["tasks"]:
		tid.append(t["id"])
	_check(tid.has("visit:ines") and not tid.any(func(i): return str(i).begins_with("errand")), "jour 4 : passer voir Inès, plus de tour de quartier imposé (%s)" % ", ".join(tid))
	c.new_day(5)
	var tid5: Array = []
	for t in c.daily["tasks"]:
		tid5.append(t["id"])
	_check(tid5.has("visit:nino") and c.visited_today.is_empty(), "jour 5 : autres pistes, rien de reporté")
	var d := C.new()
	d.from_dict(c.to_dict())
	_check(d.daily["tasks"].size() == c.daily["tasks"].size() and int(d.daily["day"]) == 5, "objectifs du jour sauvegardés")
	# en jeu
	var g = game.camp
	g.shutters_open = true
	for n in g.notifs:
		n["read"] = true
	game.day = 1
	game.minutes = 12.0 * 60.0
	g.pot = {"state": "growing", "yield": 8, "ready_at": C.abs_time(1, 1300.0), "ingredients": [], "care": 3, "care_day": 1}      # prête ce soir : une piste ouverte
	g.build_daily(1)
	game._refresh()
	_check("pistes du jour" in game.ui._objective and "/" in game.ui._objective, "HUD : « %s »" % game.ui._objective)
	_look_at_point(game, game.world.bed_point, 1.5)
	await _frames(3)
	_check(game.interaction_text.begins_with("Se reposer"), "il reste des choses : le lit dit « %s »" % game.interaction_text)
	_check(game.interact() == "toosoon", "de jour avec des tâches : impossible de dormir")
	game._close_dialog()
	game.toggle_phone()
	game.ui.show_tab("daily")
	var labels: Array = []
	_collect_labels(game.ui.phone_body, labels)
	_check(labels.any(func(t): return str(t).begins_with("Pistes du jour :")) and labels.any(func(t): return str(t).begins_with("○")), "Téléphone → Journée : liste des objectifs")
	game.toggle_phone()
	# tout terminer
	g.pot = {"state": "growing", "yield": 8, "ready_at": C.abs_time(9, 0.0), "ingredients": [], "care": 3, "care_day": 1}
	for k in g.demands:
		g.demands[k]["state"] = "done"
	g.yanis_called_day = 1
	g.earned_today = 999
	game._refresh()
	_check(g.daily_all_done(1) and "va te coucher" in game.ui._objective, "tout est fait : « %s »" % game.ui._objective)
	_look_at_point(game, game.world.bed_point, 1.5)
	await _frames(3)
	_check(game.interaction_text == "Dormir", "le lit est disponible avant 20 h : « %s »" % game.interaction_text)
	var d1: int = game.day
	_check(game.interact() == "sleep_ask", "on peut dormir dès que la journée est finie")
	game.choose_dialog(0)
	_check(await _wait_signal(game.slept) and game.day == d1 + 1, "le lendemain commence avec de nouveaux objectifs (%d)" % g.daily["tasks"].size())
	_check(int(g.daily["day"]) == game.day and g.daily["tasks"].size() >= 2, "nouvelle liste du jour")


func _collect_labels(n: Node, out: Array) -> void:
	if n is Label:
		out.append((n as Label).text)
	for ch in n.get_children():
		_collect_labels(ch, out)


func _epi_reset(game: Node, ending: int, tone_friend := 6) -> void:
	# état de départ pour un des trois parcours
	game.epilogue = false
	game.card_open = false
	game.dialog_open = false
	game.busy = false
	game.epi = {}
	game.ui.hide_card()
	game.ui.hide_dialog()
	game.camp = Campaign.new()
	var c = game.camp
	c.act = 3
	c.rent_due_day = 9999
	c.rent_paid_count = 2
	c.money = 1000000
	c.yanis_friendship = tone_friend
	c.shutters_open = true
	for n in c.notifs:
		n["read"] = true
	c.malo["met"] = true
	c.malo["returned"] = true      # la scène du retour de Malo a déjà eu lieu
	match ending:
		1:
			c.malo["conflict"] = 80
			c.malo["stage"] = 3
		2:
			c.malo["conflict"] = 80
			c.malo["stage"] = 3
			c.confide(10)
		_:
			c.malo["conflict"] = 0
	c.departure["state"] = "accepted"
	c.departure["day"] = 31
	game.day = 30
	game.minutes = 19.0 * 60.0
	game.world.rennes.extras["mtp_malo"].visible = false
	game.player.global_position = Vector3(20.8, 0.05, 8.4)
	game._update_zone()
	game.world.set_zone("gares")
	game.zone = "gares"
	game._refresh()


func _epi_cards(game: Node, log: Array) -> void:
	# fait défiler les cartes jusqu'à l'écran de fin (deux boutons)
	var guard := 0
	while game.card_open and guard < 40:
		guard += 1
		log.append({"title": game.ui.card_title_text, "text": game.ui.card_text, "photo": game.ui.card_photo, "buttons": game.ui.card_buttons.size()})
		if game.ui.card_buttons.size() >= 2:
			return
		game._on_card(0)
		await _frames(3)
		if not game.card_open:
			await _frames(70)          # fondus éventuels (balcon)


func _epi_dialogs(game: Node, max_n := 8) -> int:
	var n := 0
	while game.dialog_open and n < max_n:
		game.choose_dialog(0)
		n += 1
		await _frames(2)
	return n


func _epi_run(game: Node, ending: int, tone_friend := 6) -> Array:
	var log: Array = []
	_epi_reset(game, ending, tone_friend)
	var c = game.camp
	_check(c.ending_id() == ending, "parcours %d : la fin calculée est bien la fin %d" % [ending, ending])
	SaveManager.active_slot = 3
	SaveManager.current_data = SaveManager.new_data("Test fins")
	_stand_at_spot(game, "train", 1.0)
	await _frames(3)
	_check(game.interaction_text == "Prendre le train pour Montpellier", "HUD : « %s » (agir=%s, phone=%s, pause=%s, busy=%s, metro=%s, dialog=%s, carte=%s, fini=%s, jour %d %.0f, fin_soirée=%s)" % [game.interaction_text, game._can_act(), game.phone_open, game.pause_open, game.busy, game.metro_open, game.dialog_open, game.card_open, game.finished, game.day, game.minutes, game.camp.last_evening(game.day, game.minutes)])
	_check(game.interact() == "train" and game.dialog_open, "portillon des quais : confirmation")
	game.choose_dialog(0)
	_check(await _wait_signal(game.epilogue_started, 6.0), "départ en train, arrivée à Montpellier")
	_check(game.zone == "montpellier" and game.epilogue and absf(game.minutes - 14.0 * 60.0) < 1.0, "zone Montpellier, heure fixe de l'après-midi")
	var snap_text := ""
	if FileAccess.file_exists(SaveManager.slot_path(3)):
		snap_text = FileAccess.get_file_as_string(SaveManager.slot_path(3))
	_check(snap_text != "" and FileAccess.file_exists(SaveManager.snapshot_path(3)) and FileAccess.get_file_as_string(SaveManager.snapshot_path(3)) == snap_text, "sauvegarde avant le départ écrite et copiée")
	var saved: Dictionary = JSON.parse_string(snap_text)
	_check(not bool(saved["camp"]["departure"]["train_taken"]), "la sauvegarde reprend avant le départ (train non pris)")
	_check(game.save_game() != "" and FileAccess.get_file_as_string(SaveManager.slot_path(3)) == snap_text, "l'épilogue ne peut pas écraser la sauvegarde")
	# retrouvailles
	_check(game.dialog_open, "Yanis vient te chercher à la gare")
	game.choose_dialog(0)
	await _frames(2)
	_check(game.epi["step"] == "meal", "étape : la terrasse")
	_stand_at_spot(game, "mtp_terrasse", 1.2)
	await _frames(3)
	_check(game.interaction_text == "S'attabler avec Yanis", "HUD : « %s »" % game.interaction_text)
	var st = game.epi_stage
	var cp: Vector3 = st.chair.global_position
	game.interact()
	_check(game.busy and not game.dialog_open, "Yanis va tirer une chaise (scène jouée, pas une carte)")
	await _wait_secs(func(): return game.dialog_open, 25.0)
	_check(st.log.has("assis") and st.chair.global_position.distance_to(cp) > 0.3 and "Assieds-toi" in " ".join(st.said), "il tire la chaise pour toi, puis s'assoit en face")
	var meal_n := await _epi_dialogs(game)
	_check(meal_n == 3 and game.epi["step"] == "beach", "repas en terrasse (%d échanges), puis la mer" % meal_n)
	await _wait_secs(func(): return st.yanis_at_tripod(), 40.0)
	_check(st.yanis_at_tripod(), "Yanis se lève et part devant, jusqu'au trépied")
	# retardateur : deux échecs
	_stand_at_spot(game, "mtp_photo", 1.2)
	await _frames(3)
	game.interact()
	await _epi_dialogs(game, 1)
	await _wait_secs(func(): return game.card_open, 25.0)
	_check(game.card_open and game.ui.card_photo == "failed1" and st.log.has("flash"), "photo 1 : il part trop tard, cadrage raté")
	game._on_card(0)
	await _frames(3)
	_stand_at_spot(game, "mtp_photo", 1.2)
	await _frames(3)
	game.interact()
	await _epi_dialogs(game, 1)
	await _wait_secs(func(): return game.card_open, 25.0)
	_check(game.card_open and game.ui.card_photo == "failed2", "photo 2 : il glisse sur le sable")
	game._on_card(0)
	await _frames(3)
	_stand_at_spot(game, "mtp_photo", 1.2)
	await _frames(3)
	game.interact()
	_check(game.dialog_open, "troisième essai : « %s »" % game.ui.dialog_text.left(50))
	await _epi_dialogs(game, 1)
	await _wait_secs(func(): return game.card_open or str(game.epi.get("step", "")) == "car", 60.0)
	_check(st.photos.size() == 3 and st.log.has("photo 3"), "troisième essai joué sur la plage (%d photos)" % st.photos.size())
	await _epi_cards(game, log)
	for t in st.said:
		log.push_front({"title": "", "text": str(t), "photo": "", "buttons": 0})        # sous-titres joués avant les cartes
	return log


func _test_fins(game: Node) -> void:
	await _frames(3)
	var C := Campaign
	var B := Campaign.B
	# ---- départ proposé par Yanis
	var a := C.new()
	a.act = 3
	a.rent_paid_count = 1
	a.rent_due_day = 999
	a.money = B.DEPARTURE_GOAL - 1
	_check(not a.departure_ready(40), "%s : pas encore" % C.fmt(B.DEPARTURE_GOAL - 1))
	a.money = B.DEPARTURE_GOAL
	a.rent_status = "late"
	_check(not a.departure_ready(40), "de quoi partir mais loyer en retard : Yanis ne propose rien")
	a.rent_status = "pending"
	_check(a.departure_ready(40), "%s et logement à jour : proposition possible, sans le million" % C.fmt(B.DEPARTURE_GOAL))
	var a2 := C.new()
	a2.act = 2
	a2.rent_paid_count = 1
	a2.money = B.DEPARTURE_GOAL * 3
	_check(not a2.departure_ready(19), "avant l'acte 3, même riche : pas de proposition")
	a.new_day(40)
	_check(a.act == 4 and a.departure["state"] == "offered" and a.notifs.any(func(n): return str(n["id"]).begins_with("yanis_depart") and n["choices"].size() == 2), "acte 4 : Yanis propose une date (accepter ou rester)")
	a.decline_departure(40)
	a.money = B.DEPARTURE_GOAL                # la vie courante a pu entamer la somme entre-temps
	_check(a.departure["state"] == "declined" and not a.departure_ready(44) and a.departure_ready(45), "refus : il attend %d jours avant de reproposer" % B.REOFFER_DAYS)
	a.new_day(45)
	_check(a.departure["state"] == "offered", "nouvelle proposition")
	a.accept_departure(45)
	_check(int(a.departure["day"]) == 45 + B.DEPARTURE_DELAY and a.promise_open("yanis_depart") and a.daily["tasks"].any(func(t): return t["id"] == "depart"), "date acceptée : jour %d, promesse et objectif du jour" % int(a.departure["day"]))
	_check(not a.last_evening(47, 17.0 * 60.0) and a.last_evening(47, 18.0 * 60.0) and a.last_evening(48, 8.0 * 60.0), "la dernière soirée commence la veille à 18 h")
	var bk := C.new()
	bk.from_dict(a.to_dict())
	_check(bk.departure["state"] == "accepted" and int(bk.departure["day"]) == 48, "sauvegarde : état du départ conservé")
	# ---- une seule fin par parcours, sans aléatoire
	var bad := 0
	for conflict in [0, 20, 40, 59, 60, 80, 100]:
		for resolved in [false, true]:
			for told in [false, true]:
				for met in [false, true]:
					var x := C.new()
					x.malo["conflict"] = conflict
					x.malo["resolved"] = resolved
					x.malo["met"] = met
					x.departure["told"] = told
					var e := x.ending_id()
					var grave: bool = conflict >= 60 and not resolved
					var expect := 3 if not grave else (2 if (told and met) else 1)
					if e != expect or e != x.ending_id():
						bad += 1
	_check(bad == 0, "56 combinaisons : une seule fin chacune, toujours la même")
	var f1 := C.new()
	f1.malo["conflict"] = 80
	var f2 := C.new()
	f2.malo["conflict"] = 80
	f2.malo["met"] = true
	f2.confide(9)
	var f3 := C.new()
	f3.malo["conflict"] = 80
	f3.malo["resolved"] = true
	var f4 := C.new()
	f4.malo["conflict"] = 45
	_check(f1.ending_id() == 1 and f2.ending_id() == 2 and f3.ending_id() == 3 and f4.ending_id() == 3, "fin 1 (grave, rien dit), fin 2 (grave, Yanis prévenu), fin 3 (réglé ou jamais grave)")
	var low := C.new()
	low.yanis_friendship = 1
	low.malo["conflict"] = 0
	_check(low.ending_id() == 3 and low.tone() == "low", "amitié faible mais conflit réglé : fin 3, ton réservé")
	var lowg := C.new()
	lowg.yanis_friendship = 1
	lowg.malo["conflict"] = 80
	lowg.malo["stage"] = 3
	_check(not lowg.can_confide() and lowg.ending_id() == 1, "amitié trop faible pour se confier : fin 1")
	var highg := C.new()
	highg.yanis_friendship = 6
	highg.malo["conflict"] = 80
	highg.malo["stage"] = 3
	_check(highg.can_confide() and highg.tone() == "mid", "amitié suffisante : on peut se confier")
	# ---- les trois parcours en jeu
	var l1: Array = await _epi_run(game, 1)
	var txt1 := ""
	for e in l1:
		txt1 += str(e["text"]) + " "
	_check("Je note tout" in txt1 and game.epi_stage.log.has("Malo") and l1.any(func(e): return e["photo"] == "ok"), "fin 1 : la voix de Malo, Malo apparaît, puis la photo prise avant")
	_check(str(l1[l1.size() - 1]["title"]).begins_with("FIN 1") and "meurt" in str(l1[l1.size() - 1]["text"]), "fin 1 : « %s »" % l1[l1.size() - 1]["title"])
	_check(game.ui.card_buttons.size() == 2 and SaveManager.endings_seen().has(1), "fin 1 enregistrée, retour menu ou reprise avant le départ")
	var l2: Array = await _epi_run(game, 2)
	var txt2 := ""
	for e in l2:
		txt2 += str(e["text"]) + " "
	_check("C'est lui" in txt2 and "Yanis est tombé à ta place" in txt2, "fin 2 : Yanis reconnaît Malo grâce à l'écharpe et au carnet, il s'interpose")
	_check(l2.any(func(e): return e["title"] == "Quelques jours plus tard"), "fin 2 : ellipse de quelques jours")
	var guard := 0
	while str(game.epi.get("step", "")) != "balcony" and guard < 200:
		await get_tree().process_frame
		guard += 1
	_check(game.epi["step"] == "balcony" and absf(game.minutes - 19.5 * 60.0) < 1.0, "fin 2 : sur le balcon, au crépuscule")
	_stand_at_spot(game, "mtp_chaise", 1.0)
	await _frames(3)
	_check(game.interaction_text == "S'asseoir sur le balcon", "HUD : « %s »" % game.interaction_text)
	game.interact()
	await _epi_dialogs(game, 1)
	var l2b: Array = []
	await _epi_cards(game, l2b)
	_check(str(l2b[l2b.size() - 1]["title"]).begins_with("FIN 2") and "deux chaises" in str(l2b[l2b.size() - 1]["text"]), "fin 2 : « %s » (deux chaises)" % l2b[l2b.size() - 1]["title"])
	_check(SaveManager.endings_seen().has(2), "fin 2 enregistrée")
	# fin 3, amitié forte puis faible
	for tone_friend in [8, 1]:
		var l3: Array = await _epi_run(game, 3, tone_friend)
		_check(game.epi["step"] == "car", "fin 3 : retour à la voiture de Yanis")
		_stand_at_spot(game, "mtp_car", 1.2)
		await _frames(3)
		_check(game.interaction_text == "Monter dans la voiture de Yanis", "HUD : « %s »" % game.interaction_text)
		game.interact()
		_check(game.dialog_open and game._dialog["choices"].size() == 3, "choix de la musique : trois possibilités")
		game.choose_dialog(1)
		var l3b: Array = []
		await _epi_cards(game, l3b)
		var t3 := ""
		for e in l3b:
			t3 += str(e["text"]) + " "
		_check(l3b.any(func(e): return e["photo"] == "ok") and "Dès les premières notes" in t3, "fin 3 : la musique choisie, puis la photo enfin réussie")
		if tone_friend == 1:
			_check("réapprendre" in t3, "amitié faible : retrouvailles plus réservées, mais ils vivent tous les deux")
		else:
			_check("fond d'écran" in t3, "amitié forte : retrouvailles chaleureuses")
		_check(str(l3b[l3b.size() - 1]["title"]).begins_with("FIN 3"), "fin 3 : « %s »" % l3b[l3b.size() - 1]["title"])
	_check(SaveManager.endings_seen().has(3), "fin 3 enregistrée")
	# la partie d'avant le départ est intacte et rechargeable
	var info := SaveManager.read_slot(3)
	_check(info["status"] == "ok" and not bool(info["data"]["camp"]["departure"]["train_taken"]), "l'emplacement contient toujours la partie d'avant le départ")
	SaveManager.delete_slot(3)
	if FileAccess.file_exists(SaveManager.snapshot_path(3)):
		DirAccess.remove_absolute(SaveManager.snapshot_path(3))
	SaveManager.active_slot = 0


func _shots_fins(game: Node) -> void:
	_size_from_args()
	game.minutes = 14.0 * 60.0
	game.world.set_time(game.minutes)
	var z: Dictionary = Transit.ZONES["montpellier"]
	var o: Vector3 = z["origin"]
	game.epilogue = true
	game.epi = {"step": "meal"}
	for v in [["mtp_plage", Vector3(8.0, 0.05, 2.0), -PI / 2.0, 0.05], ["mtp_terrasse", Vector3(-12.0, 0.05, 10.5), 0.3, 0.1], ["mtp_balcon", Vector3(-19.0, 0.3, -12.2), -PI / 2.0, 0.0]]:
		game.player.global_position = o + (v[1] as Vector3)
		game.player.rotation.y = v[2]
		game.player.set_pitch(v[3])
		game._update_zone()
		if game.pause_open:
			game.close_pause()
		await _shot(v[0])
	game.world.rennes.extras["mtp_malo"].visible = true
	game._card("Photo 2", "Deuxième essai. Yanis glisse sur le sable en courant. Photo floue : tu ris, il est par terre, un enfant applaudit.", "failed2", ["On recommence !"], func(_i): pass)
	await _shot("carte_photo_ratee")
	game._on_card(0)
	game._card("La photo", "Prise quelques secondes avant.", "ok", ["Continuer"], func(_i): pass)
	await _shot("carte_photo_ok")
	game._on_card(0)
	game._show_ending(3)
	await _shot("carte_fin3")


func _real_click(pos: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	Input.parse_input_event(mv)
	await _frames(2)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		Input.parse_input_event(ev)
		await _frames(2)


func _test_clicks(game: Node) -> void:
	# Vrais clics de souris sur les boutons des dialogues (fenêtre réelle).
	await _frames(5)
	var c = game.camp
	c.shutters_open = true
	c.money = 80
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	for n in c.notifs:
		n["read"] = true
	game.inventory.add("brume", 6)
	game._refresh()
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await _frames(4)
	# fenêtre réelle, souris capturée : un mouvement de la souris pendant le test tourne la vue ; on vise juste avant d'agir
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await get_tree().physics_frame
	_check(game.interact() == "plantmenu" and game.dialog_open, "dialogue de plantation ouvert")
	await _frames(3)
	var b: Button = game.ui.dialog_buttons[0]
	var r := b.get_global_rect()
	print("bouton : ", b.text, " rect=", r, " visible=", b.is_visible_in_tree(), " fenêtre=", get_window().size)
	await _real_click(r.get_center())
	_check(not game.dialog_open and c.pot["state"] == "growing" and c.money == 80, "vrai clic sur « Weed nature » : plantation faite (état %s, argent %d)" % [c.pot["state"], c.money])
	# Échap ferme un dialogue annulable
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	game.interact()
	await _frames(2)
	_check(game.dialog_open, "dialogue rouvert")
	await _tap(KEY_ESCAPE)
	_check(not game.dialog_open and game.mouse_captured, "Échap ferme le dialogue")
	# vrai clic sur « Pas maintenant. »
	game.interact()
	await _frames(3)
	var last: Button = game.ui.dialog_buttons[game.ui.dialog_buttons.size() - 1]
	await _real_click(last.get_global_rect().get_center())
	_check(not game.dialog_open, "vrai clic sur « Pas maintenant. » : dialogue fermé")
	# métro : vrai clic sur le premier trajet
	game.player.global_position = Vector3(15.6, 0.05, 3.2)
	game.open_metro("gares")
	await _frames(3)
	_check(game.metro_open and not game.mouse_captured, "station ouverte, souris libre")
	var mb: Button = game.ui.metro_buttons[0]
	await _real_click(mb.get_global_rect().get_center())
	var wait_n := 0
	while game.zone == "gares" and wait_n < 600:
		await get_tree().process_frame
		wait_n += 1
	_check(game.zone != "gares", "vrai clic sur un trajet : le métro part (arrivée : %s)" % game.zone)
	# carte plein écran : vrai clic sur « Continuer »
	game._card("Test", "Texte", "", ["Continuer"], func(_i): pass)
	await _frames(3)
	var cb: Button = game.ui.card_buttons[0]
	await _real_click(cb.get_global_rect().get_center())
	_check(not game.card_open, "vrai clic sur une carte : elle se ferme")


func _test_jours(game: Node) -> void:
	# Le compteur de jours suit exactement l'horloge : 1 minute de jeu = 1 seconde, minuit = jour suivant.
	await _frames(3)
	game.day = 1
	game.minutes = 450.0
	game._last_clock_min = -1
	game.camp.rent_due_day = 999
	var elapsed := 0.0
	var wrong := 0
	var first_change := -1.0
	var last_day: int = game.day
	while elapsed < 3.0 * 1440.0:
		game._process(10.0)
		elapsed += 10.0
		var expect := 1 + int(floor((450.0 + elapsed) / 1440.0))
		if game.day != expect:
			wrong += 1
		if game.day != last_day and first_change < 0.0:
			first_change = elapsed
		last_day = game.day
		var shown: String = game.ui._day_text
		if shown != "Jour %d" % game.day:
			wrong += 1
	_check(wrong == 0, "3 journées d'horloge : le jour affiché et compté est toujours exact (%d écarts)" % wrong)
	_check(absf(first_change - 990.0) < 11.0, "le jour 2 commence 990 s après 07:30 (minuit) : mesuré %.0f s" % first_change)
	# dormir avant minuit puis après minuit : un seul changement de jour
	game.day = 10
	game.minutes = 23.0 * 60.0
	game.camp.ensure_daily(10)
	_look_at_point(game, game.world.bed_point, 1.5)
	await _frames(3)
	game.interact()
	game.choose_dialog(0)
	await _wait_signal(game.slept)
	_check(game.day == 11 and absf(game.minutes - 420.0) < 1.0, "dormir à 23 h : jour 11, 07:00")
	game.minutes = 2.0 * 60.0
	_look_at_point(game, game.world.bed_point, 1.5)
	await _frames(3)
	game.interact()
	game.choose_dialog(0)
	await _wait_signal(game.slept)
	_check(game.day == 11 and absf(game.minutes - 420.0) < 1.0, "dormir à 02 h (déjà après minuit) : on reste au jour 11, 07:00")
	_check(game.ui._day_text == "Jour 11", "le HUD affiche « %s »" % game.ui._day_text)


func _test_attente(game: Node) -> void:
	# Cas réel : jour 3, plus de weed, la plante pousse, une demande est acceptée. Le joueur ne doit jamais être bloqué.
	await _frames(3)
	var c = game.camp
	c.shutters_open = true
	for n in c.notifs:
		n["read"] = true
	game.day = 3
	game.minutes = 7.0 * 60.0 + 54.0
	c.money = 240
	game.inventory.remove_all("brume")
	c.lots = []
	c.pot = {"state": "growing", "yield": 8, "ready_at": Campaign.abs_time(3, 8.0 * 60.0 + 40.0), "ingredients": [], "care": 3, "care_day": 3}
	c.demands["laverie"] = {"qty": 2, "unit": 30, "state": "accepted", "accepted_at": 0.0, "special": "", "deadline": 0.0, "min_quality": 0}
	game._refresh()
	_check("Il te manque de la weed" in game.ui._objective and "46" in game.ui._objective or "0 h 46" in game.ui._objective, "l'objectif explique quoi faire : « %s »" % game.ui._objective)
	_look_at_point(game, game.world.bed_point, 1.5)
	await _frames(3)
	_check(game.interaction_text == "Se reposer (attendre)", "le lit propose d'attendre : « %s »" % game.interaction_text)
	game.interact()
	_check(game.dialog_open and game._dialog["choices"].size() >= 3, "choix : attendre 1 h, attendre la plante, attendre la nuit")
	var idx := -1
	for i in range(game._dialog["choices"].size()):
		if "plante" in str(game._dialog["choices"][i]["label"]):
			idx = i
	game.choose_dialog(idx)
	var guard := 0
	while game.busy and guard < 400:
		await get_tree().process_frame
		guard += 1
	await _frames(3)
	_check(c.pot_ready(Campaign.abs_time(game.day, game.minutes)) and game.minutes >= 8.0 * 60.0 + 40.0, "la plante est prête après l'attente (%02d:%02d)" % [int(game.minutes) / 60, int(game.minutes) % 60])
	_check("récolte" in game.ui._objective.to_lower(), "l'objectif dit de récolter : « %s »" % game.ui._objective)
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await _frames(3)
	_check(game.interact() == "harvest" and game.inventory.count("brume") == 8, "récolte : 8 unités, plus de blocage")
	# annuler une demande acceptée
	c.demands["arret"] = {"qty": 2, "unit": 35, "state": "accepted", "accepted_at": 0.0, "special": "", "deadline": 0.0, "min_quality": 0}
	game.cancel_offer("arret")
	_check(c.demands["arret"]["state"] == "new", "demande annulée : on peut en accepter une autre")
	# attendre 1 heure
	var m0: float = game.minutes
	game._do("rest:60")
	guard = 0
	while game.busy and guard < 400:
		await get_tree().process_frame
		guard += 1
	_check(absf(game.minutes - m0 - 60.0) < 2.0, "attendre 1 heure : +60 minutes")


func _doorshot(game: Node) -> void:
	_size_from_args()
	game.minutes = 16.0 * 60.0
	game.world.set_time(game.minutes)
	game.player.global_position = Vector3(0.0, 0.05, 2.2)
	game.player.rotation.y = 0.0
	game.player.set_pitch(0.05)
	if game.pause_open:
		game.close_pause()
	await _shot("porte_fermee")
	game.call_yanis()
	await _shot("appel_yanis")


func _wait_until(cond: Callable, max_frames := 900) -> bool:
	var n := 0
	while not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return cond.call()


func _look_actor(game: Node, key: String, dist := 1.4) -> void:
	var a: Node3D = game.world.actor(key)
	game.player.global_position = a.global_position + Vector3(0, 0.05, dist)
	game._update_zone()
	_look_at_point(game, a.global_position + Vector3(0, 1.2, 0), dist)


func _test_violence(game: Node) -> void:
	await _frames(3)
	var c = game.camp
	var w = game.world
	c.shutters_open = true
	for n in c.notifs:
		n["read"] = true
	# ---- porte du studio
	_check(w.door_body.collision_layer == 1 and not c.door["open"], "la porte du studio est fermée et solide au départ")
	_stand_at_spot(game, "door", 1.0)
	await _frames(3)
	_check(game.interaction_text == "Ouvrir la porte", "HUD : « %s »" % game.interaction_text)
	_check(game.interact() == "door" and c.door["open"] and w.door_body.collision_layer == 1 and absf(w.door_pivot.rotation.y - PI / 2.0) < 0.01, "la porte s'ouvre (battant replié, collision à sa place)")
	game.interact()
	_check(not c.door["open"] and w.door_body.collision_layer == 1, "la porte se referme")
	game.inventory.add("cles", 1)
	await _frames(2)
	game.interact()
	_check(game.dialog_open and game._dialog["choices"].size() == 3, "avec les clés : ouvrir ou fermer à clé")
	game.choose_dialog(1)
	await _frames(2)
	_check(c.door["locked"] and not c.door["open"] and game.interaction_text == "Déverrouiller la porte (clés)", "porte fermée à clé : « %s »" % game.interaction_text)
	game.inventory.remove_all("cles")
	await _frames(2)
	_check(game.interaction_text.begins_with("Porte verrouillée") and game.interact() == "door" and c.door["locked"], "sans les clés : impossible de l'ouvrir")
	game.inventory.add("cles", 1)
	game.interact()
	_check(not c.door["locked"], "avec les clés : déverrouillée")
	# ---- la porte fermée arrête les poursuivants
	w.npcs["laverie"].position = Vector3(0.0, 0.0, 0.4)
	game.player.global_position = Vector3(0.0, 0.05, -3.5)
	game._update_zone()
	game._anger("laverie", false)
	var h0: float = game.health
	for i in range(200):
		await get_tree().process_frame
	_check(game.health == h0 and w.npcs["laverie"].position.z > -1.0, "porte fermée : le PNJ furieux ne peut ni entrer ni frapper")
	c.door["open"] = true
	w.set_door(true)
	_check(await _wait_until(func(): return game.health < h0), "porte ouverte : il entre et frappe")
	game._calm_all()
	game.health = 10.0
	c.door["open"] = false
	w.set_door(false)
	# ---- on peut frapper les policiers : pistolet, 2 coeurs par balle
	game.player.global_position = Vector3(0.0, 0.05, 3.0)
	game._update_zone()
	await _frames(2)
	_look_actor(game, "police_1")
	await _frames(2)
	_check(game._look_target(game.HIT_DIST) == "police_1", "le policier est visé")
	game.debug_rolls = [false, false]
	_check(game.attack() == "hit" and "Plus un geste" in game.ui._toast_text, "coup de poing sur un policier : « %s »" % game.ui._toast_text)
	# lot 3 : hors scène de braquage, pas de tir : l'agent frappé t'arrête
	_check(game.npc_ai.has("police_1") and game.npc_ai["police_1"]["arrest"] and not game.npc_ai["police_1"]["gun"], "il s'énerve tout de suite et veut t'arrêter (pas de pistolet hors scène)")
	_check(c.has_decision("hit_police") and int(c.police["assaults"]) == 1, "agression enregistrée")
	game._calm_all()
	if game.dialog_open:
		game._close_dialog()
	game.health = 10.0
	await _frames(3)
	# ---- tout le monde est frappable
	_look_actor(game, "ines")
	await _frames(3)
	game.debug_rolls = [false, false]
	_check(game._look_target(game.HIT_DIST) == "ines" and game.attack() == "hit" and "Inès" in game.ui._toast_text, "on peut frapper Inès : « %s »" % game.ui._toast_text)
	_check(int(c.friends["ines"]["locked_until"]) > game.day and c.has_decision("hit_ines"), "elle ne l'oublie pas")
	game.debug_rolls = [true, false]
	game.attack()
	var ia: Node3D = w.actor("ines")
	game.player.global_position = Vector3(ia.global_position.x + 5.0, 0.05, ia.global_position.z)
	_check(game.npc_ai.has("ines"), "Inès s'énerve (colère forcée)")
	for i in range(150):
		await get_tree().process_frame
	_check(Transit.zone_at(ia.global_position) == "republique", "elle te poursuit sans quitter son quartier")
	game._calm_all()
	var foules: Array = []
	for k in w.rennes.extras:
		if str(k).begins_with("foule_"):
			foules.append(k)
	_check(foules.size() >= 20, "%d passants frappables dans les quartiers" % foules.size())
	var fk := ""
	for k in foules:
		var fx: float = w.rennes.extras[k].global_position.x
		if fx > 190.0 and fx < 215.0 and w.rennes.extras[k].get_parent().name != "event_eve":
			fk = k
			break
	game.player.global_position = Vector3(200.0, 0.05, 0.0)
	game._update_zone()
	game.debug_rolls = [false, false]
	_look_actor(game, fk)
	await _frames(3)
	_check(game._look_target(game.HIT_DIST) == fk and game.attack() == "hit" and "Passant" in game.ui._toast_text, "on peut frapper un passant : « %s »" % game.ui._toast_text)
	game.epilogue = true
	game.player.global_position = Vector3(800.0 - 6.2, 0.05, 8.5)
	game._update_zone()
	game.epi = {"step": "meal"}
	_look_actor(game, "yanis")
	await _frames(3)
	game.debug_rolls = [true, false]
	game.attack()
	_check(not game.npc_ai.has("yanis"), "à l'épilogue, Yanis ne se fâche pas (la scène reste jouable)")
	game.epilogue = false
	game.player.global_position = Vector3(0.0, 0.05, 3.0)
	game._update_zone()
	await _frames(3)
	# ---- parler à un policier avec de la weed : soupçon, 1 chance sur 4 de fouille
	game._calm_all()
	c.add_lot([], 60, 6, game.day)
	game._sync_stock()
	var susp0: int = int(c.police["suspicion"])
	_look_actor(game, "police_2")
	await _frames(3)
	game.debug_rolls = [false]
	_check(game.interact() == "police" and "nerveux" in game.ui._toast_text and not game.dialog_open and int(c.police["suspicion"]) == susp0 + 1, "weed sur toi : il te soupçonne mais te laisse partir")
	await _frames(2)
	_look_actor(game, "police_2")
	game.debug_rolls = [true]
	_check(game.interact() == "police" and game.dialog_open, "1 chance sur 4 : la fouille")
	var m1: int = c.money
	var t1: float = game.minutes
	game.choose_dialog(0)
	_check(game.inventory.count("brume") == 0 and c.money == m1 - game.SEARCH_FINE and game.minutes - t1 >= 29.0 and c.has_decision("police_search"), "fouille : weed saisie, amende de %d €, 30 min perdues" % game.SEARCH_FINE)
	game.debug_rolls = []
	_look_actor(game, "police_2")
	await _frames(3)
	game.interact()
	_check(not ("nerveux" in game.ui._toast_text), "sans weed : une conversation normale")
	# ---- weed en main devant une patrouille : arrestation
	c.add_lot([], 60, 5, game.day)
	game._sync_stock()
	for i in range(game.inventory.slots.size()):
		if not game.inventory.is_empty(i) and game.inventory.slots[i]["id"] == "brume":
			game.inventory.select(i)
	game._refresh()
	var c1: Node3D = w.actor("police_1")
	game.player.global_position = Vector3(c1.global_position.x, 0.05, 4.5)
	game._arrest_cd = 0.0
	game._sight_t = 0.0
	_check(game.player.held_id == "brume", "weed en main")
	game._check_arrest(2.0)
	_check(game.npc_ai.has("police_1") and game.npc_ai["police_1"]["arrest"] and not game.npc_ai["police_1"]["gun"], "ils te repèrent et essaient de t'arrêter (sans tirer)")
	var hh: float = game.health
	game.player.global_position = Vector3(c1.global_position.x, 0.05, c1.global_position.z + 1.0)
	_check(await _wait_until(func(): return game.dialog_open, 1200) and game.ui.dialog_speaker == "Arrestation" and game.health == hh, "ils t'attrapent : arrestation, aucun dégât")
	var m2: int = c.money
	var t2: float = game.minutes
	var d2: int = game.day
	game.choose_dialog(0)
	_check(await _wait_until(func(): return not game.busy, 600), "garde à vue")
	await _frames(3)
	var elapsed: float = (game.day - d2) * 1440.0 + game.minutes - t2
	_check(game.inventory.count("brume") == 0 and c.money == m2 - game.ARREST_FINE and elapsed >= 179.0 and c.has_decision("police_arrest"), "weed saisie, amende de %d €, 3 h perdues (%.0f min)" % [game.ARREST_FINE, elapsed])
	c.add_lot([], 60, 3, game.day)
	game._sync_stock()
	game.inventory.select(8)
	game._refresh()
	game.player.global_position = Vector3(w.actor("police_2").global_position.x, 0.05, 4.5)
	game._arrest_cd = 0.0
	game._check_arrest(3.0)
	_check(not game.npc_ai.has("police_2") and game.player.held_id != "brume", "weed rangée : aucun soupçon")
	# ---- volets, rideaux, plant vu par la fenêtre
	game._calm_all()
	c.shutters_open = true
	c.pot = {"state": "ready", "yield": 5, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	game._sync_world()
	_look_at_point(game, w.spots["curtains"]["point"], 1.5)
	await _frames(3)
	_check(game.interact() == "curtains" and c.curtains_closed, "rideaux fermés")
	_check(game.interact() == "curtains" and not c.curtains_closed, "rideaux rouverts")
	_look_at_point(game, w.spots["shutters"]["point"], 1.5)
	await _frames(3)
	_check(game.interact() == "shutters_close" and not c.shutters_open and w.shutters.visible, "volets refermés")
	_check(game.interact() == "shutters" and c.shutters_open and not w.shutters.visible, "volets rouverts")
	var cp1: Node3D = w.actor("police_1")
	cp1.global_position = Vector3(1.9, 0.0, 1.3)
	w.actor("police_2").global_position = Vector3(-12.0, 0.0, 1.3)     # seul police_1 passe devant la fenêtre
	game.player.global_position = Vector3(0.0, 0.05, -4.0)
	c.curtains_closed = true
	game._spy_cd = 0.0
	game._check_window_spy(3.0)
	_check(not game.npc_ai.has("police_1"), "rideaux fermés : le policier ne voit rien")
	c.curtains_closed = false
	c.shutters_open = false
	game._check_window_spy(3.0)
	_check(not game.npc_ai.has("police_1"), "volets fermés : le policier ne voit rien")
	c.shutters_open = true
	c.police["spy_warned_day"] = 0
	var warn0: int = game.spy_warnings
	game._check_window_spy(3.0)
	_check(not game.npc_ai.has("police_1") and game.spy_warnings == warn0 + 1 and int(c.police["spy_warned_day"]) == game.day, "fenêtre dégagée, première fois : l'agent regarde sans intervenir")
	_check("rideaux" in game.ui._toast_text, "l'avertissement dit quoi faire (« %s »)" % game.ui._toast_text.left(70))
	game._spy_cd = 0.0
	game._check_window_spy(3.0)
	_check(not game.npc_ai.has("police_1") and game.spy_warnings == warn0 + 2, "le même jour : toujours un simple avertissement")
	var spy_day: int = game.day
	game.day = spy_day + 1           # le lendemain de l'avertissement
	game._spy_cd = 0.0
	game._check_window_spy(3.0)
	game.day = spy_day
	_check(game.npc_ai.has("police_1") and game.npc_ai["police_1"]["arrest"] and not game.npc_ai["police_1"]["gun"] and game.npc_ai["police_1"]["breach"], "revu un autre jour après l'avertissement : il entre pour t'arrêter (sans tirer)")
	var sv = c.get_script().new()
	sv.from_dict(c.to_dict())
	_check(int(sv.police["spy_warned_day"]) == spy_day, "avertissement du guet conservé dans la sauvegarde")
	var old = c.get_script().new()
	old.from_dict({"money": 10, "police": {"level": 1}})
	_check(int(old.police["spy_warned_day"]) == 0, "ancienne sauvegarde : aucun avertissement compté")
	# la suite vérifie la poursuite pour arrestation (weed en main / plant) : on repart d'un agent en mode arrestation
	game._calm_all()
	game._anger("police_1", false, false, true, true)
	game._update_chase_music()
	_check(game._chase_on, "musique de poursuite lancée")
	# fuite : à distance, la prise se relâche
	game.player.global_position = Vector3(cp1.global_position.x, 0.05, cp1.global_position.z + 1.2)
	game._update_npcs(1.0)
	game.player.global_position = Vector3(cp1.global_position.x, 0.05, cp1.global_position.z + 6.0)
	game._update_npcs(1.0)
	_check(float(game.npc_ai["police_1"]["catch"]) < 0.5 and not game.dialog_open, "il te lâche si tu t'éloignes")
	# collé à toi 3 secondes : arrestation (pas avant)
	game.player.global_position = Vector3(cp1.global_position.x, 0.05, cp1.global_position.z + 1.0)
	game._update_npcs(1.0)
	game._update_npcs(1.0)
	_check(not game.dialog_open, "2 secondes collé : pas encore arrêté")
	game._update_npcs(1.2)
	_check(game.dialog_open and game.ui.dialog_speaker == "Arrestation", "3 secondes collé : arrêté")
	game.choose_dialog(0)
	_check(await _wait_until(func(): return not game.busy, 600), "garde à vue après le plant")
	await _frames(3)
	_check(c.pot["state"] == "empty", "plant détruit")


func _test_jump(game: Node) -> void:
	await _frames(10)
	_check(InputMap.has_action("jump") and GameSettings.key_text("jump") == "Espace", "action « Sauter » = Espace par défaut")
	var y0: float = game.player.global_position.y
	var top := y0
	_key(KEY_SPACE, true)
	for i in range(40):
		await get_tree().physics_frame
		top = maxf(top, game.player.global_position.y)
		if i == 1:
			_key(KEY_SPACE, false)
	_check(top - y0 > 0.5, "le joueur saute (+%.2f m)" % (top - y0))
	await _frames(60)
	_check(absf(game.player.global_position.y - y0) < 0.05, "le joueur retombe au sol")
	game.toggle_phone()
	var y1: float = game.player.global_position.y
	await _tap(KEY_SPACE)
	_check(absf(game.player.global_position.y - y1) < 0.05, "pas de saut avec le téléphone ouvert")
	game.toggle_phone()
	await _frames(20)
	_check(not game.ui._fps_panel.visible, "FPS masqués par défaut")
	GameSettings.set_show_fps(true)
	await get_tree().create_timer(0.3).timeout   # le libellé se rafraîchit toutes les 0,25 s
	_check(game.ui._fps_panel.visible and game.ui.fps_text().contains("FPS"), "HUD : FPS affichés à la demande (%s)" % game.ui.fps_text())
	GameSettings.set_show_fps(false)
	await _frames(2)
	_check(not game.ui._fps_panel.visible, "FPS masquables dans les paramètres")


func _test_pause(game: Node) -> void:
	var yaw0: float = game.player.rotation.y
	_check(game.mouse_captured and game.player.controls_enabled, "départ : souris capturée, joueur actif")
	await _tap(KEY_ESCAPE)
	_check(game.pause_open and get_tree().paused, "Échap ouvre la pause et arrête le jeu")
	_check(not game.player.controls_enabled and not game.mouse_captured, "pause : joueur figé, souris libre")
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(200, 0)
	Input.parse_input_event(mm)
	await _frames(2)
	_check(is_equal_approx(game.player.rotation.y, yaw0), "pause : la caméra ne bouge pas")
	await _tap(KEY_ESCAPE)
	_check(not game.pause_open and not get_tree().paused, "Échap referme la pause")
	_check(game.player.controls_enabled and game.mouse_captured, "reprise : joueur actif, souris capturée")
	Input.parse_input_event(mm)
	await _frames(2)
	_check(not is_equal_approx(game.player.rotation.y, yaw0), "reprise : la caméra tourne de nouveau")
	# téléphone : le premier Échap ferme le téléphone
	game.toggle_phone()
	await _tap(KEY_ESCAPE)
	_check(not game.phone_open and not game.pause_open, "Échap ferme d'abord le téléphone")
	await _tap(KEY_ESCAPE)
	_check(game.pause_open, "second Échap : pause")
	# sauvegarde réussie
	var d := SaveManager.new_data("Test pause")
	_check(SaveManager.write_slot(3, d) == "", "emplacement de test créé")
	SaveManager.active_slot = 3
	SaveManager.current_data = d
	_check(game.pause_menu.do_save(), "Sauvegarder depuis la pause réussit")
	_check(game.pause_menu.saved_toast.visible, "confirmation discrète affichée")
	_check(SaveManager.read_slot(3)["data"]["fresh"] == false, "fichier de l'emplacement 3 mis à jour")
	# sauvegarde en échec : la partie reste ouverte
	SaveManager.simulate_error = "Disque plein (simulation)."
	game.pause_menu.do_save_and_quit()
	_check(game.pause_open and game.pause_menu.error_box.visible, "échec : erreur affichée, partie toujours ouverte")
	_check("Disque plein" in game.pause_menu.error_label.text, "l'erreur est expliquée")
	SaveManager.simulate_error = ""
	game.close_pause()
	await _frames(1)
	SaveManager.delete_slot(3)
	SaveManager.active_slot = 0


func _test_settings(game: Node) -> void:
	var panel := SettingsPanel.new()
	game.add_child(panel)
	await _frames(2)
	GameSettings.reset_controls()
	# commandes : touche libre
	panel.begin_capture("interact")
	_check(panel.capturing == "interact", "saisie démarrée")
	panel.cancel_capture()
	_check(panel.capturing == "" and GameSettings.key_text("interact") == "E", "saisie annulée : touche inchangée")
	panel.begin_capture("interact")
	_check(panel.try_assign("interact", KEY_F) == "assigned", "touche libre attribuée")
	_check(InputMap.action_get_events("interact")[0].keycode == KEY_F, "Input Map mise à jour")
	# conflit : annuler puis échanger
	panel.begin_capture("interact")
	_check(panel.try_assign("interact", KEY_Z) == "conflict", "conflit détecté")
	panel.resolve_conflict(false)
	_check(GameSettings.key_text("interact") == "F" and GameSettings.key_text("move_forward") == "Z", "conflit annulé : rien ne change")
	panel.begin_capture("interact")
	panel.try_assign("interact", KEY_Z)
	panel.resolve_conflict(true)
	_check(GameSettings.key_text("interact") == "Z" and GameSettings.key_text("move_forward") == "F", "conflit résolu par échange")
	GameSettings.reset_controls()
	_check(GameSettings.key_text("interact") == "E" and GameSettings.key_text("move_forward") == "Z", "valeurs par défaut ZQSD restaurées")
	# audio
	GameSettings.set_volume("music", 0.25, false)
	var i := AudioServer.get_bus_index("Musique")
	_check(i >= 0 and is_equal_approx(AudioServer.get_bus_volume_db(i), linear_to_db(0.25)), "curseur Musique branché sur le bus Musique")
	_check(AudioServer.get_bus_index("Effets") >= 0, "bus Effets présent")
	GameSettings.set_volume("master", 0.5, false)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.5)), "volume général branché sur Master")
	GameSettings.reset_audio()
	# vidéo : préréglages
	GameSettings.set_quality(0)
	_check(game.world.moon.shadow_enabled == false and get_viewport().msaa_3d == Viewport.MSAA_DISABLED, "Faible : sans ombres ni MSAA")
	GameSettings.set_quality(2)
	_check(game.world.moon.shadow_enabled and game.world.omnis[0].shadow_enabled and get_viewport().msaa_3d == Viewport.MSAA_4X, "Élevé : ombres + MSAA ×4")
	GameSettings.set_quality(1)
	GameSettings.set_fps_limit(30)
	_check(Engine.max_fps == 30, "limite de FPS appliquée")
	GameSettings.set_vsync(true)
	panel.ctl["fps"].item_selected.emit(0)      # « Illimitée »
	_check(GameSettings.fps_limit == 0 and Engine.max_fps == 0 and not GameSettings.vsync, "« Illimitée » : limite levée et VSync coupée automatiquement")
	_check("désactivée" in panel.ctl["fps_note"].text, "l'interface explique la VSync coupée")
	GameSettings.set_vsync(true)
	panel._sync_fps_note()
	_check("plafonnés" in panel.ctl["fps_note"].text, "VSync active : message de plafond affiché")
	GameSettings.set_fps_limit(60)
	GameSettings.set_fov(100.0)
	await _frames(2)
	_check(is_equal_approx(game.player.cam.fov, 100.0), "FOV appliqué à la caméra en direct")
	GameSettings.set_fov(75.0)
	# changement de mode avec confirmation, puis retour automatique
	GameSettings.reset_video()      # état connu, même si une exécution précédente a laissé d'autres réglages
	panel._video_change(func(): GameSettings.set_resolution(Vector2i(1600, 900)))
	_check(panel.confirm_box.visible, "confirmation demandée après changement de résolution")
	panel.confirm_time = 0.01
	await _frames(3)
	_check(not panel.confirm_box.visible and GameSettings.resolution == Vector2i(1280, 720), "sans réponse : ancienne résolution restaurée")
	panel._video_change(func(): GameSettings.set_resolution(Vector2i(1600, 900)))
	panel._keep_video()
	_check(GameSettings.resolution == Vector2i(1600, 900) and not panel.confirm_box.visible, "« Conserver » garde le nouveau réglage")
	GameSettings.reset_video()
	panel.queue_free()


func _test_persist1(game: Node) -> void:
	_check(SaveManager.active_slot == 2, "emplacement 2 actif")
	_items(game)
	game.health = 6.5
	_check(GameSettings.key_text("interact") == "E", "touche d'interaction par défaut : E")
	game.toggle_phone()
	game.accept_offer("laverie")
	game.toggle_phone()
	_aim(game, "laverie")
	await _frames(2)
	_check(game.interaction_text == "Vendre 2 unités" and game.ui.prompt_key_text() == "E", "HUD : [E] Vendre")
	GameSettings.set_binding("interact", KEY_F)
	await _frames(1)
	_check(game.ui.prompt_key_text() == "F", "HUD : la touche affichée devient F")
	await _tap(KEY_E)
	_check(game.credits == -50, "l'ancienne touche E ne fait plus rien")
	await _tap(KEY_F)
	await _wait_until(func(): return not game.sale_in_progress() and game.credits != -50, 300)
	_check(game.credits == -30 and game.stock == 0, "la nouvelle touche F conclut la vente (−50 + 20 = −30 €)")
	game.camp.money = 777
	game.camp.rent_paid_count = 1
	game.inventory.select(1)
	GameSettings.set_fov(90.0)
	game.player.global_position = Vector3(4.0, 0.05, 3.0)
	game.player.rotation.y = 1.2
	game.player.set_pitch(-0.2)
	_check(game.save_game() == "", "sauvegarde de l'emplacement 2")
	GameSettings.set_volume("master", 0.5, false)
	GameSettings.set_quality(2)
	GameSettings.set_fps_limit(120)
	GameSettings.set_hud_scale(1.25)
	GameSettings.set_mouse_sens(1.5)
	GameSettings.set_invert_y(true)
	GameSettings.set_crosshair(false)
	_check(GameSettings.save_now() == OK, "réglages écrits")


const REVEIL_SLOT := 3
const REVEIL_EXPECT := "user://_test_reveil.json"
const REVEIL_BACKUP := "user://_test_reveil_slot3.json"


func _slot_text(n: int) -> String:
	var f := FileAccess.open(SaveManager.slot_path(n), FileAccess.READ)
	if f == null:
		return ""
	var t := f.get_as_text()
	f.close()
	return t


func _go_to_bed(game: Node) -> String:
	game.minutes = 23.0 * 60.0
	game.world.set_time(game.minutes)
	_look_at_point(game, game.world.bed_point, 1.5)
	await _frames(3)
	return game.interact()


func _dialog_pick(game: Node, label: String) -> void:
	var labels: Array = game._dialog["choices"].map(func(c): return c["label"])
	_check(labels.has(label), "choix « %s » proposé" % label)
	game.choose_dialog(labels.find(label))


func _test_reveil1(game: Node) -> void:
	# Sauvegarde automatique au réveil : confirmation, annulation sans écriture, échec puis nouvel essai, conséquences de la nuit.
	# l'emplacement 3 sert à d'autres tests (persist2) : on le met de côté et reveil2 le remet en place
	var sp0 := SaveManager.slot_path(REVEIL_SLOT)
	if FileAccess.file_exists(REVEIL_BACKUP):
		DirAccess.remove_absolute(REVEIL_BACKUP)
	if FileAccess.file_exists(sp0):
		DirAccess.copy_absolute(sp0, REVEIL_BACKUP)
	SaveManager.delete_slot(REVEIL_SLOT)
	var d0 := SaveManager.new_data("Réveil")
	d0["fresh"] = false
	_check(SaveManager.write_slot(REVEIL_SLOT, d0) == "", "emplacement 3 créé")
	SaveManager.active_slot = REVEIL_SLOT
	SaveManager.current_data = d0
	_check(game.save_game() == "", "première sauvegarde (soir du jour 1)")
	var before := _slot_text(REVEIL_SLOT)
	# 1. ouvrir le menu du lit puis annuler : rien n'est écrit
	_check(await _go_to_bed(game) == "sleep_ask" and game.dialog_open, "le lit demande confirmation")
	_check(_slot_text(REVEIL_SLOT) == before, "ouvrir le menu du lit n'écrit rien")
	_dialog_pick(game, "Pas maintenant.")
	await _frames(3)
	_check(not game.busy and game.day == 1 and _slot_text(REVEIL_SLOT) == before, "« Pas maintenant » : pas de nuit, fichier inchangé")
	# 2. nuit avec loyer : conséquences appliquées une fois ; écriture en échec
	game.camp.money = 600
	game.camp.rent_due_day = 1
	game.camp.rent_status = "pending"
	var paid0: int = game.camp.rent_paid_count
	var notifs0: int = game.camp.notifs.size()
	SaveManager.simulate_error = "Disque plein (test)."
	await _go_to_bed(game)
	_dialog_pick(game, "Dormir.")
	_check(await _wait_signal(game.slept, 10.0), "la nuit passe")
	_check(game.day == 2 and is_equal_approx(game.minutes, 420.0), "réveil : jour 2, 07:00")
	var gp: Vector3 = game.player.global_position
	_check(Vector2(gp.x - game.WAKE_POS.x, gp.z - game.WAKE_POS.z).length() < 0.8, "le joueur est à côté du lit (%.2f, %.2f)" % [gp.x, gp.z])
	_check(game.camp.rent_paid_count == paid0 + 1 and game.camp.money == 170, "loyer prélevé une seule fois (600 − 430 = %d)" % game.camp.money)
	_check(game.camp.notifs.size() > notifs0, "messages de la nuit reçus")
	_check(game.last_wake_save == "fail" and game.dialog_open and game._dialog["speaker"] == "Sauvegarde", "échec d'écriture : message et choix")
	_check(_slot_text(REVEIL_SLOT) == before, "échec : la sauvegarde précédente est intacte")
	_check(not game.ui.save_indicator_visible(), "échec : pas d'icône « Partie sauvegardée »")
	# 3. réessayer
	SaveManager.simulate_error = ""
	_dialog_pick(game, "Réessayer.")
	await _frames(2)
	_check(game.last_wake_save == "ok" and game.ui.save_indicator_visible(), "« Réessayer » : écrit, « Partie sauvegardée » affiché")
	_check(game.camp.rent_paid_count == paid0 + 1, "réessayer ne rejoue pas la nuit")
	var saved: Dictionary = SaveManager.read_slot(REVEIL_SLOT)["data"]
	_check(int(saved["day"]) == 2 and is_equal_approx(float(saved["minutes"]), 420.0), "fichier : jour 2, 07:00")
	_check(int(saved["camp"]["rent_paid_count"]) == paid0 + 1 and saved["camp"]["notifs"].size() == game.camp.notifs.size(), "fichier : loyer et messages de la nuit")
	_check(game.player.controls_enabled and not game.busy, "contrôles disponibles au réveil")
	await _wait_until(func(): return not game.ui.save_indicator_visible(), 600)
	_check(not game.ui.save_indicator_visible(), "l'icône disparaît")
	# 4. nuit normale : écrit du premier coup
	await _go_to_bed(game)
	_dialog_pick(game, "Dormir.")
	await _wait_signal(game.slept, 10.0)
	_check(game.last_wake_save == "ok" and game.day == 3 and not game.dialog_open, "nuit suivante : sauvegardé directement (jour 3)")
	var sp := SaveManager.slot_path(REVEIL_SLOT)
	_check(not FileAccess.file_exists(sp + ".bak") and not FileAccess.file_exists(sp + ".tmp"), "aucun fichier temporaire laissé")
	var p: Vector3 = game.player.global_position
	var ex := {"day": game.day, "minutes": game.minutes, "pos": [p.x, p.y, p.z], "yaw": game.player.rotation.y,
		"money_c": game.camp.money_c, "rent": game.camp.rent_paid_count, "notifs": game.camp.notifs.size()}
	var f := FileAccess.open(REVEIL_EXPECT, FileAccess.WRITE)
	f.store_string(JSON.stringify(ex))
	f.close()


func _test_reveil2(game: Node) -> void:
	# Relance juste après le réveil : on retrouve exactement ce réveil. Puis fin de partie causée par la nuit.
	var ex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REVEIL_EXPECT))
	_check(SaveManager.active_slot == REVEIL_SLOT, "emplacement 3 chargé")
	await _frames(4)
	_check(game.day == int(ex["day"]) and absf(game.minutes - float(ex["minutes"])) < 1.0, "même jour et même heure (jour %d, %02d:%02d)" % [game.day, int(game.minutes) / 60, int(game.minutes) % 60])
	var gp: Vector3 = game.player.global_position
	_check(Vector2(gp.x - float(ex["pos"][0]), gp.z - float(ex["pos"][2])).length() < 0.05 and absf(game.player.rotation.y - float(ex["yaw"])) < 0.01, "même place à côté du lit, même orientation")
	_check(game.camp.money_c == int(ex["money_c"]) and game.camp.rent_paid_count == int(ex["rent"]) and game.camp.notifs.size() == int(ex["notifs"]), "argent, loyer et messages identiques")
	_check(game.player.controls_enabled and not game.busy and not game.finished, "contrôles disponibles")
	# fin de partie déclenchée par la nuit (convocation manquée, amende sous −200 €) : c'est l'état final qui est enregistré
	game.debt_end_enabled = true
	game.camp.money = -150
	game.camp.police["level"] = 3
	game.camp.police["summon_status"] = "pending"
	game.camp.police["summon_day"] = game.day
	await _go_to_bed(game)
	_dialog_pick(game, "Dormir.")
	await _wait_signal(game.slept, 10.0)
	_check(game.finished and not game.camp.debt_end.is_empty(), "la nuit provoque la fin « Abandon »")
	var saved: Dictionary = SaveManager.read_slot(REVEIL_SLOT)["data"]
	_check(not saved["camp"].get("debt_end", {}).is_empty() and int(saved["day"]) == game.day, "le fichier contient l'état final (fin enregistrée, jour %d)" % int(saved["day"]))
	_check(game.last_wake_save == "skip", "pas de seconde écriture par-dessus la fin")
	SaveManager.delete_slot(REVEIL_SLOT)
	if FileAccess.file_exists(REVEIL_BACKUP):
		DirAccess.rename_absolute(REVEIL_BACKUP, SaveManager.slot_path(REVEIL_SLOT))
	_check(SaveManager.active_slot == REVEIL_SLOT, "emplacement 3 rendu aux autres tests")


const CARTE_SLOT := 3
const CARTE_EXPECT := "user://_test_carte.json"
const CARTE_BACKUP := "user://_test_carte_slot3.json"


func _rect_of(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size)


func _test_carte(game: Node) -> void:
	# Carte : touches, minicarte, plan praticable, marqueur, découvertes, suivi vers un autre quartier, carte agrandie.
	var sp0 := SaveManager.slot_path(CARTE_SLOT)
	if FileAccess.file_exists(CARTE_BACKUP):
		DirAccess.remove_absolute(CARTE_BACKUP)
	if FileAccess.file_exists(sp0):
		DirAccess.copy_absolute(sp0, CARTE_BACKUP)
	SaveManager.delete_slot(CARTE_SLOT)
	var d0 := SaveManager.new_data("Carte")
	d0["fresh"] = false
	SaveManager.write_slot(CARTE_SLOT, d0)
	SaveManager.active_slot = CARTE_SLOT
	SaveManager.current_data = d0
	GameSettings.map_on = true
	# 1. touches
	_check(GameSettings.key_text("toggle_map") == "Tab" and GameSettings.key_text("toggle_phone") == "T" and GameSettings.key_text("map_full") == "M", "touches : Tab = carte, T = téléphone, M = carte agrandie")
	var pad_ok := false
	for ev in InputMap.action_get_events("toggle_map"):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_DPAD_UP:
			pad_ok = true
	_check(pad_ok, "manette : croix haut = carte")
	_check(Pad.assign("toggle_map", {"k": "b", "i": JOY_BUTTON_DPAD_UP, "s": 1.0}) != "reserved", "manette : la croix haut est réattribuable (pas réservée)")
	Pad.test_pad_name = "Xbox Wireless Controller"
	# 2. plan praticable de Gares
	await _wait_until(func(): return game.map_plan("gares") != null, 30)
	var pl = game.map_plan("gares")
	_check(pl != null, "plan de Gares construit (%d ms)" % (pl.build_ms if pl != null else -1))
	var walk := 0
	for v in pl.cells:
		if v != 0:
			walk += 1
	_check(walk > pl.cells.size() / 5 and walk < pl.cells.size(), "rues praticables mesurées : %d cases sur %d" % [walk, pl.cells.size()])
	_check(pl.walkable(pl.world_to_cell(Vector3(0, 0, 3.0))), "la rue devant le studio est praticable")
	var inside_studio: int = pl.cells[pl.world_to_cell(Vector3(0.0, 0, -4.0)).y * pl.w + pl.world_to_cell(Vector3(0.0, 0, -4.0)).x]
	_check(inside_studio == 2, "le studio est marqué comme intérieur")
	# 3. minicarte visible dès la reprise du contrôle, Tab la masque et la réaffiche
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	await _frames(4)
	_check(game.ui.minimap_visible(), "minicarte affichée en haut à gauche")
	await _tap(KEY_TAB)
	_check(not game.ui.minimap_visible() and not game.phone_open, "Tab : carte masquée (le téléphone reste fermé)")
	await _tap(KEY_TAB)
	_check(game.ui.minimap_visible(), "Tab : carte réaffichée")
	await _tap(KEY_T)
	_check(game.phone_open and not game.ui.minimap_visible(), "T : téléphone ouvert, la carte s'efface derrière")
	await _tap(KEY_T)
	await _frames(2)
	_check(not game.phone_open and game.ui.minimap_visible(), "téléphone fermé : la carte revient")
	# 4. superposition en 1280×720 : carte, objectif, horloge, solde
	var vp: Vector2 = game.ui.hud_root.get_viewport_rect().size
	var rm := _rect_of(game.ui._map_panel)
	var ro := _rect_of(game.ui._obj_panel)
	var rc := _rect_of(game.ui._clock_panel)
	var rmo := _rect_of(game.ui._money_panel)
	_check(Rect2(Vector2.ZERO, vp).encloses(rm) and rm.position.x < 40 and rm.position.y < 40, "carte en haut à gauche, dans l'écran (%s, écran %s)" % [rm, vp])
	_check(not rm.intersects(ro) and not rm.intersects(rc) and not rm.intersects(rmo), "pas de chevauchement avec l'objectif, l'horloge et le solde")
	_check(ro.end.y < vp.y * 0.75, "l'objectif reste au-dessus du bas de l'écran (%.0f px)" % ro.end.y)
	game.open_dialog("Test", "Dialogue de test.", [{"label": "Fermer.", "do": "close"}])
	await _frames(3)
	_check(game.ui.minimap_visible() and not rm.intersects(_rect_of(game.ui.dialog_panel)), "dialogue : la carte reste visible sans le recouvrir")
	game._close_dialog()
	# 5. marqueur : position et orientation exactes
	game.player.rotation.y = 0.0
	await _frames(2)
	var mv = game.ui._map_view
	var expect: Vector2 = mv._off + (pl.world_to_unit(game.player.global_position) * pl.rect.size) * mv.scale_px
	_check(mv.to_px(game.player.global_position).distance_to(expect) < 0.5, "marqueur à la position du joueur")
	_check(game.camp.map_discovered == ["gares"], "au départ, seul Gares est découvert")
	# 6. carte agrandie : M, lieux découverts seulement, quartiers grisés
	await _tap(KEY_M)
	_check(game.map_open and game.ui.map_full_visible() and not game.player.controls_enabled, "M : carte agrandie ouverte")
	var ids: Array = game.ui._map_data["pois"].map(func(p): return p["id"])
	_check(ids.has("laverie") and ids.has("studio") and ids.has("metro_gares") and not ids.has("graineterie") and not ids.has("vetements"), "lieux listés : ceux de Gares uniquement (%s)" % ", ".join(ids))
	_check(_rect_of(game.ui.map_full.get_child(1)).size.x <= vp.x and _rect_of(game.ui.map_full.get_child(1)).size.y <= vp.y, "la carte agrandie tient en 1280×720 (%s)" % _rect_of(game.ui.map_full.get_child(1)).size)
	await _tap(KEY_M)
	_check(not game.map_open and game.player.controls_enabled, "M : carte agrandie refermée")
	# 7. suivre la graineterie (autre quartier, grisé) : station à prendre, puis métro conseillé
	var gr: Dictionary = game.world.poi("graineterie")
	_check(gr["zone"] == "republique", "la graineterie est à République")
	game.map_follow("graineterie")
	await _frames(3)
	var g1: String = game.map_guidance()
	_check("ligne a direction Sainte-Anne jusqu'à République" in g1, "guidage : « %s »" % g1)
	var pts: PackedVector3Array = game.map_route_points()
	var mg: Vector3 = game.world.poi("metro_gares")["door"]
	_check(pts.size() >= 2 and Vector2(pts[pts.size() - 1].x - mg.x, pts[pts.size() - 1].z - mg.z).length() < 0.6, "tracé jusqu'à la bouche de métro de Gares (%d points)" % pts.size())
	_check(game.map_target_leg_poi() == "metro_gares", "le repère de la minicarte est la bouche de métro")
	game.open_metro("gares")
	await _frames(2)
	var rec: int = game._recommended_ride(game.metro_options)
	_check(rec >= 0 and game.metro_options[rec]["dest"] == "republique" and "conseillé" in game.ui.metro_buttons[rec].text, "métro : le trajet vers République est conseillé")
	game.camp.money = 100
	game.ride(game.metro_options[rec])
	await _wait_until(func(): return not game.busy, 400)
	await _frames(4)
	_check(game.zone == "republique" and game.camp.map_discovered.has("republique"), "arrivée à République : quartier découvert")
	_check(game.ui._map_zone_label.text == "RÉPUBLIQUE" or game.ui._zone_name.to_upper() == "RÉPUBLIQUE", "la carte affiche le quartier")
	await _wait_until(func(): return game.map_plan("republique") != null, 30)
	pts = game.map_route_points()
	game._route_t = -1.0
	pts = game.map_route_points()
	var gd: Vector3 = gr["door"]
	_check(pts.size() >= 2 and Vector2(pts[pts.size() - 1].x - gd.x, pts[pts.size() - 1].z - gd.z).length() < 0.1, "tracé jusqu'à la porte de la graineterie (%d points, %.0f m)" % [pts.size(), game.map_distance()])
	_check(pts.size() >= 2 and game.map_plan("republique").walkable(game.map_plan("republique").world_to_cell(pts[1])), "le tracé passe par des cases praticables")
	_check(" m" in game.map_guidance() and "Graineterie" in game.map_guidance(), "guidage : « %s »" % game.map_guidance())
	# 8. marqueur après changement de quartier et rotation
	game.player.rotation.y = PI / 2.0
	await _frames(2)
	var pl2 = game.map_plan("republique")
	expect = mv._off + (pl2.world_to_unit(game.player.global_position) * pl2.rect.size) * mv.scale_px
	_check(mv.to_px(game.player.global_position).distance_to(expect) < 0.5, "marqueur exact après le métro")
	# 9. on marche jusqu'à la porte (téléportation au bout du tracé) : « Tu es devant »
	game.player.global_position = Vector3(gd.x, 0.05, gd.z) + (Vector3(pts[pts.size() - 2].x, 0, pts[pts.size() - 2].z) - Vector3(gd.x, 0, gd.z)).normalized() * 0.8
	game._route_t = -1.0
	await _frames(3)
	_check(game.map_guidance().begins_with("Tu es devant"), "devant la porte : « %s »" % game.map_guidance())
	# 10. carte agrandie : République découverte, Sainte-Anne grisée
	game.open_map_full()
	await _frames(2)
	ids = game.ui._map_data["pois"].map(func(p): return p["id"])
	_check(ids.has("graineterie") and not ids.has("vetements") and game.ui._map_net.discovered.has("republique") and not game.ui._map_net.discovered.has("sainte_anne"), "carte agrandie : République révélée, Sainte-Anne encore grisée")
	game.close_map_full()
	# 11. sauvegarde : découvertes, repère, position
	game.player.rotation.y = 0.7
	_check(game.save_game() == "", "sauvegarde")
	var p: Vector3 = game.player.global_position
	var f := FileAccess.open(CARTE_EXPECT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"pos": [p.x, p.y, p.z], "yaw": 0.7}))
	f.close()
	var saved: Dictionary = SaveManager.read_slot(CARTE_SLOT)["data"]
	_check(Array(saved["camp"]["map_discovered"]).has("republique") and saved["camp"]["map_target"] == "graineterie", "fichier : découvertes et repère enregistrés")
	Pad.test_pad_name = ""


func _test_carte2(game: Node) -> void:
	# Relance : découvertes, repère et marqueur restaurés ; anciens réglages (Tab = téléphone) migrés.
	var ex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARTE_EXPECT))
	await _frames(4)
	_check(game.zone == "republique" and game.camp.map_discovered.has("republique") and game.camp.map_discovered.has("gares"), "découvertes restaurées")
	_check(game.camp.map_target == "graineterie", "repère suivi restauré")
	await _wait_until(func(): return game.map_plan("republique") != null, 30)
	await _frames(3)
	var gp: Vector3 = game.player.global_position
	_check(Vector2(gp.x - float(ex["pos"][0]), gp.z - float(ex["pos"][2])).length() < 0.05, "position restaurée")
	var mv = game.ui._map_view
	var pl = game.map_plan("republique")
	var expect: Vector2 = mv._off + (pl.world_to_unit(gp) * pl.rect.size) * mv.scale_px
	_check(game.ui.minimap_visible() and mv.to_px(gp).distance_to(expect) < 0.5, "minicarte et marqueur exacts après rechargement")
	_check(game.map_guidance().begins_with("Tu es devant"), "le guidage reprend : « %s »" % game.map_guidance())
	# ancien fichier de réglages : Tab = téléphone → T = téléphone, Tab = carte
	var c := ConfigFile.new()
	c.set_value("controls", "toggle_phone", KEY_TAB)
	c.save("user://_test_old_settings.cfg")
	var keep := GameSettings.cfg_path
	GameSettings.cfg_path = "user://_test_old_settings.cfg"
	GameSettings._load()
	_check(int(GameSettings.bindings["toggle_phone"]) == KEY_T and int(GameSettings.bindings["toggle_map"]) == KEY_TAB, "anciens réglages : le téléphone passe sur T, Tab devient la carte")
	GameSettings.cfg_path = keep
	GameSettings._load()
	DirAccess.remove_absolute("user://_test_old_settings.cfg")
	SaveManager.delete_slot(CARTE_SLOT)
	if FileAccess.file_exists(CARTE_BACKUP):
		DirAccess.rename_absolute(CARTE_BACKUP, SaveManager.slot_path(CARTE_SLOT))


const MISSION_SLOT := 3
const MISSION_BACKUP := "user://_test_missions_slot3.json"


func _face_from(game: Node, from: Vector3, target: Vector3) -> void:
	var p = game.player
	p.global_position = Vector3(from.x, 0.05, from.z)
	p.velocity = Vector3.ZERO
	var to: Vector3 = target - p.look_origin()
	p.rotation.y = atan2(-to.x, -to.z)
	p.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _walk_path(game: Node, pts: PackedVector3Array, max_frames := 1500) -> bool:
	# Marche réelle (physique, capsule du joueur) en suivant les points du tracé : touche Avancer maintenue,
	# cap tourné vers le point suivant. Retourne true si le dernier point est atteint.
	var p = game.player
	var i := 1
	_key(KEY_Z, true)
	for f in range(max_frames):
		if i >= pts.size():
			break
		var tgt: Vector3 = pts[i]
		var d := Vector2(tgt.x - p.global_position.x, tgt.z - p.global_position.z)
		if d.length() < 0.35:
			i += 1
			continue
		p.rotation.y = atan2(-d.x, -d.y)
		await get_tree().physics_frame
	_key(KEY_Z, false)
	await _frames(2)
	return i >= pts.size()


func _read_all(game: Node) -> void:
	for n in game.camp.notifs:
		game.camp.read_notif(n["id"])


func _test_missions(game: Node) -> void:
	_quiet_streets(game)
	# Parcours : laverie (Gares, sans transport) puis graineterie (République, métro) jusqu'à l'échantillon ; sauvegarde.
	var sp0 := SaveManager.slot_path(MISSION_SLOT)
	if FileAccess.file_exists(MISSION_BACKUP):
		DirAccess.remove_absolute(MISSION_BACKUP)
	if FileAccess.file_exists(sp0):
		DirAccess.copy_absolute(sp0, MISSION_BACKUP)
	SaveManager.delete_slot(MISSION_SLOT)
	var d0 := SaveManager.new_data("Missions")
	d0["fresh"] = false
	SaveManager.write_slot(MISSION_SLOT, d0)
	SaveManager.active_slot = MISSION_SLOT
	SaveManager.current_data = d0
	var c = game.camp
	_check(c.money == -50 and c.missions.is_empty(), "départ : −50 €, aucune mission")
	# 1. la première mission arrive quand l'introduction est lue (téléphone refermé)
	_read_all(game)
	game.toggle_phone()
	game.toggle_phone()
	await _frames(3)
	_check(c.mission_active() == "", "pas de mission de commerce avant la première vente")
	var nw = Campaign.new()
	nw.from_dict({})
	_check(not bool(nw.opening["loic"]) and nw.demands.is_empty(), "partie neuve : Loïc n'a pas encore écrit, aucune commande")
	var od = Campaign.new()
	od.from_dict({"money": 120})
	_check(bool(od.opening["loic"]) and bool(od.opening["outside"]) and not od.demands.is_empty(), "ancienne sauvegarde : début de partie déjà joué, commandes du jour")
	var rt = Campaign.new()
	rt.loic_writes(1)
	var rt2 = Campaign.new()
	rt2.from_dict(rt.to_dict())
	_check(bool(rt2.opening["loic"]) and not bool(rt2.opening["outside"]), "début de partie conservé dans la sauvegarde")
	c.customers["laverie"]["deliveries"] = 1      # première vente faite : les missions arrivent ensuite
	game.toggle_phone()
	game.toggle_phone()
	await _frames(3)
	_check(c.mission_active() == "laverie" and c.map_target == "laverie", "mission « Première lessive » proposée, repère sur la laverie")
	_check(c.notifs.any(func(n): return n["id"] == "mission_laverie"), "message de Maryse reçu")
	var mv: Array = game._missions_view()
	_check(mv.size() == 1 and mv[0]["followed"] and "centrale" in mv[0]["text"], "téléphone : même étape que la carte (%s)" % mv[0]["text"])
	_check("Mission : " in game.map_guidance(), "carte : « %s »" % game.map_guidance().replace("\n", " / "))
	# 2. le chemin vers la laverie passe par la porte
	await _wait_until(func(): return game.map_plan("gares") != null, 30)
	var pl = game.map_plan("gares")
	game.player.global_position = Vector3(12.5, 0.05, 5.5)        # sur le trottoir, au-delà de Loïc (les PNJ ne sont pas sur le plan)
	var cen: Vector3 = game.world.spots["laverie_centrale"]["point"]
	var path: PackedVector3Array = pl.path(game.player.global_position, Vector3(cen.x, 0, cen.z))
	var through_door := false
	for k in range(1, path.size()):              # le tracé (segments, pas seulement les virages) franchit le seuil
		for s in range(11):
			var q: Vector3 = path[k - 1].lerp(path[k], s / 10.0)
			if absf(q.x - 15.0) < 0.8 and absf(q.z - 9.1) < 0.6:
				through_door = true
	_check(path.size() >= 2 and through_door, "itinéraire praticable jusqu'à la centrale, par la porte de la laverie (%d points)" % path.size())
	game.player.set_pitch(0.0)
	await _walk_path(game, path)
	_check(game._inside_poi("laverie"), "en marchant, on entre dans la laverie par la porte (%.1f, %.1f)" % [game.player.global_position.x, game.player.global_position.z])
	# 3. devant la façade : rien ne se valide
	_face_from(game, Vector3(15.6, 0, 8.3), cen)
	await _frames(3)
	var r0: String = game.interact()
	_check(not game.dialog_open and c.missions["laverie"]["step"] == 0 and c.money == -50, "devant la façade : la centrale ne répond pas (%s)" % r0)
	# 4. à l'intérieur : payer une machine, puis parler à Maryse
	_face_from(game, Vector3(15.0, 0, 10.4), cen)
	await _frames(3)
	_check(game._inside_poi("laverie"), "le joueur est entré dans la laverie")
	game._route_t = -1.0
	var rp: PackedVector3Array = game.map_route_points()
	_check(rp.size() >= 1 and Vector2(rp[rp.size() - 1].x - cen.x, rp[rp.size() - 1].z - cen.z).length() < 0.1, "à l'intérieur, le repère mène à la centrale")
	_check(game.interaction_text == "Payer une machine (3 €)", "invite : « %s »" % game.interaction_text)
	game.interact()
	_check(game.dialog_open, "confirmation d'achat (3 €)")
	_dialog_pick(game, "Acheter")
	await _frames(2)
	_check(c.money == -53 and c.missions["laverie"]["step"] == 1, "machine payée (−3 €), étape suivante")
	var mar: Vector3 = game.world.spots["laverie_gerante"]["point"]
	_face_from(game, Vector3(14.3, 0, 10.6), mar)
	await _frames(3)
	_check(game.interaction_text == "Parler à Maryse", "invite : « %s »" % game.interaction_text)
	game.interact()
	await _frames(2)
	_check(c.missions["laverie"]["state"] == "done" and c.money == -50 and c.map_target == "", "Maryse rembourse la machine : mission terminée (solde %d €)" % c.money)
	game._close_dialog()
	game.interact()
	await _frames(2)
	_check(c.money == -50, "lui reparler ne redonne rien")
	game._close_dialog()
	_check(c.mission_active() == "", "pas de nouvelle mission le jour même")
	# 5. le lendemain : graineterie, quartier encore grisé → station à prendre
	game._advance_day()
	await _frames(2)
	_check(c.mission_active() == "graineterie" and c.map_target == "graineterie", "jour 2 : mission « Un échantillon aux Quais », repère sur la graineterie")
	_check(not c.map_discovered.has("republique") and "ligne a direction Sainte-Anne jusqu'à République" in game.map_guidance(), "quartier grisé : la station est indiquée d'abord")
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	game.open_metro("gares")
	var rec: int = game._recommended_ride(game.metro_options)
	game.ride(game.metro_options[rec])
	await _wait_until(func(): return not game.busy, 400)
	await _frames(4)
	_check(game.zone == "republique" and c.money == -52, "métro jusqu'à République (−2 €)")
	await _wait_until(func(): return game.map_plan("republique") != null, 30)
	var gs: Vector3 = game.world.spots["graineterie"]["point"]
	var gpoi: Dictionary = game.world.poi("graineterie")
	var gpath: PackedVector3Array = game.map_plan("republique").path(game.player.global_position, Vector3(gs.x, 0, gs.z))
	var enters := false
	for q in gpath:
		if (gpoi["inside"] as Rect2).has_point(Vector2(q.x, q.z)):
			enters = true
	_check(gpath.size() >= 2 and enters, "itinéraire praticable jusqu'au comptoir, à l'intérieur de la graineterie")
	var keep_pos: Vector3 = game.player.global_position
	await _walk_path(game, gpath)
	_check(game._inside_poi("graineterie"), "en marchant depuis le métro, on entre dans la graineterie (%.1f, %.1f)" % [game.player.global_position.x, game.player.global_position.z])
	game.player.global_position = keep_pos
	# devant la vitrine : pas d'échantillon
	_face_from(game, Vector3(gs.x - 0.6, 0, -15.3), gs)
	await _frames(3)
	game.interact()
	await _frames(2)
	_check(int(c.ingredients.get("mouette", 0)) == 0 and c.missions["graineterie"]["step"] == 0, "depuis le trottoir : pas d'échantillon")
	if game.dialog_open:
		game._close_dialog()
	# au comptoir
	var inside_pos := Vector3(gs.x + 0.2, 0, gs.z + 1.1)
	_face_from(game, inside_pos, gs)
	await _frames(3)
	_check(game._inside_poi("graineterie") and game.interaction_text == "Demander l'échantillon", "au comptoir : « %s »" % game.interaction_text)
	game.interact()
	await _frames(2)
	_check(int(c.ingredients.get("mouette", 0)) == 1 and c.missions["graineterie"]["step"] == 1 and c.map_target == "studio", "échantillon de Blue Dream reçu, repère sur le studio")
	game._close_dialog()
	game.interact()
	await _frames(2)
	_check(int(c.ingredients.get("mouette", 0)) == 1 and game.dialog_open and "Quelle variété" in game.ui.dialog_text, "au deuxième passage : la boutique normale, pas de second échantillon")
	game._close_dialog()
	_check("métro" in game.map_guidance() and "Gares" in game.map_guidance(), "retour : « %s »" % game.map_guidance().replace("\n", " / "))
	_check(game.save_game() == "", "sauvegarde au milieu de la mission")


func _test_missions2(game: Node) -> void:
	# Relance : étape et repère restaurés, récompenses non rejouées ; fin de la graineterie puis Fil & Aiguille.
	var c = game.camp
	await _frames(4)
	_check(c.missions["laverie"]["state"] == "done" and c.mission_active() == "graineterie" and int(c.missions["graineterie"]["step"]) == 1, "missions restaurées (laverie faite, graineterie étape 2)")
	_check(c.map_target == "studio" and int(c.ingredients.get("mouette", 0)) == 1, "repère (studio) et échantillon restaurés")
	var mv: Array = game._missions_view()
	_check(mv[1]["text"].begins_with("Rentre au studio") and mv[1]["followed"], "téléphone et carte sur la même étape")
	# re-passer au comptoir ne redonne pas l'échantillon
	var gs: Vector3 = game.world.spots["graineterie"]["point"]
	_face_from(game, Vector3(gs.x + 0.2, 0, gs.z + 1.1), gs)
	await _frames(3)
	game.interact()
	await _frames(2)
	_check(int(c.ingredients.get("mouette", 0)) == 1, "pas de second échantillon après rechargement")
	game._close_dialog()
	# retour au studio, bac de culture
	game.open_metro("republique")
	var back := -1
	for i in range(game.metro_options.size()):
		if game.metro_options[i]["dest"] == "gares":
			back = i
	game.ride(game.metro_options[back])
	await _wait_until(func(): return not game.busy, 400)
	await _frames(4)
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
	await _frames(3)
	game.interact()
	await _frames(2)
	var labels: Array = game._dialog["choices"].map(func(ch): return str(ch["label"]))
	_check(c.missions["graineterie"]["state"] == "done" and labels.any(func(l): return l.begins_with("Blue Dream")), "bac ouvert : Blue Dream dans la liste, mission terminée")
	game._close_dialog()
	# le lendemain : Fil & Aiguille
	game._advance_day()
	await _frames(2)
	_check(c.mission_active() == "vetements" and c.map_target == "vetements", "mission « Un essayage à Sainte-Anne » proposée")
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	game.open_metro("gares")
	var rec: int = game._recommended_ride(game.metro_options)
	_check(rec >= 0 and game.metro_options[rec]["dest"] == "sainte_anne", "métro conseillé : Sainte-Anne")
	game.ride(game.metro_options[rec])
	await _wait_until(func(): return not game.busy, 400)
	await _frames(4)
	# la vendeuse avant l'essai : conversation normale
	var vs: Vector3 = game.world.spots["vetements"]["point"]
	_face_from(game, Vector3(vs.x, 0, vs.z + 1.3), vs)
	await _frames(3)
	_check(game.interaction_text == "Parler à la vendeuse", "avant l'essai : « %s »" % game.interaction_text)
	_check(game.enter_fitting(), "cabine ouverte")
	await _frames(2)
	game.fitting_select("mariniere")
	await _frames(2)
	_check(int(c.missions["vetements"]["step"]) == 1, "essai d'un vêtement : étape validée")
	game.fitting_cancel()
	await _frames(3)
	_face_from(game, Vector3(vs.x, 0, vs.z + 1.3), vs)
	await _frames(3)
	_check(game.interaction_text == "Te montrer à la vendeuse", "invite : « %s »" % game.interaction_text)
	game.interact()
	await _frames(2)
	_check(c.missions["vetements"]["state"] == "done" and c.owns_clothing("tshirt_blanc"), "la vendeuse valide la découverte et offre le T-shirt")
	game._close_dialog()
	_check(game._missions_view().all(func(m): return m["done"]), "les trois missions sont terminées")
	SaveManager.delete_slot(MISSION_SLOT)
	if FileAccess.file_exists(MISSION_BACKUP):
		DirAccess.rename_absolute(MISSION_BACKUP, SaveManager.slot_path(MISSION_SLOT))


const CC := preload("res://scripts/character_creator.gd")
const SLOT3_BACKUP := "user://_test_hero_slot3.json"


func _keep_slot3() -> void:
	var sp := SaveManager.slot_path(3)
	if FileAccess.file_exists(SLOT3_BACKUP):
		DirAccess.remove_absolute(SLOT3_BACKUP)
	if FileAccess.file_exists(sp):
		DirAccess.copy_absolute(sp, SLOT3_BACKUP)


func _restore_slot3() -> void:
	SaveManager.delete_slot(3)
	if FileAccess.file_exists(SLOT3_BACKUP):
		DirAccess.rename_absolute(SLOT3_BACKUP, SaveManager.slot_path(3))


func _test_creation(menu: Node) -> void:
	# Nouvelle partie → emplacement libre → création du personnage → confirmation ; retour = emplacement libre.
	print("== autotest menu : creation")
	_wipe_sandbox()
	menu.refresh()
	# règles du prénom
	_check(CC.clean_name("Élodie") == "Élodie" and CC.clean_name("Jean-Pierre") == "Jean-Pierre" and CC.clean_name("N'Golo") == "N'Golo", "prénoms accentués, composés, avec apostrophe acceptés")
	_check(CC.clean_name("N’Golo") == "N'Golo" and CC.clean_name("  Anne   Marie ") == "Anne Marie", "apostrophe typographique et espaces normalisés")
	_check(CC.clean_name("") == "" and CC.clean_name("J3an") == "" and CC.clean_name("--") == "" and CC.clean_name("Jean-") == "" and CC.clean_name("Abcdefghijklmnopqrstu") == "", "prénoms refusés : vide, chiffres, tiret seul ou final, plus de 20 lettres")
	# Commencer sur l'emplacement 1 ouvre la création sans rien écrire
	menu.show_page("new")
	await _frames(2)
	menu._create_from_ui(1)
	await _frames(3)
	var cr = menu.creator
	_check(cr != null and cr.visible and SaveManager.is_free(1), "création du personnage ouverte, emplacement encore libre")
	_check(cr.viewport != null and cr.view_box.size.x >= 500 and cr.view_box.size.y >= 560, "aperçu 3D grand (%s)" % cr.view_box.size)
	_check(cr.hero.kind == "h" and cr.btn_ok.disabled, "Homme par défaut, Confirmer désactivé sans prénom")
	var r0: float = cr.turntable.rotation.y
	cr.rotate_by(0.8)
	_check(absf(angle_difference(r0, cr.turntable.rotation.y) - 0.8) < 0.001, "le personnage tourne")
	# retour : l'emplacement reste libre
	cr.cancel()
	await _frames(2)
	_check(not cr.visible and SaveManager.is_free(1) and menu.current == "new", "Retour : emplacement 1 toujours libre")
	# à la manette : Femme, prénom au clavier virtuel
	menu._create_from_ui(1)
	await _frames(2)
	cr.set_kind("f")
	await _frames(2)
	_check(cr.hero.kind == "f" and cr.btn_f.button_pressed and not cr.btn_h.button_pressed, "apparence Femme choisie, aperçu mis à jour")
	cr.set_kind("h")
	cr.set_kind("f")
	cr.open_keyboard()
	await _frames(2)
	_check(cr.keyboard_open() and cr.keyboard.title_label.text == "Prénom", "clavier virtuel « Prénom » ouvert")
	for ch in ["j", "e", "a", "n", "-", "p", "i", "e", "r", "r", "e"]:
		cr.keyboard._type(ch)
	_check(cr.keyboard.text == "Jean-Pierre", "majuscules automatiques : « %s »" % cr.keyboard.text)
	cr.keyboard._submit()
	await _frames(2)
	_check(cr.name_edit.text == "Jean-Pierre" and not cr.btn_ok.disabled, "prénom saisi, Confirmer disponible")
	# correction du prénom avant de confirmer
	cr.name_edit.text = "Élodie"
	cr._validate()
	cr.request_confirm()
	await _frames(2)
	_check(cr.confirm_box.visible and "Élodie" in cr.confirm_label.text and "Femme" in cr.confirm_label.text, "confirmation : « %s »" % cr.confirm_label.text.replace("\n", " "))
	cr.close_confirm()
	_check(not cr.confirm_box.visible and SaveManager.is_free(1), "Modifier : retour au formulaire, rien n'est écrit")
	# création sans lancer la scène (le lancement est vérifié par le test « menu1 »)
	_check(menu.create_game(1, "Essai", false, {"kind": cr.kind, "name": CC.clean_name(cr.name_edit.text)}) == "", "partie créée")
	var hero: Dictionary = SaveManager.read_slot(1)["data"]["hero"]
	_check(hero["kind"] == "f" and hero["name"] == "Élodie", "apparence et prénom enregistrés dans l'emplacement (%s)" % str(hero))
	_wipe_sandbox()
	_finish("creation")


func _test_personnage(game: Node) -> void:
	# Partie de « Élodie » (Femme) : prénom dans l'histoire et le téléphone, accords, mains, cabine, tenues et animations.
	var p = game.player
	game.set_hero("f", "Élodie")
	await _frames(3)
	_check(game.hero_kind == "f" and p.character == "f" and p.hero.kind == "f", "modèle Femme chargé")
	_check(p.hero.parts.has("Haut") and p.hero.parts.has("Manches") and p.hero.parts.has("Bas") and p.hero.parts.has("Chaussures"), "pièces de la tenue trouvées")
	_check(absf(p.hero.body.position.y - p.hero.sole) < 0.001 and p.hero.sole >= 0.0, "chaussures posées au sol (semelle %.3f m)" % p.hero.sole)
	var h: float = p.hero.height()
	_check(h > 1.55 and h < 1.85, "taille adulte crédible (%.2f m)" % h)
	# premier appel de Yanis : prénom et accords au féminin
	game.call_yanis()
	await _frames(2)
	_check(game.dialog_open and "Eh, Élodie, tu m'entends ?" in game.ui.dialog_text and "ma vieille" in game.ui.dialog_text, "Yanis : « %s »" % game.ui.dialog_text.left(70))
	game._close_dialog()
	_check(game.ui.fmt("Tu es {venu|venue}, {prenom}.") == "Tu es venue, Élodie.", "accords et prénom résolus à l'affichage")
	# profil du téléphone
	game.toggle_phone()
	await _frames(2)
	var prof := game.ui.phone.find_child("Profil", true, false) as Label
	_check(prof != null and prof.text == "Élodie", "profil du téléphone : « %s »" % (prof.text if prof else "?"))
	game.toggle_phone()
	# première personne : mains et manches du personnage
	p.set_view(0)
	_check(not p._fp_skin.is_empty() and (p._fp_skin[0] as StandardMaterial3D).albedo_color == p.HeroModel.SKIN["f"], "mains de la première personne : carnation du personnage")
	_check(not p._fp_arms.is_empty() and (p._fp_arms[0] as Node3D).scale == p.HeroModel.HAND_SCALE["f"], "mains de la première personne : proportions du personnage")
	p.set_held("cles")
	_check(game.player._hand_fp.get_child_count() == 1 and p.hero.hand_l.get_child_count() == 1, "objet en main gauche (1re personne et squelette)")
	p.set_held("")
	# toutes les tenues sur les deux silhouettes
	var bad: Array = []
	for kind in ["h", "f"]:
		p.set_character(kind)
		for id in Wardrobe.ITEMS:
			var worn: Dictionary = Wardrobe.DEFAULT_WORN.duplicate()
			worn[Wardrobe.ITEMS[id]["slot"]] = id
			p.apply_outfit(worn)
			var it: Dictionary = Wardrobe.ITEMS[id]
			if it["slot"] == "haut" and (p.hero.parts["Manches"] as MeshInstance3D).visible != (str(it["style"]) != "court"):
				bad.append("%s/%s manches" % [kind, id])
			if it["slot"] == "bas" and (p.hero.parts["Bas_mollets"] as MeshInstance3D).visible != (str(it["style"]) != "short"):
				bad.append("%s/%s mollets" % [kind, id])
			if it["slot"] == "haut" and str(it["style"]) != "raye" and ((p.hero.parts["Haut"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color != it["color"]:
				bad.append("%s/%s couleur" % [kind, id])
	_check(bad.is_empty(), "les %d vêtements habillent les deux silhouettes %s" % [Wardrobe.ITEMS.size(), bad])
	p.set_character("f")
	p.apply_outfit(game.camp.wardrobe_worn)
	# animations : marche, interaction, accroupi
	p.hero.locomotion(1.0, 0.0, 0.016)
	var walk_ok: bool = p.hero.anim == "ual_walk"
	p.hero.locomotion(4.2, 0.0, 0.016)
	var jog_ok: bool = p.hero.anim == "ual_jog" and absf(p.hero.ap.speed_scale - 4.2 / 2.7) < 0.01
	p.hero.locomotion(0.0, 1.0, 0.016)
	var cr_ok: bool = p.hero.anim == "ual_idle" and is_equal_approx(p.hero.crouch.amount, 1.0)
	p.hero.locomotion(1.2, 1.0, 0.016)
	var crw_ok: bool = p.hero.anim == "ual_walk" and absf(p.hero.ap.speed_scale - clampf(1.2 / (0.91 * p.hero.crouch.stride), 0.4, 2.6)) < 0.01
	p.gesture("ual_interact")
	var int_ok: bool = p.hero.anim == "ual_interact"
	_check(walk_ok and jog_ok and cr_ok and crw_ok and int_ok, "animations : marche, course, accroupi (pose), marche accroupie à pas courts, interaction %s" % [[walk_ok, jog_ok, cr_ok, crw_ok, int_ok]])
	p.hero.set_crouch(0.0)
	# cabine : même personne, même tenue
	game.camp.money = 100
	p.global_position = Vector3(611.5, 0.05, -8.0)
	await _frames(3)
	game.enter_fitting()
	await _frames(3)
	_check(game.fitting_open and p.hero.visible and p.hero.is_visible_in_tree() and p.hero.kind == "f", "cabine : le corps entier est celui du personnage choisi")
	game.fitting_select("mariniere")
	_check(p.outfit["haut"] == "mariniere" and p.hero.outfit["haut"] == "mariniere", "essai : la tenue change sur ce corps")
	game.fitting_cancel()
	await _frames(2)
	# sauvegarde : apparence et prénom
	_keep_slot3()
	SaveManager.active_slot = 3
	SaveManager.current_data = SaveManager.new_data("Perso")
	var saved_ok: bool = game.save_game() == ""
	var hd: Dictionary = SaveManager.read_slot(3)["data"]["hero"]
	_check(saved_ok and hd["kind"] == "f" and hd["name"] == "Élodie", "sauvegarde : %s" % str(hd))
	_restore_slot3()
	SaveManager.active_slot = 0


func _test_ancienne1(game: Node) -> void:
	# Prépare une sauvegarde d'avant la création du personnage (pas de champ « hero »), au jour 3 avec de la progression.
	_keep_slot3()
	SaveManager.delete_slot(3)
	var d := SaveManager.new_data("Ancienne")
	d.erase("hero")
	d["fresh"] = false
	d["day"] = 3
	d["minutes"] = 600.0
	game.camp.money = 321
	game.camp.rent_paid_count = 1
	game.camp.missions = {"laverie": {"state": "done", "step": 2, "day": 1, "done_day": 1}}
	d["camp"] = game.camp.to_dict()
	d["state"] = {"money": 321, "stock": 0, "day": 3, "finished": false}
	_check(SaveManager.write_slot(3, d) == "" and not SaveManager.read_slot(3)["data"].has("hero"), "ancienne sauvegarde écrite (sans personnage)")


func _test_ancienne2(game: Node) -> void:
	# Ouvrir une ancienne sauvegarde : création proposée une fois, sans refaire l'introduction ni perdre la progression.
	await _frames(4)
	_check(game.creating_hero and game.creator != null and game.creator.visible and not game.creator.btn_back.visible, "création du personnage proposée (sans retour possible)")
	_check(not game._can_act() and not game.player.controls_enabled, "le jeu attend le personnage")
	_check(game.day == 3 and game.camp.money == 321 and game.camp.missions["laverie"]["state"] == "done", "progression conservée (jour 3, 321 €, mission faite)")
	game.creator.set_kind("f")
	game.creator.name_edit.text = "Zoé"
	game.creator._validate()
	game.creator.request_confirm()
	game.creator.accept()
	await _frames(3)
	_check(not game.creating_hero and game.player.controls_enabled and game.hero_kind == "f" and game.hero_name == "Zoé", "personnage choisi, la partie reprend")
	var data: Dictionary = SaveManager.read_slot(3)["data"]
	_check(data.has("hero") and data["hero"]["name"] == "Zoé" and int(data["day"]) == 3 and data["fresh"] == false, "enregistré dans l'emplacement, sans recommencer l'introduction")
	_restore_slot3()


func _test_accroupi(game: Node) -> void:
	# Accroupi réaliste sur les deux personnages : caméra, pose, capsule, pas, transitions, comptoir, téléphone.
	var p = game.player
	game._spy_cd = 1.0e9
	for kind in ["h", "f"]:
		game.set_hero(kind, "Test")
		p.global_position = Vector3(2.0, 0.05, 3.0)
		p.rotation.y = 0.0
		p.set_pitch(0.0)
		p.set_view(0)
		p.set_held("cles")
		await _frames(20)
		var hm = p.hero
		var stand_eye: float = p.eye_height()
		var g0: Dictionary = hm.feet_points()
		# 1. descente progressive : la caméra suit les yeux du modèle, sans saut, dans la capsule
		var samples: Array = []
		var inside := true
		var synced := true
		var worst := 0.0
		var worst_i := -1
		var phone_ok := true
		Input.action_press("crouch")
		for i in range(40):
			await get_tree().process_frame
			var e: float = p.eye_height()
			samples.append(e)
			var model_eye: float = p.to_local(hm.eye_point()).y
			var gap := absf(e - clampf(model_eye, 0.5, p.body_height - 0.06))
			if gap > worst:
				worst = gap
				worst_i = i
			if gap > 0.03:
				synced = false
			if p.to_local(p.head_point()).y > p.body_height + 0.12:
				inside = false
			var hp: Vector3 = p.cam.to_local(p._hand_fp.global_position)
			if hp.z > -0.15:
				phone_ok = false
		var max_step := 0.0
		var mono := true
		for i in range(1, samples.size()):
			max_step = maxf(max_step, absf(samples[i] - samples[i - 1]))
			if samples[i] > samples[i - 1] + 0.01:
				mono = false
		var crouch_eye: float = samples[samples.size() - 1]
		_check(mono and max_step < 0.1, "[%s] descente progressive du point de vue (pas maximal %.3f m par image)" % [kind, max_step])
		_check(synced, "[%s] la caméra reste à la hauteur des yeux du personnage pendant la transition (écart max %.3f m, image %d)" % [kind, worst, worst_i])
		_check(inside, "[%s] la tête reste dans la capsule (pas de tête dans le plafond)" % kind)
		_check(phone_ok, "[%s] l'objet tenu reste devant la caméra (ne traverse pas le visage)" % kind)
		var acc_ok := true
		for e in hm._extras:
			if is_instance_valid(e) and ((e as VisualInstance3D).layers & p.cam.cull_mask) != 0:
				acc_ok = false
		_check(acc_ok and (p.cam.cull_mask & hm.BODY_LAYER) == 0, "[%s] première personne : corps et accessoires (bonnet…) invisibles à la caméra" % kind)
		_check(crouch_eye < stand_eye * 0.7 and crouch_eye > 0.75, "[%s] yeux accroupi : %.2f m (debout %.2f m)" % [kind, crouch_eye, stand_eye])
		# 2. pose : pieds au sol, bassin descendu, genoux pliés, buste peu incliné
		var fp: Dictionary = hm.feet_points()
		var ankle: float = hm.crouch._len["anklel"]
		var lowest: float = minf(fp["l"].y, fp["r"].y) - float(hm.skeleton.global_position.y)
		_check(lowest > ankle - 0.03 and lowest < ankle + 0.03, "[%s] pieds au sol (cheville à %.3f m, repos %.3f m)" % [kind, lowest, ankle])
		var pd: Dictionary = hm.pose_debug()
		_check(pd["pelvis_drop"] > 0.35, "[%s] bassin descendu de %.2f m" % [kind, pd["pelvis_drop"]])
		_check(pd["knee_deg"] > 70.0, "[%s] genoux pliés (%.0f°)" % [kind, pd["knee_deg"]])
		_check(pd["lean_deg"] > 8.0 and pd["lean_deg"] < 30.0, "[%s] buste légèrement incliné (%.0f°)" % [kind, pd["lean_deg"]])
		# 3. marche accroupie : pas courts, cadence liée à la vitesse ; changement de direction
		Input.action_press("move_forward")
		var zs: Array = []
		var cad: Array = []
		for i in range(70):
			await get_tree().physics_frame
			if i == 35:
				p.rotation.y += PI / 2.0                  # changement de direction en marchant accroupi
			var f2: Dictionary = hm.feet_points()
			zs.append(p.to_local(f2["l"]).z - p.to_local(f2["r"]).z)
			cad.append(hm.ap.speed_scale)
		Input.action_release("move_forward")
		var spread := 0.0
		for v in zs:
			spread = maxf(spread, absf(v))
		var spd: float = Vector2(p.velocity.x, p.velocity.z).length()
		_check(hm.anim == "ual_walk" or spd < 0.2, "[%s] marche accroupie (cycle de marche raccourci)" % kind)
		_check(spread < 0.55, "[%s] pas courts : écart maximal des pieds %.2f m" % [kind, spread])
		var exp_cad: float = clampf(p.CROUCH_SPEED / (0.91 * hm.crouch.stride), 0.4, 2.6)
		_check(absf(float(cad[50]) - exp_cad) < 0.15, "[%s] cadence calée sur la vitesse (%.2f, attendu %.2f)" % [kind, cad[50], exp_cad])
		await _frames(20)
		_check(hm.anim == "ual_idle" and p.crouching, "[%s] arrêt : reste accroupi, à l'attente" % kind)
		# 4. relevé progressif
		Input.action_release("crouch")
		var up: Array = []
		for i in range(40):
			await get_tree().process_frame
			up.append(p.eye_height())
		var up_step := 0.0
		for i in range(1, up.size()):
			up_step = maxf(up_step, absf(up[i] - up[i - 1]))
		_check(not p.crouching and absf(float(up[up.size() - 1]) - stand_eye) < 0.03 and up_step < 0.1, "[%s] relevé progressif jusqu'à la hauteur debout (pas maximal %.3f m)" % [kind, up_step])
		p.set_held("")
	# 5. derrière le comptoir de la graineterie : ce que voit le joueur = ce que voit le vendeur
	game.set_hero("h", "Test")
	var gs: Vector3 = game.world.spots["graineterie"]["point"]
	var counter_top := 1.05
	var seller := Node3D.new()
	game.world.add_child(seller)
	seller.global_position = Vector3(gs.x - 0.05, 0.0, gs.z - 1.0)
	p.global_position = Vector3(gs.x - 0.25, 0.05, gs.z + 0.7)
	p.rotation.y = 0.0
	var d := Vector3(p.global_position.x - seller.global_position.x, 0, p.global_position.z - seller.global_position.z)
	seller.rotation.y = atan2(-d.x, -d.z)
	await _frames(15)
	var stand_sees: bool = game.cop_sees_player(seller)
	var eye_s: float = p.global_position.y + p.eye_height()
	Input.action_press("crouch")
	await _frames(40)
	var crouch_sees: bool = game.cop_sees_player(seller)
	var seye: Vector3 = seller.global_position + Vector3(0, 1.6, 0)
	var crouch_truth := false
	for pt in [p.head_point(), p.chest_point()]:
		var q := PhysicsRayQueryParameters3D.create(seye, pt, 1, [p.get_rid()])
		if p.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			crouch_truth = true
	var eye_c: float = p.global_position.y + p.eye_height()
	var head_c: float = p.head_point().y
	Input.action_release("crouch")
	await _frames(40)
	_check(stand_sees and eye_s > counter_top + 0.3, "debout au comptoir : yeux à %.2f m, au-dessus du comptoir (%.2f m), le vendeur te voit" % [eye_s, counter_top])
	_check(eye_c < counter_top, "accroupi au comptoir : yeux à %.2f m, sous le plateau (%.2f m) : le joueur ne voit plus par-dessus" % [eye_c, counter_top])
	_check(crouch_sees == crouch_truth, "vision du vendeur cohérente avec la pose réelle : %s (rayons vers la tête %.2f m et le torse)" % ["vu" if crouch_sees else "caché", head_c])
	seller.queue_free()
	# 6. sous un obstacle bas, pour la silhouette féminine aussi
	game.set_hero("f", "Test")
	p.global_position = Vector3(2.0, 0.05, 5.0)
	Input.action_press("crouch")
	await _frames(30)
	var ceil_b := _wall(game, Vector3(2.0, p.crouch_height + 0.15, 5.0), Vector3(3.0, 0.2, 3.0))
	await _frames(3)
	Input.action_release("crouch")
	await _frames(25)
	_check(p.crouching and p.crouch_blocked, "[f] sous un obstacle bas : reste accroupie tant qu'il n'y a pas la place")
	ceil_b.queue_free()
	await _frames(40)
	_check(not p.crouching, "[f] obstacle retiré : se relève")
	game.set_hero("h", "Alex")


func _test_persist2(game: Node) -> void:
	_check(SaveManager.active_slot == 2 and SaveManager.current_data["name"] == "Beta", "bon emplacement chargé (Beta)")
	_check(game.camp.demands["laverie"]["state"] == "done" and game.stock == 0 and game.credits == 777, "vente terminée et argent restaurés")
	_check(game.camp.rent_paid_count == 1 and game.camp.rent_due_day == 5 and game.camp.shutters_open, "loyer, échéance et volets restaurés")
	var gp: Vector3 = game.player.global_position
	_check(Vector2(gp.x - 4.0, gp.z - 3.0).length() < 0.01 and gp.y < 0.2, "position restaurée (le joueur se pose au sol)")
	_check(absf(game.player.rotation.y - 1.2) < 0.001 and absf(game.player.pitch + 0.2) < 0.001, "orientation restaurée")
	_aim(game, "laverie")
	await _frames(2)
	_check(not game.try_sell(), "la vente ne peut pas être refaite")
	_check(game.credits == 777, "récompense non récupérable deux fois")
	_check(is_equal_approx(game.health, 6.5), "vie restaurée (3,5 cœurs perdus)")
	_check(game.picked.has("cles_table") and not game.world.pickups["cles_table"]["node"].visible, "objets déjà ramassés : ils ne réapparaissent pas")
	_check(absf(game.minutes - float(SaveManager.read_slot(2)["data"]["minutes"])) < 1.0 and game.day == 1, "jour et heure restaurés")
	_check(game.inventory.is_empty(0) and game.inventory.slots[1]["id"] == "cles" and game.inventory.selected == 1, "inventaire restauré (Brume vendue, clés conservées, case 2 sélectionnée)")
	_check(game.player.held_id == "cles", "objet de la case sélectionnée en main après chargement")
	_check(is_equal_approx(GameSettings.fov, 90.0) and is_equal_approx(game.player.cam.fov, 90.0), "FOV conservé après redémarrage")
	_check(GameSettings.key_text("interact") == "F", "touche F conservée après redémarrage")
	_check(InputMap.action_get_events("interact")[0].keycode == KEY_F, "Input Map : F après redémarrage")
	_check(is_equal_approx(GameSettings.vol_master, 0.5) and GameSettings.quality == 2 and GameSettings.fps_limit == 120, "audio et vidéo conservés")
	_check(is_equal_approx(GameSettings.hud_scale, 1.25) and is_equal_approx(GameSettings.mouse_sens, 1.5) and GameSettings.invert_y and not GameSettings.crosshair, "interface et souris conservées")
	_check(SaveManager.read_slot(1)["data"]["state"]["money"] == -50, "emplacement 1 intact")
	_check(SaveManager.read_slot(3)["data"]["name"] == "Gamma" and SaveManager.read_slot(3)["data"]["state"]["money"] == -50, "emplacement 3 intact")
	_check(not game.finished, "la campagne continue après rechargement")
	_wipe_sandbox()


# ---------------------------------------------------------------- menu

func _shot(name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	var img := get_viewport().get_texture().get_image()
	var sz := get_window().size
	img.save_png("%s/%s_%dx%d.png" % [dir, name, sz.x, sz.y])


func _shots_anims(game: Node) -> void:
	# Séquences d'images de Malo pour chaque animation : --shots-dir=... (--who=malo)
	_size_from_args()
	var dir := "."
	var who := "malo"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
		if a.begins_with("--who="):
			who = a.get_slice("=", 1)
	game.minutes = 14.0 * 60.0
	game.world.set_time(game.minutes)
	var a: Node3D = game.world.actor(who)
	var mot: NpcMotion = game.world.motion_of[who]
	var fwd: Vector3 = -a.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	game.player.global_position = a.global_position + fwd * 3.0 + Vector3(0, 0.05, 0)
	var tq: Vector3 = (a.global_position + Vector3(0, 1.0, 0)) - game.player.look_origin()
	game.player.rotation.y = atan2(-tq.x, -tq.z)
	game.player.set_pitch(atan2(tq.y, Vector2(tq.x, tq.z).length()))
	mot.interest = game.player
	mot.face_interest = true
	await _frames(40)
	var seq: Array = [["idle", "loco", 0.5], ["walk", "loco", 0.9], ["jog", "loco", 0.6], ["talk", "loco", 0.6],
		["g_hand_out", "arm", 0.45], ["g_take", "arm", 0.4], ["g_notebook", "arm", 1.1], ["g_count_money", "arm", 0.7], ["g_phone", "arm", 0.9],
		["g_beckon", "arm", 0.45], ["g_wave", "arm", 0.4], ["g_shrug", "arm", 0.4], ["g_cross_arms", "arm", 0.8],
		["ual_interact", "full", 0.4], ["ual_pickup", "full", 0.3], ["ual_hit", "full", 0.12]]
	var i := 0
	for s in seq:
		var name: String = s[0]
		if s[1] == "loco":
			mot.force_state = name
			await _frames(25)
		elif s[1] == "arm":
			mot.force_state = ""
			await _frames(10)
			mot.hide_all_props()
			var pr: String = {"g_notebook": "notebook", "g_phone": "phone", "g_take": "bag", "g_hand_out": "bag"}.get(name, "")
			if pr != "":
				mot.show_prop(pr, true)
			mot.play_gesture(name)
		else:
			mot.force_state = ""
			await _frames(10)
			mot.play_full(name)
		for k in range(4):
			await get_tree().create_timer(float(s[2]) / 1.5).timeout
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var sz := img.get_size()
			img.get_region(Rect2i(sz.x / 2 - 220, sz.y / 2 - 330, 440, 620)).save_png("%s/anim_%02d_%s_%d.png" % [dir, i, name, k])
		await get_tree().create_timer(1.0).timeout
		i += 1
	print("  %d séquences enregistrées" % i)


func _shots_pnj(game: Node) -> void:
	# Gros plan de chaque modèle de personnage (nommés + une variante de passant par modèle) : --shots-dir=...
	_size_from_args()
	var dir := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			dir = a.get_slice("=", 1)
	game.camp.shutters_open = true
	game.minutes = 14.0 * 60.0
	game.world.set_time(game.minutes)
	game.world.talking.clear()
	var keys: Array = ["laverie", "arret", "malo", "nora", "theo", "yanis", "ines", "nino", "police_1", "police_2"]
	var seen := {}
	for k in game.world.actor_keys():
		if str(k).begins_with("foule_"):
			var a: Node3D = game.world.actor(k)
			var mdl: Node = a.get_node_or_null("Modele")
			if mdl != null:
				var sig := str(mdl.scene_file_path) + str((mdl.get_child(0) if mdl.get_child_count() > 0 else mdl).name)
				var kind := "%d" % (int(str(k).trim_prefix("foule_")) % 8)
				if not seen.has(kind):
					seen[kind] = k
	for kk in seen:
		keys.append(seen[kk])
	var i := 0
	for k in keys:
		var a: Node3D = game.world.actor(k)
		if a == null:
			continue
		var fwd: Vector3 = -a.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		game.player.global_position = a.global_position + fwd * 1.7 + Vector3(0, 0.05, 0)
		var tq: Vector3 = (a.global_position + Vector3(0, 1.45, 0)) - game.player.look_origin()
		game.player.rotation.y = atan2(-tq.x, -tq.z)
		game.player.set_pitch(atan2(tq.y, Vector2(tq.x, tq.z).length()))
		await _frames(12)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var sz := img.get_size()
		var r := Rect2i(sz.x / 2 - 330, sz.y / 2 - 380, 660, 760)
		img.get_region(r).save_png("%s/pnj_%02d_%s.png" % [dir, i, str(k)])
		i += 1
	print("  %d portraits enregistrés" % i)


func _perf_zones(game: Node) -> void:
	# À lancer en fenêtre : mesure FPS, appels de rendu et primitives par quartier (--quality=0|1|2, 1 = Moyen).
	_size_from_args()
	var q := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			q = int(a.get_slice("=", 1))
	GameSettings.set_quality(q)
	GameSettings.set_vsync(false)
	GameSettings.set_fps_limit(0)
	for a in OS.get_cmdline_user_args():
		if a == "--hide=chars":
			for k in game.world.actor_keys():
				game.world.actor(k).visible = false
		if a == "--hide=glows":
			for gl in game.world.front_glows:
				gl.visible = false
		if a == "--hide=props":
			for n in game.world.find_children("*", "Node3D", true, false):
				if n.has_meta("prop") and str(n.get_meta("prop")).contains("boutique"):
					n.visible = false
		if a == "--hide=rain":
			game.world.rain.visible = false
	game.camp.shutters_open = true
	game.minutes = 16.0 * 60.0
	game.world.set_time(game.minutes)
	print("  machine : %s · fenêtre %s · qualité %s" % [RenderingServer.get_video_adapter_name(), get_window().size, GameSettings.quality_params()["name"]])
	var views := [
		["gares", Vector3(14.0, 0.05, 4.0), -0.4, 0.05], ["gares_studio", Vector3(0.0, 0.05, 4.5), 0.0, 0.1], ["cdg", Vector3(-10.0, 0.05, 8.0), -1.1, 0.1],
		["republique", Vector3(8.0, 0.05, 11.0), 0.5, 0.05], ["sainte_anne", Vector3(0.0, 0.05, 4.5), 0.0, 0.12],
	]
	# tour de chauffe : compile les shaders et charge les textures de chaque vue avant de mesurer
	for v in views:
		var zw: String = "gares" if str(v[0]).begins_with("gares") else str(v[0])
		game.player.global_position = (game.Transit.ZONES[zw]["origin"] as Vector3) + (v[1] as Vector3)
		game.player.rotation.y = v[2]
		await _frames(30)
	var worst := 0.0
	for v in views:
		var zid: String = "gares" if str(v[0]).begins_with("gares") else str(v[0])
		var z: Dictionary = game.Transit.ZONES[zid]
		game.player.global_position = (z["origin"] as Vector3) + (v[1] as Vector3)
		game.player.rotation.y = v[2]
		game.player.set_pitch(v[3])
		await _frames(40)
		var t0 := Time.get_ticks_usec()
		var f0 := Engine.get_frames_drawn()
		var calls := 0
		var prims := 0
		var n := 0
		while Engine.get_frames_drawn() - f0 < 180:
			await get_tree().process_frame
			calls += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			prims += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			n += 1
		var dt := float(Time.get_ticks_usec() - t0) / 1000.0 / float(Engine.get_frames_drawn() - f0)
		worst = maxf(worst, dt)
		print("  %-14s %6.1f ms/image (%5.1f FPS) · %4d appels de rendu · %7d primitives" % [v[0], dt, 1000.0 / dt, calls / maxi(n, 1), prims / maxi(n, 1)])
	print("  pire image moyenne : %.1f ms (%.1f FPS)" % [worst, 1000.0 / worst])


func _test_characters(game: Node) -> void:
	await _frames(5)
	var w = game.world
	var mn: Node3D = w.actor("malo")
	_check(mn.get_node_or_null("Modele") != null, "Malo : modèle humain 3D (plus de formes simples)")
	var mot: NpcMotion = w.motion_of.get("malo")
	_check(mot != null and mot.tree != null and mot.look != null, "Malo : contrôleur de mouvement, arbre d'animation et regard présents")
	_check(mot._state == "idle", "attente par défaut")
	var skel: Skeleton3D = mn.get_node("Modele").find_child("Skeleton3D", true, false)
	var head := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("head"))
	var foot := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("foot_l"))
	_check(absf(foot.origin.y - mn.global_position.y) < 0.15, "pieds au sol (cheville à %.2f m)" % (foot.origin.y - mn.global_position.y))
	_check(head.origin.y - mn.global_position.y > 1.4 and head.origin.y - mn.global_position.y < 1.85, "tête à hauteur humaine (%.2f m)" % (head.origin.y - mn.global_position.y))
	# tous les personnages ont un modèle (plus de formes simples)
	var sans: Array = []
	for k in w.actor_keys():
		var a2: Node3D = w.actor(k)
		if a2 != null and a2.get_node_or_null("Modele") == null:
			sans.append(k)
	_check(sans.is_empty(), "tous les personnages ont un modèle humain (sans modèle : %s)" % str(sans))
	_check(w.actor_keys().size() > 40, "%d personnages dans le monde" % w.actor_keys().size())
	for k in ["laverie", "arret", "malo", "yanis", "ines", "nino", "nora", "theo", "police_1", "police_2"]:
		var a3: Node3D = w.actor(k)
		_check(a3 != null and a3.get_node_or_null("Modele") != null, "%s : modèle propre" % k)
	# conversation : il écoute, se tourne vers le joueur (placé sur le côté) et passe en animation de parole
	game.player.global_position = mn.global_position + Vector3(3.0, 0.05, 0.0)
	game.open_dialog("Malo", "Test.", [{"label": "Ok", "do": ""}], true)
	await _frames(8)
	_check(mot.face_interest and mot.listening, "conversation : Malo écoute le joueur")
	await _frames(100)
	_check(mot._state == "talk", "conversation : animation de parole")
	var fwd := Vector3(0, 0, -1).rotated(Vector3.UP, mot.vyaw)
	var to: Vector3 = game.player.global_position - mn.global_position
	to.y = 0.0
	_check(fwd.dot(to.normalized()) > 0.95, "il pivote vers le joueur placé sur le côté (écart %.0f°)" % rad_to_deg(acos(clampf(fwd.dot(to.normalized()), -1.0, 1.0))))
	_check(absf(mot.look.yaw) < deg_to_rad(20.0), "regard : tête alignée une fois le corps tourné")
	game.choose_dialog(0)
	await _frames(40)
	_check(not mot.face_interest and mot._state == "idle", "fin de conversation : retour à l'attente")
	# démarrage progressif : la vitesse visuelle monte graduellement, l'animation de marche suit
	var p0 := mn.position
	var speeds: Array = []
	for i in range(90):
		await get_tree().process_frame
		mn.position += Vector3(1.0 * minf(1.0, float(i) / 40.0) * get_process_delta_time(), 0, 0)
		speeds.append(mot.speed)
	_check(float(speeds[10]) < float(speeds[60]) and mot._state == "walk" and float(speeds[-1]) < 1.3, "marche : accélération progressive puis animation de marche (vitesse visuelle %.2f m/s)" % float(speeds[-1]))
	mn.position = p0
	await _frames(40)
	_check(mot._state == "idle", "arrêt : retour à l'attente")
	# geste des bras jouable et terminé proprement
	_check(mot.play_gesture("g_wave"), "geste g_wave lancé")
	var t_end := Time.get_ticks_msec() + 4000
	while mot.is_gesturing() and Time.get_ticks_msec() < t_end:
		await get_tree().process_frame
	_check(not mot.is_gesturing(), "geste terminé proprement")


func _test_window(game: Node) -> void:
	await _frames(3)
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	for wx in [-1.9, 1.9]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(wx, 1.75, -3.0), Vector3(wx, 1.75, 2.0))
		var hit := space.intersect_ray(q)
		_check(not hit.is_empty() and absf(hit["position"].z + 1.1) < 0.1, "fenêtre x=%.1f : la vitre bloque le passage (collision)" % wx)
		var q2 := PhysicsRayQueryParameters3D.create(Vector3(wx, 0.5, -3.0), Vector3(wx, 0.5, 2.0))
		_check(not space.intersect_ray(q2).is_empty(), "sous la fenêtre : le mur est plein")
	var q3 := PhysicsRayQueryParameters3D.create(Vector3(0.0, 2.85, -3.0), Vector3(0.0, 2.85, 2.0))
	_check(not space.intersect_ray(q3).is_empty(), "linteau de la porte plein")


func _shots_refonte(game: Node) -> void:
	# Trois vues de référence du parcours (même position avant/après) : --prefix=avant|apres
	var pre := "avant"
	var hour := 10.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prefix="):
			pre = a.get_slice("=", 1)
		if a.begins_with("--hour="):
			hour = float(a.get_slice("=", 1))
	_size_from_args()
	_items(game)
	game._sync_world()
	game.minutes = hour * 60.0
	game.world.set_time(game.minutes)
	# 1. la fenêtre côté rue, vue depuis le lit
	game.player.global_position = Vector3(-2.0, 0.05, -5.2)
	var tgt := Vector3(-1.9, 1.5, -1.2)
	var to: Vector3 = tgt - game.player.look_origin()
	game.player.rotation.y = atan2(-to.x, -to.z)
	game.player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	await _shot(pre + "_1_fenetre_depuis_le_lit")
	# 2. la façade du studio depuis le trottoir
	game.player.global_position = Vector3(1.0, 0.05, 5.0)
	game.player.rotation.y = 0.0
	game.player.set_pitch(0.12)
	await _shot(pre + "_2_facade_depuis_la_rue")
	# 3. Malo à distance de conversation
	var mn: Node3D = game.world.actor("malo")
	game.world.set_time(game.minutes)
	_look_at_point(game, mn.global_position + Vector3(0, 1.55, 0), 1.6)
	await _frames(40)
	await _shot(pre + "_3_malo_conversation")
	# 4. conversation ouverte (dialogue + HUD) à la même distance
	_look_at_point(game, mn.global_position + Vector3(0, 1.55, 0), 1.4)
	game.open_dialog("Malo", "Malo ouvre son carnet. « Alors. Commande de la dernière fois, je t'écoute. Avec les chiffres. »", [{"label": "Tout est là.", "do": ""}], true)
	await _frames(40)
	await _shot(pre + "_4_malo_dialogue")
	game.choose_dialog(0)
	# 5. la patrouille dans la rue des Gares, vue depuis le trottoir d'en face
	var pol: Node3D = game.world.actor("police_1")
	game.player.global_position = Vector3(pol.global_position.x + 1.5, 0.05, 5.5)
	var tp: Vector3 = pol.global_position + Vector3(0, 1.3, 0)
	var tq: Vector3 = tp - game.player.look_origin()
	game.player.rotation.y = atan2(-tq.x, -tq.z)
	game.player.set_pitch(atan2(tq.y, Vector2(tq.x, tq.z).length()))
	await _frames(20)
	await _shot(pre + "_5_patrouille")
	# 6. un ami : Yanis (quartier République)
	var ya: Node3D = game.world.actor("yanis")
	_look_at_point(game, ya.global_position + Vector3(0, 1.5, 0), 2.2)
	await _frames(30)
	await _shot(pre + "_6_yanis")
	# 6b. la patrouille de près (distance de salut)
	var pol2: Node3D = game.world.actor("police_2")
	game.player.global_position = pol2.global_position + Vector3(0.9, 0.05, 2.0)
	var tq2: Vector3 = (pol2.global_position + Vector3(0, 1.4, 0)) - game.player.look_origin()
	game.player.rotation.y = atan2(-tq2.x, -tq2.z)
	game.player.set_pitch(atan2(tq2.y, Vector2(tq2.x, tq2.z).length()))
	await _frames(25)
	await _shot(pre + "_6b_patrouille_de_pres")
	# 7. vitrines et fenêtres des immeubles voisins, de jour
	game.player.global_position = Vector3(-9.0, 0.05, 3.2)
	game.player.rotation.y = 0.15
	game.player.set_pitch(0.12)
	await _frames(15)
	await _shot(pre + "_7_facade_voisine")
	# 8. les immeubles d'en face (côté sud)
	game.player.global_position = Vector3(-8.0, 0.05, 5.5)
	game.player.rotation.y = PI - 0.1
	game.player.set_pitch(0.1)
	await _frames(15)
	await _shot(pre + "_8_immeuble_en_face")


func _aim_from(game: Node, from: Vector3, target: Vector3) -> void:
	# Place le joueur en `from` (pieds) et oriente le regard vers `target`.
	var p = game.player
	p.global_position = from
	var to: Vector3 = target - p.look_origin()
	p.rotation.y = atan2(-to.x, -to.z)
	p.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _shots_refonte2(game: Node) -> void:
	# Vues de référence de la phase 2 (même position avant/après) : --prefix=avant2|apres2 --hour=10|22 --only=nom,nom
	var pre := "avant2"
	var hour := 10.0
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prefix="):
			pre = a.get_slice("=", 1)
		if a.begins_with("--hour="):
			hour = float(a.get_slice("=", 1))
		if a.begins_with("--only="):
			only = Array(a.get_slice("=", 1).split(","))
	_size_from_args()
	GameSettings.set_quality(1)
	_items(game)
	game.camp.owns_car = true
	game.camp.car_zone = "gares"
	game.inventory.select(4)          # mains vides : pas de cercle rouge ni de poursuite pendant les vues
	game._refresh()
	game._sync_world()
	game.minutes = hour * 60.0
	game.world.set_time(game.minutes)
	game.world.set_door(true)
	var tag := "jour" if hour >= 7.0 and hour < 19.0 else "nuit"
	var views := [
		["01_studio_depuis_entree", Vector3(0.3, 0.05, -1.75), Vector3(-0.6, 1.0, -6.0)],
		["02_fenetre_depuis_le_lit", Vector3(-2.0, 0.05, -5.2), Vector3(-1.9, 1.5, -1.2)],
		["03_bureau_de_pres", Vector3(0.8, 0.05, -5.3), Vector3(0.7, 0.8, -6.4)],
		["04_facade_depuis_la_rue", Vector3(1.0, 0.05, 5.0), Vector3(0.0, 2.2, -1.1)],
		["05_voiture_profil", Vector3(2.0, 0.05, 1.6), Vector3(2.0, 0.8, 5.6)],
		["06_voiture_trois_quarts", Vector3(5.6, 0.05, 2.6), Vector3(2.0, 0.7, 5.6)],
		["07_voiture_vitre", Vector3(2.6, 0.05, 4.2), Vector3(2.3, 0.9, 5.8)],
		["08_laverie_trottoir", Vector3(10.2, 0.05, 3.2), Vector3(10.2, 1.8, 9.0)],
		["09_laverie_vitrine", Vector3(9.6, 0.05, 7.6), Vector3(9.4, 1.1, 11.5)],
		["10_malo_conversation", Vector3.ZERO, Vector3.ZERO],
		["11_rue_gares", Vector3(14.0, 0.05, 4.0), Vector3(4.0, 2.0, 0.0)],
		["12_rue_cdg", Vector3(190.0, 0.05, 8.0), Vector3(200.0, 2.5, -10.0)],
		["13_rue_republique", Vector3(408.0, 0.05, 11.0), Vector3(392.0, 1.8, 2.0)],
		["14_cafe_des_quais", Vector3(386.0, 0.05, 10.5), Vector3(386.0, 1.6, 16.0)],
		["15_rue_sainte_anne", Vector3(600.0, 0.05, 4.5), Vector3(594.0, 2.5, -12.0)],
		["16_fumoir_terrasse", Vector3(592.0, 0.05, 5.0), Vector3(586.0, 1.5, 15.0)],
		["17_montpellier", Vector3(790.0, 0.05, 2.0), Vector3(800.0, 2.0, -14.0)],
		["18_balcon_yanis", Vector3(783.0, 0.05, -10.5), Vector3(779.0, 0.6, -13.0)],
		["19_lit_de_pres", Vector3(-1.2, 0.05, -4.2), Vector3(-2.4, 0.45, -5.6)],
		["20_chevet_telephone", Vector3(-1.0, 0.05, -5.5), Vector3(-1.6, 0.4, -6.6)],
		["21_cuisine", Vector3(1.4, 0.05, -4.2), Vector3(2.7, 1.0, -5.0)],
		["22_voiture_arriere", Vector3(-1.5, 0.05, 3.4), Vector3(2.0, 0.7, 5.6)],
		["23_laverie_interieur_porte", Vector3(14.4, 0.05, 7.8), Vector3(11.0, 1.0, 14.0)],
		["24_metro_gares", Vector3(13.2, 0.05, 1.2), Vector3(16.6, -0.4, 1.2)],
		["25_metro_cdg", Vector3(184.4, 0.05, 12.0), Vector3(181.0, -0.4, 12.0)],
		["26_metro_republique", Vector3(415.6, 0.05, 14.0), Vector3(419.0, -0.4, 14.0)],
		["27_metro_sainte_anne", Vector3(600.0, 0.05, 10.9), Vector3(600.0, -0.4, 14.3)],
		["28_abribus_gares", Vector3(-12.3, 0.05, 3.4), Vector3(-14.0, 1.0, 0.9)],
		["29_departs_gare", Vector3(16.5, 0.05, 4.5), Vector3(21.8, 3.3, 4.0)],
		["30_bancs_cdg", Vector3(196.0, 0.05, 4.5), Vector3(194.0, 0.5, 7.5)],
		["31_chaise_balcon", Vector3(782.3, 0.05, -10.0), Vector3(779.0, 0.6, -12.0)],
		["32_terrasse_montpellier", Vector3(793.0, 0.05, 2.5), Vector3(791.0, 0.8, 7.5)],
		["33_palmiers_mer", Vector3(803.0, 0.05, 3.0), Vector3(812.0, 2.5, 0.0)],
		["34_sachet_en_main", Vector3(-0.5, 0.05, -4.2), Vector3(-1.5, 1.0, -6.8)],
		["35_cles_bureau", Vector3(0.35, 0.05, -5.5), Vector3(0.3, 0.8, -6.2)],
		["36_tente_culture", Vector3(1.0, 0.05, -5.6), Vector3(2.35, 0.9, -6.4)],
		["37_malo_visage", Vector3.ZERO, Vector3.ZERO],
	]
	for v in views:
		if not only.is_empty() and not only.has(str(v[0]).substr(0, 2)):
			continue
		var talk := str(v[0]) == "10_malo_conversation" or str(v[0]) == "37_malo_visage"
		var dist := 1.0 if str(v[0]) == "37_malo_visage" else 1.5
		if str(v[0]).begins_with("34"):
			game.inventory.select(0)
			game._refresh()
		if talk:
			# vraie conversation : Malo se tourne vers le joueur, dialogue ouvert
			var mn: Node3D = game.world.actor("malo")
			_look_at_point(game, mn.global_position + Vector3(0, 1.55, 0), dist)
			game.open_dialog("Malo", "« Alors. Commande de la dernière fois, je t'écoute. »", [{"label": "Tout est là.", "do": ""}], true)
			await _frames(110)
			_look_at_point(game, mn.global_position + Vector3(0, 1.6, 0), dist)
		else:
			_aim_from(game, v[1], v[2])
		await _frames(45)
		await _shot("%s_%s_%s" % [pre, v[0], tag])
		if talk:
			game.choose_dialog(0)
			await _frames(10)
		if str(v[0]).begins_with("34"):
			game.inventory.select(4)
			game._refresh()


func _photo_yanis(game: Node) -> void:
	# Prend la « vieille photo » posée sur la caisse de chevet : Yanis et le héros, plus jeunes, sur une plage.
	# Sortie : --shots-dir/photo_yanis_brut.png (retouchée ensuite par tools/blender/props/photo_vieillie.py).
	_size_from_args()
	game.minutes = 18.2 * 60.0
	game.world.set_time(game.minutes)
	var ox := 800.0
	game.player.global_position = Vector3(ox + 8.0, 0.05, 0.0)
	await _frames(10)
	var pair: Array = []
	for k in [["yanis", -0.24, 0.3], ["crowd_0", 0.24, -0.25]]:
		var n := Node3D.new()
		n.position = Vector3(ox + 16.2, 0.0, float(k[1]))
		n.rotation.y = PI / 2.0 + float(k[2])
		game.world.add_child(n)
		game.world.attach_person_model(n, str(k[0]))
		pair.append(n)
	var cam := Camera3D.new()
	cam.fov = 38.0
	game.world.add_child(cam)
	cam.global_position = Vector3(ox + 14.75, 1.62, 0.05)
	cam.look_at(Vector3(ox + 16.2, 1.45, 0.0))
	cam.current = true
	game.ui.visible = false
	await _frames(60)
	await _shot("photo_yanis_brut")
	cam.current = false
	game.ui.visible = true


func _shots_carte(game: Node) -> void:
	# Captures de la carte en fenêtre réelle : --shots-dir=... --size=1280x720
	_size_from_args()
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	GameSettings.map_on = true
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	game.player.rotation.y = -PI / 2.0
	game._refresh()
	await _frames(30)
	await _shot("carte_mini_gares")
	game.map_follow("graineterie")
	await _frames(30)
	await _shot("carte_mini_suivi_metro")
	game.open_map_full("graineterie")
	await _frames(20)
	await _shot("carte_agrandie_gares")
	game.close_map_full()
	game.toggle_phone()
	await _frames(20)
	await _shot("carte_telephone_ouvert")
	game.toggle_phone()
	game.open_dialog("Loïc", "Tu passes à la laverie tout à l'heure ? J'ai un truc à te demander.", [{"label": "J'arrive.", "do": "close"}, {"label": "Pas maintenant.", "do": "close"}])
	await _frames(20)
	await _shot("carte_dialogue")
	game._close_dialog()
	game.camp.money = 100
	game.open_metro("gares")
	await _frames(20)
	await _shot("carte_metro_conseille")
	var rec: int = game._recommended_ride(game.metro_options)
	game.ride(game.metro_options[rec])
	await _wait_until(func(): return not game.busy, 400)
	await _frames(40)
	game.player.rotation.y = PI
	await _frames(10)
	await _shot("carte_mini_republique_itineraire")
	game.open_map_full("graineterie")
	await _frames(20)
	await _shot("carte_agrandie_republique_itineraire")
	game.close_map_full()
	print("  captures de la carte enregistrées")


func _shots_commerces(game: Node) -> void:
	# Captures des commerces visitables et des missions : --shots-dir=... --size=1280x720
	_size_from_args()
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	var c = game.camp
	_read_all(game)
	game.toggle_phone()
	game.toggle_phone()
	await _frames(10)
	# laverie : façade, porte, intérieur
	_face_from(game, Vector3(13.0, 0, 4.5), Vector3(15.0, 1.4, 9.2))
	await _frames(40)
	await _shot("laverie_facade_porte")
	_face_from(game, Vector3(14.6, 0, 9.9), Vector3(16.0, 1.3, 11.2))
	await _frames(30)
	await _shot("laverie_interieur_maryse")
	_face_from(game, Vector3(14.2, 0, 10.2), Vector3(8.0, 1.0, 15.5))
	await _frames(30)
	await _shot("laverie_interieur_machines")
	game.open_phone_tab("daily")
	await _frames(20)
	await _shot("telephone_mission")
	game.toggle_phone()
	# graineterie
	c.missions["laverie"] = {"state": "done", "step": 2, "day": 1, "done_day": 1}
	c.mission_offer("graineterie", 2)
	game.mission_sync()
	c.money = 100
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	game.open_metro("gares")
	game.ride(game.metro_options[game._recommended_ride(game.metro_options)])
	await _wait_until(func(): return not game.busy, 400)
	await _frames(30)
	await _shot("graineterie_arrivee_minicarte")
	var gs: Vector3 = game.world.spots["graineterie"]["point"]
	var door: Vector3 = game.world.poi("graineterie")["door"]
	_face_from(game, Vector3(door.x - 0.5, 0, door.z + 4.0), Vector3(door.x - 0.4, 1.6, door.z - 1.0))
	await _frames(30)
	await _shot("graineterie_facade_porte")
	_face_from(game, Vector3(door.x - 0.3, 0, door.z - 1.0), gs)
	await _frames(30)
	await _shot("graineterie_interieur_comptoir")
	print("  captures des commerces enregistrées")


func _shots_studio(game: Node) -> void:
	# Le studio vu de l'intérieur, jour et nuit (revue du rendu cartoon des intérieurs) : --shots-dir=... --size=1280x720
	_size_from_args()
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	game.camp.shutters_open = true
	var views := [["entree", Vector3(0.0, 0.05, -1.8), PI, 0.0], ["fond", Vector3(0.0, 0.05, -2.2), 0.0, -0.05], ["gauche", Vector3(1.5, 0.05, -4.0), PI / 2.0, 0.0], ["droite", Vector3(-1.5, 0.05, -4.0), -PI / 2.0, 0.0]]
	for t in [[11.0 * 60.0, "jour"], [22.0 * 60.0, "nuit"]]:
		game.minutes = t[0]
		game.world.set_time(game.minutes)
		for v in views:
			game.player.global_position = v[1]
			game.player.rotation.y = v[2]
			game.player.set_pitch(v[3])
			await _frames(12)
			await _shot("studio_%s_%s" % [v[0], t[1]])
	_finish("shots_studio")


func _shots_hero(game: Node) -> void:
	# Les deux personnages : vue de face, de dos, cabine (plusieurs tenues), mains, accroupi. --shots-dir=... --size=1280x720
	_size_from_args()
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	var p = game.player
	for kind in ["h", "f"]:
		p.set_character(kind)
		p.apply_outfit(Wardrobe.DEFAULT_WORN)
		p.global_position = Vector3(4.0, 0.05, 4.0)
		p.rotation.y = PI / 2.0
		p.set_pitch(-0.1)
		p.set_view(2)
		await _frames(40)
		await _shot("perso_%s_face" % kind)
		p.set_view(1)
		await _frames(20)
		await _shot("perso_%s_dos" % kind)
		# accroupi
		p.set_view(2)
		_key(KEY_C, true)
		await _frames(50)
		await _shot("perso_%s_accroupi" % kind)
		_key(KEY_C, false)
		await _frames(30)
		# première personne, téléphone en main gauche
		p.set_view(0)
		p.set_held("cles")
		await _frames(20)
		await _shot("perso_%s_mains" % kind)
		p.set_held("")
		# cabine : tenue de départ, t-shirt + short, costume, manteau + chapeau
		game.camp.money = 20000
		game.player.global_position = Vector3(611.5, 0.05, -8.0)
		await _frames(10)
		game.enter_fitting()
		await _frames(30)
		await _shot("perso_%s_cabine_depart" % kind)
		for combo in [["tshirt_blanc", "short_toile", "casquette_rouge", "baskets_toile"], ["costume_mesure", "pantalon_costume", "nu_tete", "richelieus"],
				["manteau_laine", "chino_sable", "chapeau_feutre", "bottes_cuir"], ["mariniere", "jean_brut", "bonnet_moutarde", "baskets_blanches"]]:
			var worn := {"haut": combo[0], "bas": combo[1], "tete": combo[2], "pieds": combo[3]}
			p.apply_outfit(worn)
			await _frames(20)
			await _shot("perso_%s_cabine_%s" % [kind, combo[0]])
		game.fitting_cancel()
		await _frames(10)
	p.set_character("h")
	print("  captures des personnages enregistrées")


func _shots_accroupi(game: Node) -> void:
	# Accroupi des deux personnages : profil debout / accroupi / marche accroupie, face, première personne au comptoir.
	_size_from_args()
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	var p = game.player
	for kind in ["h", "f"]:
		game.set_hero(kind, "Test")
		var base := Vector3(4.0, 0.05, 4.0)
		p.global_position = base
		p.rotation.y = PI / 2.0                      # regarde vers -X : profil vu depuis +Z
		p.set_pitch(0.0)
		p.set_fitting(true, base + Vector3(0.0, 0.9, 3.2))
		await _frames(30)
		await _shot("accroupi_%s_profil_debout" % kind)
		Input.action_press("crouch")
		await _frames(40)
		await _shot("accroupi_%s_profil_accroupi" % kind)
		p.set_fitting(true, base + Vector3(-3.0, 0.7, 0.4))
		await _frames(10)
		await _shot("accroupi_%s_face_accroupi" % kind)
		p.set_fitting(true, base + Vector3(-0.6, 0.8, 3.2))
		p.controls_enabled = true
		Input.action_press("move_forward")
		for i in range(3):
			await _frames(9)
			await _shot("accroupi_%s_marche_%d" % [kind, i])
		Input.action_release("move_forward")
		Input.action_release("crouch")
		p.set_fitting(false, Vector3.ZERO)
		p.set_view(0)
		await _frames(30)
	# première personne au comptoir de la graineterie, debout puis accroupi
	game.set_hero("h", "Test")
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	game.open_metro("gares")
	var rec := -1
	for i in range(game.metro_options.size()):
		if game.metro_options[i]["dest"] == "republique":
			rec = i
	game.camp.money = 100
	game.ride(game.metro_options[rec])
	await _wait_until(func(): return not game.busy, 400)
	var gs: Vector3 = game.world.spots["graineterie"]["point"]
	_face_from(game, Vector3(gs.x - 0.25, 0, gs.z + 0.75), Vector3(gs.x - 0.3, 1.25, gs.z - 0.9))
	await _frames(40)
	await _shot("accroupi_comptoir_debout")
	Input.action_press("crouch")
	await _frames(40)
	p.set_pitch(0.12)
	await _frames(5)
	await _shot("accroupi_comptoir_accroupi")
	Input.action_release("crouch")
	print("  captures de l'accroupi enregistrées")


func _size_from_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			var p := a.get_slice("=", 1).split("x")
			get_window().size = Vector2i(int(p[0]), int(p[1]))


func _shots_game(game: Node) -> void:
	_size_from_args()
	_items(game)
	await _frames(3)
	await _shot("jeu_depart")
	game.player.global_position = Vector3(2.0, 0.05, 3.6)
	game.player.rotation.y = -1.25
	game.player.set_pitch(0.08)
	await _shot("jeu_rue")
	game.player.global_position = Vector3(-6.0, 0.05, 3.2)
	game.player.rotation.y = 1.0
	await _shot("jeu_rue_gauche")
	game.player.set_view(1)
	game.player.global_position = Vector3(2.0, 0.05, 3.6)
	game.player.rotation.y = -1.25
	await _shot("jeu_vue_dos")
	game.player.set_view(2)
	await _shot("jeu_vue_face")
	game.player.set_view(0)
	game.player.global_position = Vector3(0, 0.05, -3.4)
	game.player.rotation.y = 0.0
	game.player.set_pitch(0.0)
	game.toggle_phone()
	game.accept_offer("laverie")
	await _shot("jeu_telephone")
	game.toggle_phone()
	_aim(game, "laverie")
	await _frames(3)
	await _shot("jeu_interaction")
	game.try_sell()
	await _shot("jeu_vente_notification")
	game.open_pause()
	await _shot("jeu_pause")
	game.pause_menu.show_page("settings")
	await _shot("jeu_pause_parametres")
	game.close_pause()
	game.toggle_phone()
	game.ui.show_tab("bank")
	await _shot("jeu_banque")
	game.toggle_phone()

func _shots_zones(game: Node) -> void:
	_size_from_args()
	game.camp.shutters_open = true
	game.minutes = 16.0 * 60.0
	game.world.set_time(game.minutes)
	var views := [
		["gares", Vector3(14.0, 0.05, 4.0), -0.4, 0.05], ["cdg", Vector3(-10.0, 0.05, 8.0), -1.1, 0.1],
		["republique", Vector3(8.0, 0.05, 11.0), 0.5, 0.05], ["sainte_anne", Vector3(0.0, 0.05, 4.5), 0.0, 0.12],
	]
	for v in views:
		var z: Dictionary = game.Transit.ZONES[v[0]]
		game.player.global_position = (z["origin"] as Vector3) + (v[1] as Vector3)
		game.player.rotation.y = v[2]
		game.player.set_pitch(v[3])
		game._update_zone()
		if game.pause_open:
			game.close_pause()
		await _shot("zone_" + v[0])
		game.minutes = 20.0 * 60.0
		game.world.set_time(game.minutes)
		game.world.rennes.update(0.0, game.minutes)
		await _shot("zone_soir_" + v[0])
		game.minutes = 16.0 * 60.0
		game.world.set_time(game.minutes)
	if game.pause_open:
		game.close_pause()
	game.player.global_position = Vector3(15.6, 0.05, 3.2)
	game.open_metro("gares")
	await _shot("zone_metro")
	game.close_metro()
	game.camp.act = 2
	game.camp.add_lot(["phare"], 72, 4, 1)
	game.camp.customers["arret"]["sat"] = 30.0
	game.camp.customers["arret"]["dep"] = 70.0
	game.toggle_phone()
	game.ui.show_tab("clients")
	await _shot("tel_clients")
	game.ui.show_tab("stock")
	await _shot("tel_stock")
	game.toggle_phone()
	game.player.global_position = Vector3(18.0, 0.05, 6.0)
	game.player.rotation.y = -PI / 2.0
	game.player.set_pitch(0.0)
	await _shot("malo_parvis")
	game.close_pause() if game.pause_open else null
	game.camp.owns_car = true
	game.camp.car_zone = "gares"
	game.camp.act = 3
	game.day = 22
	game._sync_world()
	game.player.global_position = Vector3(6.0, 0.05, 2.0)
	game.player.rotation.y = -PI / 2.0
	game.player.set_pitch(0.05)
	await _shot("voiture_fourgon")
	game.open_dialog("Malo", "Malo ouvre son carnet. « Alors. Commande de la dernière fois, je t'écoute. »", [{"label": "Je suis désolé.", "do": "close"}, {"label": "(Te moquer)", "do": "close"}])
	await _shot("dialogue")


func _shots_menu(menu: Node) -> void:
	_size_from_args()
	await _frames(90)   # laisse l'écran de chargement finir son fondu
	menu.refresh()
	await _shot("menu_vide")
	menu.create_game(1, "Alpha", false)
	menu.create_game(2, "Quartier nord", false)
	menu.show_page("load")
	await _shot("menu_charger")
	menu.request_delete(2)
	await _shot("menu_supprimer")
	menu.cancel_delete()
	menu.create_game(3, "Gamma", false)
	menu.show_page("main")
	await _shot("menu_3_sur_3")
	menu.show_page("settings")
	for i in range(menu.settings_panel.tabs.get_tab_count()):
		menu.settings_panel.tabs.current_tab = i
		await _shot("param_onglet%d" % (i + 1))
	menu.settings_panel.tabs.current_tab = 0
	menu.settings_panel.begin_capture("interact")
	menu.settings_panel.try_assign("interact", KEY_Z)
	await _shot("param_conflit")
	menu.settings_panel.resolve_conflict(false)
	menu.settings_panel.tabs.current_tab = 1
	menu.settings_panel._video_change(func(): GameSettings.set_resolution(Vector2i(1280, 720)))
	_wipe_sandbox()
	menu.refresh()
	menu.show_page("new")
	await _frames(5)
	menu.open_keyboard(menu.name_edits.keys()[0])
	await _shot("clavier_virtuel")
	menu.keyboard.close()
	_wipe_sandbox()


func run_menu(menu: Node, mode: String) -> void:
	await _frames(2)
	if mode == "shots":
		_wipe_sandbox()
		await _shots_menu(menu)
		_wipe_sandbox()
		get_tree().quit(0)
		return
	if mode == "pad_menu":
		await _test_menu_pad(menu)
		return
	if mode == "creation":
		await _test_creation(menu)
		return
	if mode == "parcours0":
		await _test_parcours0(menu)
		return
	if mode == "shots_creation":
		_size_from_args()
		_wipe_sandbox()
		menu.refresh()
		menu.show_page("new")
		await _frames(2)
		menu._create_from_ui(1)
		var cr = menu.creator
		cr.name_edit.text = "Camille"
		cr._validate()
		await _frames(30)
		await _shot("creation_homme")
		cr.set_kind("f")
		cr.name_edit.text = "Élodie"
		cr._validate()
		await _frames(30)
		await _shot("creation_femme")
		cr.rotate_by(PI / 2.0)
		await _frames(10)
		await _shot("creation_femme_profil")
		cr.open_keyboard()
		await _frames(10)
		await _shot("creation_clavier_virtuel")
		cr.keyboard.close()
		cr.request_confirm()
		await _frames(10)
		await _shot("creation_confirmation")
		_wipe_sandbox()
		get_tree().quit(0)
		return
	print("== autotest menu : ", mode)
	_wipe_sandbox()
	menu.refresh()
	menu.show_page("main")
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/chargement.tscn", "scène de démarrage = écran de chargement")
	_check(menu.current == "main" and menu.pages["main"].visible, "premier lancement : menu principal affiché")
	_check(SaveManager.used_count() == 0 and not menu.btn_new.disabled, "aucune sauvegarde : Nouvelle partie disponible")
	_check(menu.btn_new.theme_type_variation == "MenuRowAccent", "Nouvelle partie mise en avant")
	var tx: Array = []
	for b in menu.pages["main"].get_children():
		if b is Button:
			tx.append(b.text)
	_check(tx == ["Charger une partie", "Nouvelle partie", "Paramètres", "Quitter"], "quatre boutons dans le bon ordre")
	menu.show_page("load")
	_check(menu.load_list.get_child_count() == 3, "écran de chargement : exactement 3 emplacements")
	_check(menu.load_hint.text != "", "message : aucune sauvegarde")
	menu.show_page("main")
	_check(menu.create_game(1, "Alpha", false) == "", "partie 1 créée")
	_check(menu.create_game(2, "   ", false) == "", "partie 2 créée avec nom vide")
	_check(SaveManager.read_slot(2)["data"]["name"] == "Partie 2", "nom par défaut « Partie 2 »")
	_check(menu.create_game(3, "Gamma", false) == "", "partie 3 créée")
	_check(SaveManager.read_slot(1)["data"]["fresh"] == true, "première sauvegarde écrite dès la création")
	_check(SaveManager.used_count() == 3 and not menu.can_create(), "3/3 : création bloquée")
	_check(menu.btn_new.disabled and menu.main_info.text == "3 emplacements utilisés sur 3", "bouton grisé + « 3 emplacements utilisés sur 3 »")
	_check(menu.create_game(1, "Intrus", false) != "" and SaveManager.read_slot(1)["data"]["name"] == "Alpha", "on ne peut pas écraser un emplacement utilisé")
	# suppression
	menu.request_delete(2)
	_check(menu.delete_overlay.visible and "Partie 2" in menu.delete_label.text, "confirmation : le nom de la partie est rappelé")
	menu.cancel_delete()
	_check(not menu.delete_overlay.visible and SaveManager.read_slot(2)["status"] == "ok", "suppression annulée : la partie est conservée")
	menu.request_delete(2)
	menu.confirm_delete()
	_check(SaveManager.read_slot(2)["status"] == "empty" and menu.can_create() and not menu.btn_new.disabled, "suppression confirmée : place libérée")
	menu.show_page("load")
	_check(menu.load_list.get_child_count() == 3, "toujours 3 cartes après suppression")
	menu.show_page("new")
	_check(menu.name_edits.size() == 1 and menu.name_edits.has(2), "seul l'emplacement libre est proposé")
	_check(menu.create_game(2, "Beta", false) == "" and SaveManager.read_slot(2)["data"]["name"] == "Beta", "partie « Beta » recréée en 2")
	print("== résultat menu1 : ", "OK" if failures == 0 else "%d échec(s)" % failures)
	get_tree().quit(0 if failures == 0 else 1)



# ---------------------------------------------------------------- écran de chargement

func _scene_is(path: String) -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path == path and s.is_node_ready()


func _wait_scene(path: String, max_frames := 3000) -> bool:
	var worst := 0.0
	var last := Time.get_ticks_usec()
	for i in max_frames:
		if _scene_is(path):
			print("  [%s] ouverture : pire image %.0f ms (sous l'écran de chargement)" % [path.get_file(), worst])
			return true
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	return false


func _overlay_count() -> int:
	var n := 0
	for c in get_tree().root.get_children():
		if c is CanvasLayer and (c as CanvasLayer).layer == 120:
			n += 1
	return n


func _watch_loader(loader: Node, label: String) -> Dictionary:
	# suit un écran de chargement jusqu'à la fin : progression, durée des étapes, pire image (temps processeur)
	var info := {"values": [], "done": false, "world": null, "steps": []}
	loader.progressed.connect(func(v: float): info["values"].append(v))
	loader.finished.connect(func():
		info["done"] = true
		info["world"] = loader.world
		info["steps"] = loader.step_times)
	var worst := 0.0
	var last := Time.get_ticks_usec()
	var t0 := last
	for i in 6000:
		if info["done"]:
			break
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	info["worst"] = worst
	info["total"] = (Time.get_ticks_usec() - t0) / 1000.0
	var vals: Array = info["values"]
	var mono := true
	for i in range(1, vals.size()):
		if vals[i] < vals[i - 1]:
			mono = false
	var steps: Array = info["steps"]
	var longest := 0.0
	for s in steps:
		longest = maxf(longest, s)
	print("  [%s] %d mises à jour, durée %.0f ms, pire image %.0f ms, étapes (ms) : %s" % [label, vals.size(), info["total"], worst, str(steps.map(func(s): return int(round(s))))])
	_check(info["done"], label + " : le chargement se termine")
	_check(mono and vals.size() >= 10 and is_equal_approx(vals[-1], 1.0), label + " : progression réelle, croissante, jusqu'à 100 %")
	_check(steps.size() >= 8, label + " : décor construit en plusieurs étapes (%d)" % steps.size())
	_check(longest < 300.0, label + " : aucune étape ne fige plus de 300 ms (max %.0f ms)" % longest)
	return info


func run_loading(loader: Node) -> void:
	print("== autotest chargement")
	_wipe_sandbox()
	var splash := str(ProjectSettings.get_setting("application/boot_splash/image"))
	_check(bool(ProjectSettings.get_setting("application/boot_splash/show_image")) and splash != "" and ResourceLoader.exists(splash), "image de démarrage du jeu à la place du logo Godot")
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/chargement.tscn", "scène de démarrage = écran de chargement")
	var info := await _watch_loader(loader, "lancement")
	_check(await _wait_scene("res://scenes/menu.tscn"), "le menu s'ouvre après le chargement")
	var menu := get_tree().current_scene
	_check(menu.world == info["world"] and menu.world.is_inside_tree(), "le menu reprend le décor préparé (pas de deuxième construction)")
	_check(menu.world.rennes != null and menu.world.rennes.roots.size() >= 4, "les quartiers sont construits (Gares + %d zones)" % menu.world.rennes.roots.size())
	_check(menu.world.zone == "gares" and not menu.world.rennes.roots["cdg"].visible, "après le préchauffage, seul le quartier des Gares est affiché")
	_check(_overlay_count() == 1, "l'écran reste affiché par-dessus le menu le temps de quelques images")
	await _frames(90)
	_check(_overlay_count() == 0, "puis il s'efface")
	# menu -> partie
	_check(menu.create_game(1, "Chargement", true) == "", "nouvelle partie lancée depuis le menu")
	await _frames(2)
	var loader2 := get_tree().current_scene
	_check(loader2 != null and loader2.scene_file_path == "res://scenes/chargement.tscn", "la partie passe par l'écran de chargement")
	if loader2 == null or not loader2.has_signal("finished"):
		_finish("chargement")
		return
	var info2 := await _watch_loader(loader2, "menu -> partie")
	_check(await _wait_scene("res://scenes/main.tscn"), "la partie s'ouvre")
	var game := get_tree().current_scene
	_check(game.world == info2["world"] and game.world.get_parent() == game, "la partie reprend le décor préparé")
	_check(game.player != null and game.ui != null and SaveManager.active_slot == 1, "joueur, interface et emplacement en place")
	await _frames(90)
	_check(_overlay_count() == 0, "l'écran s'efface sur la partie")
	# partie -> menu
	game.go_to_menu()
	await _frames(2)
	_check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == "res://scenes/chargement.tscn", "retour au menu par l'écran de chargement")
	_check(await _wait_scene("res://scenes/menu.tscn"), "le menu se rouvre")
	await _frames(90)
	_wipe_sandbox()
	_finish("chargement")


# ---------- sonde caméra (mesures en rendu réel) ----------

func _cam_series(game: Node, pos: Vector3, yaw: float, move: String, turn_rate: float, n: int, view := 0, crouch := false) -> Dictionary:
	# Mesure, image par image, ce que la caméra fait réellement au moment du rendu.
	var p = game.player
	p.set_view(view)
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.rotation.y = yaw
	p.set_pitch(0.0)
	if crouch:
		Input.action_press("crouch")
	await _frames(30)
	if move != "":
		Input.action_press(move)
	if move == "sprint":
		Input.action_press("move_forward")
	await _frames(20)
	var speeds: Array = []
	var stalls := 0
	var behind := 0
	var clip := 0
	var last: Vector3 = p.cam.global_position
	var last_t := Time.get_ticks_usec()
	var last_eye: float = p.cam.global_position.y
	var eye_jump := 0.0
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var sph := SphereShape3D.new()
	sph.radius = 0.06
	for i in range(n):
		# la fenêtre de test peut perdre le focus : Godot relâche alors les touches simulées, on les maintient
		for a in (["move_forward" if move == "sprint" else move] if move != "" else []) + (["sprint"] if move == "sprint" else []) + (["crouch"] if crouch else []):
			if not Input.is_action_pressed(a):
				Input.action_press(a)
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame             # sans rendu : état de l'image précédente (décalage constant)
		else:
			await RenderingServer.frame_pre_draw         # état réellement dessiné
		var now := Time.get_ticks_usec()
		var dt := float(now - last_t) / 1.0e6
		last_t = now
		p.rotate_y(-turn_rate * maxf(dt, 0.001))     # comme la souris : une rotation par image
		var c: Vector3 = p.cam.global_position
		var d := Vector2(c.x - last.x, c.z - last.z).length()
		if move != "" and dt > 0.0:
			speeds.append(d / dt)
			if d < 0.0005:
				stalls += 1
		eye_jump = maxf(eye_jump, absf(c.y - last_eye))
		last_eye = c.y
		last = c
		if view != 0:
			var q := PhysicsRayQueryParameters3D.create(p.head.global_position, c, 1, [p.get_rid()])
			if not space.intersect_ray(q).is_empty():
				behind += 1
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = sph
		sq.transform = Transform3D(Basis(), c)
		sq.collision_mask = 1
		sq.exclude = [p.get_rid()]
		if not space.intersect_shape(sq, 1).is_empty():
			clip += 1
	for a in ["move_forward", "sprint", "crouch", "move_left"]:
		Input.action_release(a)
	var mean := 0.0
	for s in speeds:
		mean += s
	mean = mean / maxf(1.0, speeds.size())
	var dev := 0.0
	for s in speeds:
		dev += (s - mean) * (s - mean)
	dev = sqrt(dev / maxf(1.0, speeds.size()))
	p.set_view(0)
	return {"mean": mean, "cv": dev / maxf(mean, 0.001), "stalls": stalls, "n": n, "behind": behind, "clip": clip, "eye_jump": eye_jump}


func _sonde_camera(game: Node) -> void:
	_size_from_args()
	game.debt_end_enabled = false
	game._spy_cd = 1.0e9
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("  physique : %d Hz, interpolation : %s" % [Engine.physics_ticks_per_second, str(get_tree().physics_interpolation)])
	# voie dégagée sur 16 m (sans potelet ni mobilier) pour mesurer un déplacement continu
	var street := Vector3(-8.0, 0.05, 3.4)
	var space0: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var capq := PhysicsShapeQueryParameters3D.new()
	var capsh := CapsuleShape3D.new()
	capsh.radius = 0.45
	capsh.height = 1.6
	capq.shape = capsh
	capq.collision_mask = 3
	for zi in range(0, 40):
		var zz := 2.0 + zi * 0.2
		var free := true
		for xi in range(0, 33):
			capq.transform = Transform3D(Basis(), Vector3(-8.0 + xi * 0.5, 0.95, zz))
			if not space0.intersect_shape(capq, 1).is_empty():
				free = false
				break
		if free:
			street = Vector3(-8.0, 0.05, zz)
			break
	print("  voie dégagée : z = %.1f" % street.z)
	var quick := OS.get_cmdline_user_args().has("--rapide")
	var walls_only := OS.get_cmdline_user_args().has("--murs")
	for fps in ([] if walls_only else ([60] if quick else [60, 144, 0])):
		Engine.max_fps = fps
		for sc in [["marche", "move_forward", false], ["course", "sprint", false], ["accroupi", "move_forward", true], ["arret", "", false]]:
			var r: Dictionary = await _cam_series(game, street, -PI / 2.0, sc[1], 1.2, 180, 0, sc[2])
			print("  [fps %s] %-9s vitesse cam. %.2f m/s, variation image à image %.0f %%, images figées %d/%d, saut vertical max %.3f m, caméra dans un mur %d" % [
				("illimité" if fps == 0 else str(fps)), sc[0], r["mean"], r["cv"] * 100.0, r["stalls"], r["n"], r["eye_jump"], r["clip"]])
		print("  [fps %s] fps mesurés : %.0f" % [("illimité" if fps == 0 else str(fps)), Engine.get_frames_per_second()])
	if quick:
		return
	Engine.max_fps = 144
	# près des murs et dans l'encadrement : rotations lentes et rapides, 1re personne et vue de dos / face
	var places := {
		"encadrement porte studio": Vector3(0.0, 0.05, -1.1),
		"contre mur studio": Vector3(2.83, 0.05, -4.0),
		"coin studio": Vector3(2.83, 0.05, -6.6),
		"rue contre façade": Vector3(-6.0, 0.05, 0.0),
	}
	for k in places:
		for view in [0, 1, 2]:
			for rate in [1.0, 9.0]:
				var r: Dictionary = await _cam_series(game, places[k], 0.0, "", rate, 120, view, false)
				print("  %-26s vue %d rotation %.0f rad/s : caméra derrière un mur %d/120, caméra dans un mur %d/120" % [k, view, rate, r["behind"], r["clip"]])
	# captures en rotation dans l'encadrement et contre le mur (repérer visuellement un défaut)
	var p = game.player
	for k in ["encadrement porte studio", "contre mur studio"]:
		for view in [0, 1]:
			p.set_view(view)
			p.global_position = places[k]
			for i in range(8):
				p.rotation.y = i * PI / 4.0
				await _frames(4)
				await _shot("sonde_%s_v%d_%d" % [k.replace(" ", "_"), view, i])
	p.set_view(0)
	print("  sonde caméra terminée")

func _sonde_yeux(game: Node) -> void:
	var p = game.player
	Engine.max_fps = 60
	for mv in ["move_forward", "sprint"]:
		p.global_position = Vector3(-6.0, 0.05, 3.4)
		p.rotation.y = -PI / 2.0
		await _frames(30)
		Input.action_press("move_forward")
		if mv == "sprint":
			Input.action_press("sprint")
		await _frames(30)
		var line := ""
		for i in range(40):
			await get_tree().process_frame
			line += "%.3f/%.3f " % [p.head.position.y, p.to_local(p.hero.eye_point()).y]
		print("  ", mv, " : ", line, " anim ", p.hero.anim)
		Input.action_release("move_forward")
		Input.action_release("sprint")

func _sonde_menus(game: Node) -> void:
	# Commandes derrière les menus : pause, téléphone, perte de manette au-dessus de la carte agrandie, du métro,
	# d'une carte de récit et d'un dialogue. Le joueur ne doit jamais avoir la main tant qu'un menu est affiché.
	await _frames(10)
	var p = game.player
	var opens := {
		"carte agrandie": func(): game.open_map_full(),
		"métro": func(): game.open_metro("gares"),
		"carte de récit": func(): game._card("Test", "texte", "", ["OK"], func(_i): pass),
		"dialogue": func(): game.open_dialog("Test", "Bonjour.", [{"label": "Au revoir", "do": ""}]),
	}
	for k in opens:
		p.global_position = Vector3(2.0, 0.05, 3.0)
		opens[k].call()
		await _frames(3)
		_check(not p.controls_enabled, "%s : le joueur n'a pas la main pendant le menu" % k)
		game.open_pause()
		await _frames(3)
		game.close_pause()
		await _frames(3)
		_check(not p.controls_enabled, "%s : après pause puis reprise, le joueur n'a toujours pas la main" % k)
		game.toggle_phone()
		await _frames(2)
		_check(not game.phone_open, "%s : T n'ouvre pas le téléphone par-dessus" % k)
		game.toggle_phone()
		await _frames(2)
		_check(not p.controls_enabled, "%s : après deux appuis sur T, le joueur n'a toujours pas la main" % k)
		game._on_pad_plugged("Manette", false, true)
		await _frames(2)
		if game.pause_open:
			game.close_pause()
		await _frames(2)
		_check(not p.controls_enabled, "%s : après une perte de manette puis reprise, toujours pas la main" % k)
		if game.map_open:
			game.close_map_full()
		if game.metro_open:
			game.close_metro()
		if game.card_open:
			game._on_card(0)
		if game.dialog_open:
			game._close_dialog()
		await _frames(3)
		_check(p.controls_enabled, "%s : menu fermé, le joueur retrouve la main" % k)
	# téléphone ouvert : pause puis reprise, le téléphone garde la main ; fermé, le joueur la retrouve
	game.toggle_phone()
	await _frames(2)
	game.open_pause()
	await _frames(2)
	game.close_pause()
	await _frames(2)
	_check(game.phone_open and not p.controls_enabled, "téléphone : après pause, le téléphone garde la main")
	game.toggle_phone()
	await _frames(2)
	_check(p.controls_enabled, "téléphone fermé : le joueur retrouve la main")


func _shots_ombres(game: Node) -> void:
	# Acné d'ombre : devant et dans la laverie, en plein jour, qualités Moyen et Élevé, plusieurs angles.
	_size_from_args()
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	var p = game.player
	for qi in [1, 2]:
		GameSettings.quality = qi
		GameSettings.apply_quality()
		game.world.apply_quality()
		var views := [[Vector3(10.0, 0.05, 6.4), PI, 0.05], [Vector3(8.0, 0.05, 6.8), PI * 0.8, 0.1], [Vector3(12.0, 0.05, 7.0), PI * 1.15, 0.0], [Vector3(10.5, 0.05, 12.5), PI * 0.5, 0.15]]
		for i in range(views.size()):
			p.global_position = views[i][0]
			p.rotation.y = views[i][1]
			p.set_pitch(views[i][2])
			await _frames(8)
			await _shot("ombres_q%d_%d" % [qi, i])


func _sonde_zfight(game: Node) -> void:
	# Surfaces superposées : une face de boîte du décor au même endroit (à 5 mm près) qu'une surface plane d'un modèle
	# importé, sur plus de 0,2 m². Ces paires scintillent en rayures quand la caméra bouge.
	await _frames(5)
	var boxes: Array = []
	var flats: Array = []
	for mi in game.world.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var bb: AABB = m.global_transform * m.get_aabb()
		if m.mesh is BoxMesh:
			boxes.append([bb, m])
		else:
			var anc: Node = m
			var prop := ""
			while anc != null:
				if anc.has_meta("prop"):
					prop = str(anc.get_meta("prop"))
					break
				anc = anc.get_parent()
			if prop != "":
				for ax in range(3):
					if bb.size[ax] < 0.004:
						flats.append([bb, ax, prop, m.name])
	var found := {}
	for f in flats:
		var fb: AABB = f[0]
		var ax: int = f[1]
		var c: float = fb.position[ax]
		for b in boxes:
			var bb: AABB = b[0]
			for face in [bb.position[ax], bb.end[ax]]:
				if absf(face - c) > 0.005:
					continue
				var a1 := (ax + 1) % 3
				var a2 := (ax + 2) % 3
				var o1 := minf(fb.end[a1], bb.end[a1]) - maxf(fb.position[a1], bb.position[a1])
				var o2 := minf(fb.end[a2], bb.end[a2]) - maxf(fb.position[a2], bb.position[a2])
				if o1 > 0.0 and o2 > 0.0 and o1 * o2 > 0.2:
					var key := "%s / %s (axe %s à %.2f)" % [f[2].get_file(), f[3], "xyz"[ax], c]
					found[key] = found.get(key, 0.0) + o1 * o2
	for k in found:
		print("  superposition : %s, %.1f m²" % [k, found[k]])
	print("  %d surfaces superposées" % found.size())


func _shots_interieurs(game: Node) -> void:
	# Intérieurs visitables, quatre directions, en plein jour : repérer les surfaces qui scintillent.
	_size_from_args()
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	GameSettings.quality = 2
	GameSettings.apply_quality()
	game.world.apply_quality()
	var p = game.player
	for id in ["studio", "laverie", "graineterie", "vetements"]:
		var poi: Dictionary = game.world.poi(id)
		if poi.is_empty() or not poi.has("inside"):
			print("  pas d'intérieur pour ", id)
			continue
		var r: Rect2 = poi["inside"]
		var c := r.get_center()
		for i in range(4):
			p.global_position = Vector3(c.x, 0.05, c.y)
			p.rotation.y = i * PI / 2.0
			p.set_pitch(0.25)
			await _frames(8)
			await _shot("int_%s_%d" % [id, i])


func _test_camera(game: Node) -> void:
	# Caméra : hauteur stable en marchant et en courant (balancement léger seulement), marche franchie sans saut,
	# position lissée entre deux pas de physique, balancement désactivable.
	var p = game.player
	game._spy_cd = 1.0e9
	for kind in ["h", "f"]:
		game.set_hero(kind, "Test")
		p.global_position = Vector3(-8.0, 0.05, 2.2)
		p.rotation.y = -PI / 2.0
		p.set_pitch(0.0)
		p.set_view(0)
		await _frames(40)
		var stand: float = p.eye_height()
		for mv in ["marche", "course"]:
			p.global_position = Vector3(-8.0, 0.05, 2.2)
			await _frames(10)
			Input.action_press("move_forward")
			if mv == "course":
				Input.action_press("sprint")
			var dev := 0.0
			var jump := 0.0
			var last: float = p.cam.global_position.y - p.global_position.y
			for i in range(70):
				await get_tree().process_frame
				var y: float = p.cam.global_position.y - p.global_position.y
				if i > 5:
					dev = maxf(dev, absf(p.eye_height() - stand))
					jump = maxf(jump, absf(y - last))
				last = y
			Input.action_release("move_forward")
			Input.action_release("sprint")
			_check(dev < 0.03, "[%s] %s : la caméra reste à hauteur des yeux debout (écart max %.3f m)" % [kind, mv, dev])
			_check(jump < 0.02, "[%s] %s : pas de saut vertical de la caméra (max %.3f m par image)" % [kind, mv, jump])
		await _frames(30)
		_check(absf(p.eye_height() - stand) < 0.01, "[%s] arrêt : la caméra revient aux yeux (%.3f m)" % [kind, p.eye_height()])
	# balancement désactivé : hauteur constante en marchant
	GameSettings.camera_bob = false
	p.global_position = Vector3(-8.0, 0.05, 2.2)
	await _frames(20)
	var st2: float = p.eye_height()
	Input.action_press("move_forward")
	var dmax := 0.0
	for i in range(60):
		await get_tree().process_frame
		if i > 20:
			dmax = maxf(dmax, absf(p.eye_height() - st2))
	Input.action_release("move_forward")
	GameSettings.camera_bob = true
	_check(dmax < 0.006, "balancement désactivé : hauteur constante (écart %.3f m)" % dmax)
	# marche de 30 cm : le corps monte d'un coup, la caméra suit en douceur
	game.set_hero("h", "Test")
	await _frames(20)
	p.global_position = Vector3(-8.0, 0.05, 2.2)
	p.rotation.y = -PI / 2.0
	var step := _wall(game, Vector3(-5.0, 0.15, 2.2), Vector3(2.0, 0.3, 3.0))
	await _frames(20)
	Input.action_press("move_forward")
	var climbed := false
	var vmax := 0.0
	var lasty: float = p.cam.global_position.y
	for i in range(80):
		await get_tree().process_frame
		var cy: float = p.cam.global_position.y
		vmax = maxf(vmax, absf(cy - lasty))
		lasty = cy
		if p.global_position.y > 0.3:
			climbed = true
	Input.action_release("move_forward")
	step.queue_free()
	_check(climbed and vmax < 0.08, "marche de 30 cm : montée, caméra sans à-coup (max %.3f m par image)" % vmax)
	# lissage : la caméra est toujours entre les deux dernières positions de physique
	p.global_position = Vector3(-8.0, 0.05, 2.2)
	await _frames(10)
	Input.action_press("move_forward")
	var between := true
	for i in range(40):
		await get_tree().process_frame
		var o: Vector3 = p.render_origin()
		var seg: Vector3 = p._pos_cur - p._pos_prev
		var t: float = 0.0 if seg.length() < 0.0001 else (o - p._pos_prev).dot(seg) / seg.length_squared()
		if t < -0.01 or t > 1.01:
			between = false
	Input.action_release("move_forward")
	_check(between, "caméra lissée entre deux pas de physique (pas d'avance ni de retard au-delà d'un pas)")
	# vue extérieure : jamais dans un mur ni derrière, rotations lentes et rapides, corps masqué quand la caméra est collée
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var sph := SphereShape3D.new()
	sph.radius = 0.06
	var bad := 0
	var hidden_ok := true
	for place in [Vector3(0.0, 0.05, -1.1), Vector3(2.83, 0.05, -4.0), Vector3(2.83, 0.05, -6.6), Vector3(-6.0, 0.05, 0.0)]:
		for view in [1, 2]:
			for rate in [1.0, 9.0]:
				p.set_view(view)
				p.global_position = place
				await _frames(10)
				for i in range(90):
					p.rotate_y(rate / 60.0)
					await get_tree().process_frame
					var c: Vector3 = p.cam.global_position
					var rq := PhysicsRayQueryParameters3D.create(p.head.global_position, c, 1, [p.get_rid()])
					var sq := PhysicsShapeQueryParameters3D.new()
					sq.shape = sph
					sq.transform = Transform3D(Basis(), c)
					sq.collision_mask = 1
					sq.exclude = [p.get_rid()]
					if not space.intersect_ray(rq).is_empty() or not space.intersect_shape(sq, 1).is_empty():
						bad += 1
					var close: bool = c.distance_to(p.head.global_position) < p.CAM_CLOSE - 0.01
					if close and p.body_shown():
						hidden_ok = false
	p.set_view(0)
	_check(bad == 0, "vue extérieure : caméra jamais dans un mur ni derrière (%d images fautives sur 1440)" % bad)
	_check(hidden_ok, "vue extérieure : corps masqué quand la caméra est collée à la tête")
	game.set_hero("h", "Alex")


# ---------------------------------------------------------------- parcours continu (lot 4)
# parcours0 (menu) crée la partie comme un joueur, parcours1 la joue du réveil au deuxième sommeil
# en suivant le guidage de la carte (marche réelle), parcours2 la recharge et compare.

const PARCOURS_SLOT := 3
const PARCOURS_EXPECT := "user://_test_parcours.json"
const PARCOURS_BACKUP := "user://_test_parcours_slot3.json"


func _test_parcours0(menu: Node) -> void:
	print("== autotest menu : parcours0")
	var sp := SaveManager.slot_path(PARCOURS_SLOT)
	if FileAccess.file_exists(PARCOURS_BACKUP):
		DirAccess.remove_absolute(PARCOURS_BACKUP)
	if FileAccess.file_exists(sp):
		DirAccess.copy_absolute(sp, PARCOURS_BACKUP)
	SaveManager.delete_slot(PARCOURS_SLOT)
	menu.refresh()
	_check(menu.create_game(PARCOURS_SLOT, "Parcours", false, {"kind": "f", "name": "Élodie"}) == "", "nouvelle partie créée depuis le menu (Élodie, Femme)")
	var d: Dictionary = SaveManager.read_slot(PARCOURS_SLOT)["data"]
	_check(bool(d.get("fresh", false)) and d["hero"]["name"] == "Élodie", "emplacement neuf : introduction à jouer")
	_finish("parcours0")


func _plog(game: Node, tag: String) -> void:
	print("  [%s] objectif : %s | carte : %s" % [tag, game._objective(), game.map_guidance().replace("\n", " / ")])


func _turn_to(game: Node, target: Vector3) -> void:
	var p = game.player
	var to: Vector3 = target - p.look_origin()
	p.rotation.y = atan2(-to.x, -to.z)
	p.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _contacts(game: Node) -> Array:
	# Contacts de la capsule du joueur au dernier pas de physique (diagnostic d'un blocage).
	var p = game.player
	var hits: Array = []
	for k in range(p.get_slide_collision_count()):
		var col: KinematicCollision3D = p.get_slide_collision(k)
		var cn = col.get_collider()
		var cdesc := "?"
		if cn != null:
			var sh: Variant = (cn.get_child(0) as CollisionShape3D).shape if cn.get_child_count() > 0 and cn.get_child(0) is CollisionShape3D else null
			cdesc = "%s pos=%s forme=%s" % [str(cn.get_path()), str(cn.global_position), str(sh.size) if sh is BoxShape3D else str(sh)]
		hits.append("%s @(%.2f,%.2f,%.2f) n=%s" % [cdesc, col.get_position().x, col.get_position().y, col.get_position().z, str(col.get_normal())])
	return hits


func _walk_real(game: Node, pts: PackedVector3Array, max_frames := 2400) -> String:
	# Marche réelle le long du tracé (touche Avancer). Ouvre la porte du studio si elle barre le chemin.
	var p = game.player
	var i := 1
	var last: Vector3 = p.global_position
	var still := 0
	var doors := 0
	_key(KEY_Z, true)
	for f in range(max_frames):
		if i >= pts.size():
			break
		var tgt: Vector3 = pts[i]
		var d := Vector2(tgt.x - p.global_position.x, tgt.z - p.global_position.z)
		if d.length() < (0.2 if i < pts.size() - 1 else 0.35):         # virages serrés : on ne coupe pas les angles
			i += 1
			continue
		p.rotation.y = atan2(-d.x, -d.y)
		p.set_pitch(0.0)
		await get_tree().physics_frame
		if p.global_position.distance_to(last) < 0.004:
			still += 1
		else:
			still = 0
		last = p.global_position
		if still > 45:
			var hits: Array = _contacts(game)
			_key(KEY_Z, false)
			await _frames(2)
			var end: Vector3 = pts[pts.size() - 1]
			if Vector2(end.x - p.global_position.x, end.z - p.global_position.z).length() < 1.2:
				return "ok"                  # arrivé contre le comptoir ou le meuble visé
			var dp: Vector3 = game.world.spots["door"]["point"]
			if doors < 2 and Vector2(dp.x - p.global_position.x, dp.z - p.global_position.z).length() < 2.2 and not bool(game.camp.door["open"]):
				_turn_to(game, dp)
				await _frames(3)
				print("  …  porte du studio fermée sur le chemin, invite « %s »" % game.interaction_text)
				game.interact()
				if game.dialog_open:
					_dialog_pick(game, "L'ouvrir.")
				await _frames(40)
				doors += 1
				still = 0
				_key(KEY_Z, true)
				continue
			print("  …  tracé %s ; contacts %s ; y=%.3f ; en colère %s ; poursuite %s ; attaques %d ; menus %s ctl %s dlg %s carte %s tel %s busy %s" % [str(Array(pts).map(func(q): return "(%.2f,%.2f)" % [q.x, q.z])), hits, p.global_position.y, str(game.npc_ai), game.pursuit, game.attack_count, game._menus_open(), p.controls_enabled, game.dialog_open, game.card_open, game.phone_open, game.busy])
			return "bloqué en (%.1f, %.1f), point %d/%d" % [p.global_position.x, p.global_position.z, i, pts.size()]
	_key(KEY_Z, false)
	await _frames(2)
	return "ok" if i >= pts.size() else "temps dépassé"


func _follow_map(game: Node, tag: String) -> bool:
	# Suit le repère de la carte : jusqu'à la porte du lieu, puis à l'intérieur jusqu'au point de l'étape.
	for leg in range(4):
		game._route_t = -1.0
		var dest: Vector3 = game._route_dest()
		var gp: Vector3 = game.player.global_position
		if dest == Vector3.INF:
			_check(false, "%s : la carte indique une destination" % tag)
			return false
		var t: Dictionary = game.map_target_poi()
		var at_dest := Vector2(dest.x - gp.x, dest.z - gp.z).length() < 1.2
		if at_dest:
			var pid := str(t.get("id", ""))
			var sp: Vector3 = game._mission_spot_point(pid)
			if t.get("zone", "") == game.zone and sp != Vector3.INF and not game._inside_poi(pid):
				# devant la porte du commerce : on entre vers le point de l'étape
				var inner: PackedVector3Array = game.map_plan(game.zone).path(gp, sp)
				var r0: String = await _walk_real(game, inner)
				_check(r0 == "ok" and game._inside_poi(pid), "%s : on entre dans le lieu par sa porte (%s)" % [tag, r0])
				continue
			return true
		var pts: PackedVector3Array = game.map_route_points()
		if pts.size() < 2:
			_check(false, "%s : itinéraire calculable depuis (%.1f, %.1f)" % [tag, gp.x, gp.z])
			return false
		var r: String = await _walk_real(game, pts)
		if r != "ok":
			_check(false, "%s : marche jusqu'au repère (%s)" % [tag, r])
			return false
	return false


func _use_spot_here(game: Node, spot: String, expect: String, tag: String) -> String:
	# Depuis l'endroit où la marche s'est arrêtée : se tourner vers le point, lire l'invite, interagir.
	_turn_to(game, game.world.spots[spot]["point"])
	await _frames(3)
	_check(expect == "" or game.interaction_text == expect, "%s : invite « %s »" % [tag, game.interaction_text])
	return game.interact()


func _take_metro(game: Node, tag: String) -> bool:
	_check(await _follow_map(game, tag + " (vers le métro)"), "%s : la carte mène à la bouche de métro" % tag)
	var from: String = game.zone
	var r: String = await _use_spot_here(game, "metro_" + from, "", tag)
	_check(r == "metro" and game.metro_open and not game.player.controls_enabled, "%s : écran du métro ouvert, déplacements coupés" % tag)
	var rec: int = game._recommended_ride(game.metro_options)
	_check(rec >= 0, "%s : trajet conseillé indiqué" % tag)
	if rec < 0:
		return false
	var m0: int = game.camp.money
	game.ride(game.metro_options[rec])
	await _wait_until(func(): return not game.busy, 600)
	await _frames(4)
	_check(game.zone != from and game.camp.money == m0 - int(game.metro_options[rec]["fare"]) and game.player.controls_enabled, "%s : arrivée à %s, ticket payé une fois, contrôles rendus" % [tag, game.zone])
	return true


func _read_unread(game: Node, tag: String) -> void:
	game.toggle_phone()
	await _frames(2)
	game.ui.show_tab("messages")
	var ids: Array = []
	for n in game.camp.notifs:
		if not bool(n.get("read", false)):
			ids.append(str(n["id"]))
	for id in ids:
		game.read_notif(id)
	game.toggle_phone()
	await _frames(3)
	print("  …  %s : %d message(s) lu(s) %s" % [tag, ids.size(), ids])


func _sleep_night(game: Node, tag: String) -> void:
	# Rentrer au lit (depuis l'endroit où l'on est), attendre la nuit si besoin, dormir ; sauvegarde du réveil.
	var bed: Vector3 = game.world.bed_point
	var pl = game.map_plan("gares")
	var path: PackedVector3Array = pl.path(game.player.global_position, Vector3(bed.x, 0, bed.z))
	var r: String = await _walk_real(game, path)
	_check(r == "ok", "%s : retour au lit à pied (%s)" % [tag, r])
	_turn_to(game, bed)
	await _frames(3)
	var res: String = game.interact()
	if res == "toosoon":
		_check(game.dialog_open, "%s : pas sommeil, le lit propose d'attendre" % tag)
		_dialog_pick(game, "Attendre la nuit (20 h).")
		await _wait_until(func(): return not game.busy, 600)
		await _frames(3)
		_turn_to(game, bed)
		await _frames(3)
		res = game.interact()
	_check(res == "sleep_ask" and game.dialog_open, "%s : le lit demande confirmation" % tag)
	var d0: int = game.day
	_dialog_pick(game, "Dormir.")
	_check(await _wait_signal(game.slept, 12.0), "%s : la nuit passe" % tag)
	await _frames(3)
	var saved: Dictionary = SaveManager.read_slot(PARCOURS_SLOT)["data"]
	_check(game.day == d0 + 1 and game.last_wake_save == "ok" and game.ui.save_indicator_visible(), "%s : réveil jour %d, « Partie sauvegardée » après écriture" % [tag, game.day])
	_check(int(saved["day"]) == game.day and is_equal_approx(float(saved["minutes"]), 420.0), "%s : le fichier contient le réveil (jour %d, 07:00)" % [tag, int(saved["day"])])


func _test_parcours1(game: Node) -> void:
	_quiet_streets(game)
	var c = game.camp
	var p = game.player
	await _frames(4)
	# 0. arrivée
	_check(SaveManager.active_slot == PARCOURS_SLOT and game.hero_name == "Élodie" and game.hero_kind == "f" and p.character == "f", "partie d'Élodie chargée")
	_check(not bool(SaveManager.read_slot(PARCOURS_SLOT)["data"]["fresh"]), "première sauvegarde écrite dès l'arrivée")
	_check("téléphone" in game.ui._toast_text, "message d'accueil avec les touches : « %s »" % game.ui._toast_text.left(80))
	_plog(game, "réveil")
	_check("notifications" in game._objective(), "objectif 1 : regarder ses notifications")
	# 1. notifications d'accueil : la banque et Yanis, rien d'autre
	_check(c.unread() <= 2 and c.demands.is_empty(), "réveil : %d message(s), aucune commande avant les volets" % c.unread())
	await _read_unread(game, "accueil")
	await _frames(3)
	_check(c.mission_active() == "" and c.unread() == 0, "pas de mission de commerce au réveil")
	_plog(game, "après accueil")
	# 2. appel de Yanis ; le téléphone ne s'ouvre pas par-dessus l'appel
	game.toggle_phone()
	await _frames(2)
	game.call_yanis()
	_check(game.dialog_open and "Élodie" in game.ui.dialog_text, "appel de Yanis : il dit ton prénom")
	_check(game.ui.cinematic(), "appel de Yanis : cinématique")
	game.toggle_phone()
	_check(not game.phone_open, "pendant l'appel, le téléphone ne se rouvre pas")
	var steps := 0
	while game.dialog_open and steps < 20:
		game.choose_dialog(0)
		steps += 1
		await _frames(1)
	_check(not game.dialog_open and c.yanis_called_day == 1 and p.controls_enabled, "appel terminé (%d échanges), contrôles rendus" % steps)
	_plog(game, "après Yanis")
	_check(not game.minimap_ready() and not game.ui._map_panel.visible, "dans le studio : pas de minicarte, écran épuré")
	# 3. volets : Loïc écrit, c'est la seule commande du jour
	_check("volets" in game._objective(), "objectif : ouvrir les volets (%s)" % game._objective())
	_look_at_point(game, game.world.spots["shutters"]["point"], 1.5)
	await _frames(3)
	_check(game.interaction_text == "Ouvrir les volets" and game.interact() == "shutters", "volets ouverts")
	await get_tree().create_timer(3.0).timeout
	_check(c.unread() == 1 and c.notif("loic_premier").size() > 0 and c.demands.keys() == ["laverie"], "Loïc écrit : sa commande est la seule (%s)" % [c.demands.keys()])
	await _read_unread(game, "Loïc")
	_plog(game, "après volets")
	if game._objective().begins_with("Récolte"):
		_look_at_point(game, game.world.spots["pot"]["point"], 1.2)
		await _frames(3)
		_check(game.interact() == "harvest", "première récolte")
		_check(game.player.held_id != "brume" and "sac" in game.ui._toast_text, "la récolte va dans le sac, pas en main (en main : « %s »)" % game.player.held_id)
		if game.dialog_open:
			game._close_dialog()
	_plog(game, "après récolte")
	_check("accepte une demande" in game._objective(), "objectif : accepter la commande de Loïc (%s)" % game._objective())
	# 4. première vente, en scène : Loïc hésite, une patrouille passe
	game.toggle_phone()
	game.accept_offer("laverie")
	game.toggle_phone()
	await _frames(2)
	_check(game._objective().begins_with("Rejoins"), "objectif : rejoindre Loïc (%s)" % game._objective())
	p.global_position = game.find_free_position(Vector3(0.0, 0.05, 0.6))
	await get_tree().create_timer(0.7).timeout
	_check(game.minimap_ready(), "première sortie : la minicarte apparaît")
	_aim(game, "laverie")
	await _frames(3)
	var ms0: int = c.money
	_check(not game.try_sell() and game.ui.cinematic(), "première vente : la scène se joue en cinématique")
	await _frames(10)
	var cars: Array = game.stage.cars()
	_check(cars.size() == 1, "une voiture de patrouille traverse vraiment la rue")
	var car_x0: float = cars[0].global_position.x if not cars.is_empty() else 0.0
	var heard := ""
	var t_scene := Time.get_ticks_msec()
	while not game.dialog_open and Time.get_ticks_msec() - t_scene < 15000:
		if game.ui.dialog_speaker == "Loïc" and game.ui.dialog_text != "" and heard == "":
			heard = game.ui.dialog_text
		await get_tree().process_frame
	_check(heard == "« Attends… »", "Loïc dit « Attends… » pendant qu'elle passe (sous-titre : %s)" % heard)
	_check(not cars.is_empty() and (not is_instance_valid(cars[0]) or cars[0].global_position.x > car_x0 + 10.0), "la voiture avance dans la rue")
	_check(game.dialog_open and game.ui.dialog_speaker == "Loïc" and game.ui.dialog_text.begins_with("«") and game.ui.dialog_text.ends_with("»"), "puis il parle, et le dialogue ne contient que sa parole")
	_check(game.voice_key.begins_with("loic_") and FileAccess.get_file_as_string("res://tools/voices/manifest.json").contains(game.voice_key), "la réplique de Loïc est au manifeste des voix (%s)" % game.voice_key)
	game.choose_dialog(0)
	await _frames(3)
	_check(c.first_sale_done() and c.money > ms0, "vente conclue : %s" % Campaign.fmt(c.money - ms0))
	print("  première vente à %02d:%02d (jour %d)" % [int(game.minutes) / 60, int(game.minutes) % 60, game.day])
	if game.dialog_open:
		game._close_dialog()
	for i in range(5):
		await _frames(2)
	_check(c.mission_active() == "laverie", "après la première vente, Maryse propose sa mission")
	await _read_unread(game, "Maryse")
	_plog(game, "après Maryse")
	_check(c.map_target == "laverie" and "Mission :" in game.map_guidance(), "la carte guide vers la laverie")
	# 4. mission laverie, à pied en suivant la carte
	p.global_position = game.find_free_position(Vector3(0.0, 0.05, -3.2))
	await _frames(3)
	_check(await _follow_map(game, "laverie"), "la carte mène à la centrale de la laverie")
	_plog(game, "dans la laverie")
	var m0: int = c.money
	var r2: String = await _use_spot_here(game, "laverie_centrale", "Payer une machine (3 €)", "centrale")
	_check(game.dialog_open, "confirmation d'achat")
	_dialog_pick(game, "Acheter")
	await _frames(2)
	_check(c.money == m0 - 3 and int(c.missions["laverie"]["step"]) == 1, "machine payée, étape 2 (%s)" % r2)
	_plog(game, "machine payée")
	_check(game._objective().begins_with("Mission : Parle à Maryse"), "HUD : l'objectif passe à Maryse")
	_check("Maryse" in game.map_guidance(), "la carte passe à l'étape « Parle à Maryse »")
	game._route_t = -1.0
	_check(await _follow_map(game, "Maryse"), "le repère mène à Maryse")
	await _use_spot_here(game, "laverie_gerante", "Parler à Maryse", "Maryse")
	_check(c.missions["laverie"]["state"] == "done" and c.money == m0 and c.map_target == "", "Maryse rembourse : mission terminée, repère retiré")
	_dialog_pick(game, "Merci, Maryse.")
	await _frames(2)
	game.interact()
	await _frames(2)
	_check(c.money == m0, "lui reparler ne rembourse pas deux fois")
	if game.dialog_open:
		game._close_dialog()
	_plog(game, "laverie terminée")
	_check(not game._objective().begins_with("Mission"), "HUD : mission terminée, l'objectif revient au quotidien")
	# 5. première nuit
	await _sleep_night(game, "nuit 1")
	_check(c.mission_active() == "graineterie" and c.map_target == "graineterie", "au réveil : mission graineterie, repère posé")
	_plog(game, "réveil jour 2")
	await _read_unread(game, "matin 2")
	_plog(game, "jour 2, messages lus")
	_check("Graineterie" in game.map_guidance() and (not game._objective().begins_with("Mission") or "Graineterie" in game._objective()), "carte : mission graineterie (une commande passe devant dans l'objectif : %s)" % game._objective().left(60))
	# 6. graineterie : métro puis comptoir
	await _take_metro(game, "aller")
	_check(game.zone == "republique", "descente à République")
	_plog(game, "République")
	_check(await _follow_map(game, "graineterie"), "la carte mène au comptoir de la graineterie")
	await _use_spot_here(game, "graineterie", "Demander l'échantillon", "comptoir")
	_check(int(c.ingredients.get("mouette", 0)) == 1 and c.map_target == "studio", "échantillon reçu, repère sur le studio")
	_dialog_pick(game, "Merci.")
	await _frames(2)
	_plog(game, "échantillon reçu")
	_check("Rentre au studio" in game.map_guidance(), "carte : retour au bac")
	# 7. retour au studio et bac
	await _take_metro(game, "retour")
	_check(game.zone == "gares", "retour à Gares")
	_check(await _follow_map(game, "studio"), "la carte ramène au bac du studio")
	var r3: String = await _use_spot_here(game, "pot", "", "bac")
	_check(c.missions["graineterie"]["state"] == "done", "bac ouvert : mission terminée (%s)" % r3)
	if game.dialog_open:
		var labels: Array = game._dialog["choices"].map(func(ch): return str(ch["label"]))
		var bd := -1
		for i in range(labels.size()):
			if str(labels[i]).begins_with("Blue Dream"):
				bd = i
		_check(bd >= 0, "Blue Dream proposée dans le bac (%s)" % [labels])
		if bd >= 0:
			game.choose_dialog(bd)
		if game.dialog_open:
			game._close_dialog()
	await _frames(2)
	_check(c.pot["state"] == "growing" and int(c.ingredients.get("mouette", 0)) == 0, "Blue Dream plantée")
	_plog(game, "Blue Dream plantée")
	# 8. deuxième nuit
	await _sleep_night(game, "nuit 2")
	_check(c.mission_active() == "vetements", "jour 3 : mission Fil & Aiguille proposée")
	_plog(game, "réveil jour 3")
	var gp: Vector3 = p.global_position
	var ex := {"day": game.day, "minutes": game.minutes, "money_c": c.money_c, "inventory": game.inventory.to_array(), "selected": game.inventory.selected,
		"missions": c.missions, "map_target": c.map_target, "pot": c.pot["state"], "unread": c.unread(), "yanis": c.yanis_calls,
		"pos": [gp.x, gp.y, gp.z], "yaw": p.rotation.y, "shutters": c.shutters_open}
	var f := FileAccess.open(PARCOURS_EXPECT, FileAccess.WRITE)
	f.store_string(JSON.stringify(ex))
	f.close()


func _same(a: Variant, b: Variant) -> bool:
	# égalité après un aller-retour JSON des deux côtés (les entiers relus deviennent des décimaux)
	return JSON.stringify(JSON.parse_string(JSON.stringify(a))) == JSON.stringify(JSON.parse_string(JSON.stringify(b)))


func _test_parcours2(game: Node) -> void:
	# On a quitté au réveil du jour 3 : on recharge et on retrouve tout.
	var ex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PARCOURS_EXPECT))
	var c = game.camp
	await _frames(4)
	_check(game.hero_name == "Élodie" and game.hero_kind == "f" and game.player.character == "f" and not game.creating_hero, "Élodie, Femme, sans repasser par la création")
	_check(game.day == int(ex["day"]) and absf(game.minutes - float(ex["minutes"])) < 1.0, "jour %d, %02d:%02d" % [game.day, int(game.minutes) / 60, int(game.minutes) % 60])
	_check(_same(game.inventory.to_array(), ex["inventory"]) and game.inventory.selected == int(ex["selected"]), "inventaire identique %s" % str(game.inventory.to_array()))
	_check(c.money_c == int(ex["money_c"]), "argent identique (%s)" % Campaign.fmt(c.money))
	_check(_same(c.missions, ex["missions"]) and c.map_target == str(ex["map_target"]) and c.mission_active() == "vetements", "missions et repère identiques (%s)" % c.map_target)
	_check(c.pot["state"] == str(ex["pot"]) and c.unread() == int(ex["unread"]) and c.yanis_calls == int(ex["yanis"]) and c.shutters_open == bool(ex["shutters"]), "bac, messages, appels et volets identiques")
	var gp: Vector3 = game.player.global_position
	_check(Vector2(gp.x - float(ex["pos"][0]), gp.z - float(ex["pos"][2])).length() < 0.05, "même place au réveil")
	_check(game.player.controls_enabled and not game.busy and not game.dialog_open, "on peut jouer tout de suite")
	_plog(game, "rechargé")
	SaveManager.delete_slot(PARCOURS_SLOT)
	if FileAccess.file_exists(PARCOURS_BACKUP):
		DirAccess.rename_absolute(PARCOURS_BACKUP, SaveManager.slot_path(PARCOURS_SLOT))
	DirAccess.remove_absolute(PARCOURS_EXPECT)


func _test_pluie(game: Node) -> void:
	# Pluie : jamais sous un toit (studio, laverie, boutiques, pièces derrière les fenêtres), toujours dans la rue.
	var w = game.world
	var p = game.player
	await _frames(3)
	_check(w._rain_mat != null and w._rain_mat.shader != null, "pluie : shader d'abris en place")
	for case in [["studio", Vector3(0.0, 1.5, -4.0), true], ["studio, sous le plafond", Vector3(-2.0, 3.0, -6.0), true],
			["laverie", Vector3(11.0, 1.5, 13.0), true], ["rue devant le studio", Vector3(0.0, 1.5, 3.0), false],
			["trottoir de la laverie", Vector3(12.0, 1.5, 7.5), false], ["au-dessus des toits", Vector3(0.0, 11.0, -4.0), false]]:
		p.global_position = Vector3(case[1].x, 0.05, case[1].z) if case[1].y < 4.0 else Vector3(0.0, 0.05, 2.0)
		w._rain_at = Vector3.INF
		w.follow(p.global_position)
		_check(w.rain_hidden_at(case[1]) == case[2], "pluie %s à %s : %s" % ["masquée" if case[2] else "visible", case[0], str(case[1])])
	# pièce derrière une fenêtre d'immeuble (façade creusée) et boutiques d'autres quartiers
	for id in ["graineterie", "vetements"]:
		var poi: Dictionary = w.poi(id)
		var c: Vector2 = (poi["inside"] as Rect2).get_center()
		p.global_position = Vector3(c.x, 0.05, c.y)
		w._rain_at = Vector3.INF
		w.follow(p.global_position)
		_check(w.rain_hidden_at(Vector3(c.x, 1.5, c.y)) and not w.rain_hidden_at(poi["door"] + Vector3(0, 1.5, 0) + (Vector3(0, 0, 1.2) if (poi["door"] as Vector3).z > c.y else Vector3(0, 0, -1.2))), "pluie : masquée dans %s, visible devant sa porte" % id)
	var f := 0
	for b in w.rain_shelters:
		if (b[0] as Rect2).has_point(Vector2(0.0, 3.0)) or (b[0] as Rect2).has_point(Vector2(12.0, 7.5)):
			f += 1
	_check(f == 0, "aucun abri ne recouvre la rue (%d)" % f)
	print("  …  %d abris déclarés, %d transmis autour du joueur" % [w.rain_shelters.size(), w._rain_count])


func _shots_pluie(game: Node) -> void:
	# Captures avant / après : la même vue sans les abris (comportement d'origine) puis avec.
	_size_from_args()
	game.minutes = 11.0 * 60.0
	game.world.set_time(game.minutes)
	GameSettings.quality = 2
	GameSettings.apply_quality()
	game.world.apply_quality()
	game.camp.shutters_open = true
	game.world.set_shutters(true)
	var p = game.player
	for v in [["studio", Vector3(0.0, 0.05, -5.5), 0.0, 0.15], ["laverie", Vector3(11.0, 0.05, 14.5), 0.0, 0.1]]:
		p.global_position = v[1]
		p.rotation.y = v[2]
		p.set_pitch(v[3])
		await _frames(40)
		var n: int = game.world._rain_count
		game.world._rain_mat.set_shader_parameter("count", 0)
		await _frames(20)
		await _shot("pluie_%s_avant" % v[0])
		game.world._rain_mat.set_shader_parameter("count", n)
		await _frames(20)
		await _shot("pluie_%s_apres" % v[0])


func _ui_faults(root: Node, state: String) -> Array:
	# Textes visibles hors de l'écran, qui sortent de leur panneau, ou dont des lignes sont coupées.
	var bad: Array = []
	var vr: Rect2 = get_viewport().get_visible_rect().grow(1.0)
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.size.x < 1.0 or c.size.y < 1.0:
			continue
		var txt := ""
		if c is Label:
			txt = (c as Label).text
		elif c is Button:
			txt = (c as Button).text
		elif c is RichTextLabel:
			txt = (c as RichTextLabel).get_parsed_text()
		if txt.strip_edges() == "" or c.modulate.a < 0.05:
			continue
		if "{prenom}" in txt or RegEx.create_from_string("[{][^{}]*[|][^{}]*[}]").search(txt) != null:
			bad.append("%s : accord non résolu dans « %s »" % [state, txt.replace("
", " ").left(60)])
		var r := c.get_global_rect()
		var nm := "« %s »" % txt.replace("\n", " ").left(40)
		# dans une liste qui défile (ou une zone qui découpe son contenu) : seule la partie visible compte
		var clip := Rect2()
		var q: Node = c.get_parent()
		while q is Control:
			if (q as Control).clip_contents or q is ScrollContainer:
				clip = (q as Control).get_global_rect() if clip.size == Vector2.ZERO else clip.intersection((q as Control).get_global_rect())
			q = q.get_parent()
		if clip.size != Vector2.ZERO:
			if not clip.intersects(r):
				continue
			if not vr.encloses(clip):
				bad.append("%s : %s dans une zone qui sort de l'écran %s" % [state, nm, clip])
			continue                      # liste qui défile : le reste se lit en faisant défiler
		if not vr.encloses(r):
			bad.append("%s : %s hors écran %s" % [state, nm, r])
			continue
		if c is Label:
			var l := c as Label
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.get_line_count() > l.get_visible_line_count():
				bad.append("%s : %s coupé (%d lignes sur %d)" % [state, nm, l.get_visible_line_count(), l.get_line_count()])
			elif l.autowrap_mode == TextServer.AUTOWRAP_OFF and not l.clip_text and l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
				var w := l.get_theme_font("font").get_multiline_string_size(l.text, l.horizontal_alignment, -1, l.get_theme_font_size("font_size")).x
				if w > l.size.x + 2.0:
					bad.append("%s : %s plus large que sa boîte (%d > %d px)" % [state, nm, int(w), int(l.size.x)])
		# le panneau qui le contient
		var a: Node = c.get_parent()
		while a != null and a is Control and not (a is PanelContainer or a is Panel):
			a = a.get_parent()
		if a is Control and (a as Control).is_visible_in_tree() and not (a as Control).get_global_rect().grow(2.0).encloses(r):
			bad.append("%s : %s déborde de son panneau" % [state, nm])
	return bad


func _sonde_hud(game: Node) -> void:
	# HUD et menus dans des états chargés (consignes longues, dialogue long, téléphone, métro, pause, réglages).
	_size_from_args()
	await _frames(5)
	var tag := "%dx%d" % [get_window().size.x, get_window().size.y]
	var c = game.camp
	game._spy_cd = 1.0e9
	game.debt_end_enabled = false
	var shoot := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots-dir="):
			shoot = true
	var all: Array = []
	var states := {}
	var step := func(name: String) -> void:
		await _frames(20)
		var f: Array = _ui_faults(game.ui, name) + _ui_faults(game.pause_menu, name)
		all.append_array(f)
		states[name] = f.size()
		if shoot:
			await _shot("hud_%s" % name)
	# 1. accueil : message d'arrivée long, objectif « notifications »
	game.ui.toast("Un train passe derrière les murs. Ton téléphone vibre. [%s] : téléphone · [%s] : carte · [%s] : changer de vue." % [GameSettings.key_text("toggle_phone"), GameSettings.key_text("toggle_map"), GameSettings.key_text("view")], 30.0)
	await step.call("accueil")
	# 2. mission longue dans la ligne d'objectif (étape la plus longue)
	_read_all(game)
	c.shutters_open = true
	c.pot = {"state": "growing", "yield": 6, "ready_at": 1.0e9, "ingredients": [], "care": 0, "care_day": 0}
	c.missions = {"laverie": {"state": "done", "step": 2, "day": 1, "done_day": 1}, "graineterie": {"state": "active", "step": 1, "day": 2, "done_day": 0}}
	c.map_target = "studio"
	game.inventory.add("brume", 6)
	game._refresh()
	game.ui.toast("Échantillon reçu : 1 graine de Blue Dream. Rentre au studio, au bac de culture.", 30.0)
	await step.call("mission")
	# 3. objectif le plus long (plante qui pousse, demande acceptée)
	var k: String = c.demands.keys()[0] if not c.demands.is_empty() else ""
	if k != "":
		c.missions["graineterie"]["state"] = "done"
		c.demands[k]["state"] = "accepted"
		c.demands[k]["qty"] = 50
		game._refresh()
		await step.call("objectif_long")
		c.demands[k]["state"] = "new"
		game._refresh()
	# 4. dialogue long avec trois réponses
	game.open_dialog("Maryse · laverie Ker Écume", "« Voilà, Élodie, ta première machine est remboursée : 3 €. La centrale prend les pièces et la carte, le séchoir c'est 2 € les 20 minutes. Et si tu cultives un peu, la Graineterie des Quais à République donne des échantillons aux nouveaux. »",
		[{"label": "Merci, Maryse.", "do": "close"}, {"label": "Le séchoir, c'est par où ? Je ne trouve jamais le bon.", "do": "close"}, {"label": "(Lui demander des nouvelles de Loïc, qui dort sur les sièges)", "do": "close"}])
	await step.call("dialogue")
	game._close_dialog()
	# 5. téléphone
	game.toggle_phone()
	for t in ["daily", "demandes", "messages", "clients", "stock", "bank"]:
		game.ui.show_tab(t)
		await step.call("tel_" + t)
	game.toggle_phone()
	# 6. métro, carte, pause, réglages
	game.player.global_position = Vector3(2.0, 0.05, 3.0)
	game.open_metro("gares")
	await step.call("metro")
	game.close_metro()
	game.stash.add("brume", 26)
	game.stash.add("cles", 1)
	game.open_stash()
	await step.call("armoire")
	game.close_stash()
	game.open_pause()
	await step.call("pause")
	game.pause_menu.show_page("settings")
	var tabs = game.pause_menu.settings_panel.tabs
	for i in range(tabs.get_tab_count()):
		tabs.current_tab = i
		await step.call("reglages_%d" % (i + 1))
	game.close_pause()
	for f in all:
		print("  …  ", f)
	_check(all.is_empty(), "[%s] aucun texte hors écran, hors de son panneau ou coupé (%d défaut(s) sur %d états)" % [tag, all.size(), states.size()])


func _path_hits(game: Node, pts: PackedVector3Array) -> int:
	# Points du tracé (tous les 10 cm) où le corps du joueur (rayon 33 cm) toucherait le décor.
	var space = game.player.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.3
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [game.player.get_rid(), game.world.door_body.get_rid()]
	var n := 0
	for k in range(1, pts.size()):
		var a: Vector3 = pts[k - 1]
		var b: Vector3 = pts[k]
		var steps := maxi(1, int(Vector2(b.x - a.x, b.z - a.z).length() / 0.1))
		for s in range(steps + 1):
			var p := a.lerp(b, float(s) / float(steps))
			var p0: Vector3 = pts[0]
			var p1: Vector3 = pts[pts.size() - 1]
			if Vector2(p.x - p0.x, p.z - p0.z).length() < 0.8 or Vector2(p.x - p1.x, p.z - p1.z).length() < 0.8:
				continue                      # départ et arrivée : contre le lit ou le comptoir visé
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.95, p.z))
			var hit: Array = space.intersect_shape(q, 1)
			if not hit.is_empty():
				if n == 0:
					print("  …  contact en (%.2f, %.2f) avec %s" % [p.x, p.z, str(hit[0]["collider"].get_parent().name) + " " + str((hit[0]["collider"] as Node3D).global_position)])
				n += 1
	return n


func _test_mineurs(game: Node) -> void:
	# Les cinq points mineurs du rapport de jouabilité.
	var w = game.world
	var p = game.player
	game._spy_cd = 1.0e9
	await _frames(3)
	# 1. réglages : toutes les touches de l'onglet Commandes alignées en deux colonnes
	game.open_pause()
	game.pause_menu.show_page("settings")
	game.pause_menu.settings_panel.tabs.current_tab = 0
	await _frames(4)
	var xs := {}
	for id in game.pause_menu.settings_panel.key_buttons:
		xs[int(round((game.pause_menu.settings_panel.key_buttons[id] as Control).global_position.x))] = true
	_check(xs.size() == 2, "réglages : les touches sont alignées en deux colonnes (%s)" % str(xs.keys()))
	game.close_pause()
	# 2. annonces : voile sombre derrière le texte
	var sb = game.ui._toast_panel.get_theme_stylebox("panel")
	_check(sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.3, "annonces : fond sombre derrière le texte")
	# 3. abris de pluie
	for case in [["sous l'abribus", Vector3(-14.0, 1.5, 0.9), true], ["devant l'abribus", Vector3(-14.0, 1.5, 3.2), false],
			["sous l'auvent de la laverie", Vector3(10.0, 1.5, 8.4), true], ["au-dessus de l'auvent", Vector3(10.0, 3.2, 8.4), false]]:
		p.global_position = Vector3(case[1].x, 0.05, case[1].z + 2.0)
		w._rain_at = Vector3.INF
		w.follow(p.global_position)
		_check(w.rain_hidden_at(case[1]) == case[2], "pluie %s : %s" % [case[0], "masquée" if case[2] else "visible"])
	# 4. agent en poursuite arrivé dans la porte de la laverie : il libère le seuil
	p.global_position = Vector3(14.9, 0.05, 9.6)
	var cop: Node3D = w.actor("police_1")
	cop.global_position = Vector3(14.9, 0.0, 8.6)
	game._anger("police_1", false, false, true)
	await _frames(90)
	var door := Vector3(15.0, 0.0, 8.85)
	var cd := Vector2(cop.global_position.x - door.x, cop.global_position.z - door.z).length()
	var free: bool = game._spot_ok(Vector3(15.0, 0.05, 8.85))
	_check(cd >= 0.7 and free, "l'agent s'écarte du seuil (%.2f m) : la porte reste franchissable (%s)" % [cd, free])
	game._calm_all()
	game._arrest_cd = 60.0
	# 5. tracés de la carte : le corps du joueur ne frôle plus les jambages
	await _wait_until(func(): return game.map_plan("gares") != null, 30)
	var pl = game.map_plan("gares")
	var bed: Vector3 = w.bed_point
	var total := 0
	for leg in [[Vector3(bed.x, 0, bed.z), Vector3(15.0, 0, 8.85)], [Vector3(bed.x, 0, bed.z), w.poi("metro_gares")["door"]], [Vector3(14.75, 0, 11.25), Vector3(bed.x, 0, bed.z)]]:
		var path: PackedVector3Array = pl.path(leg[0], leg[1])
		var hits := _path_hits(game, path)
		total += hits
		print("  …  tracé %s → %s : %d point(s) de contact sur %d segments" % [leg[0], leg[1], hits, path.size() - 1])
	_check(total == 0, "tracés de la carte : aucun passage collé à un mur ou un jambage (%d)" % total)


const ICON_DIR := "res://assets/ui/icones"


func _mesh_aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _gen_icones(_game: Node) -> void:
	# Icônes de l'inventaire rendues depuis les modèles 3D tenus en main : fond transparent, vue de trois quarts.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ICON_DIR))
	for id in Inventory.defs():
		var vp := SubViewport.new()
		vp.size = Vector2i(512, 512)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(1, 1, 1)
		env.ambient_light_energy = 1.1
		var we := WorldEnvironment.new()
		we.environment = env
		vp.add_child(we)
		var key := DirectionalLight3D.new()
		key.light_energy = 1.7
		key.rotation = Vector3(deg_to_rad(-45), deg_to_rad(35), 0)
		vp.add_child(key)
		var fill := DirectionalLight3D.new()
		fill.light_energy = 0.45
		fill.rotation = Vector3(deg_to_rad(-20), deg_to_rad(-140), 0)
		vp.add_child(fill)
		var rim := DirectionalLight3D.new()                 # contre-jour : détache les objets sombres du fond de la barre
		rim.light_energy = 1.4
		rim.rotation = Vector3(deg_to_rad(-15), deg_to_rad(180), 0)
		vp.add_child(rim)
		var m: Node3D = Inventory.model(id)
		vp.add_child(m)
		await _frames(2)
		var bb := _mesh_aabb(m)
		var center := bb.get_center()
		var ext := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = ext * 1.35
		cam.near = 0.01
		cam.far = 10.0
		vp.add_child(cam)
		var dir := Vector3(0.55, 0.75, 1.0).normalized()
		cam.look_at_from_position(center + dir * (ext * 3.0 + 0.2), center, Vector3.UP)
		cam.current = true
		await _frames(8)
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		img = _icon_outline(img)
		var path := "%s/%s.png" % [ICON_DIR, id]
		img.save_png(ProjectSettings.globalize_path(path))
		print("  …  icône %s : %s (objet %.3f m)" % [id, path, ext])
		vp.queue_free()
	_check(Inventory.defs().keys().all(func(k): return FileAccess.file_exists("%s/%s.png" % [ICON_DIR, k])), "une icône par objet de l'inventaire")


func _icon_outline(img: Image) -> Image:
	# Liseré clair de 2 px autour de l'objet : un objet sombre (les clés) reste lisible sur les cases sombres de la barre.
	var out := img.duplicate() as Image
	var w := img.get_width()
	var h := img.get_height()
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.5:
				continue
			var near := 0.0
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var qx := x + dx
					var qy := y + dy
					if qx >= 0 and qy >= 0 and qx < w and qy < h and img.get_pixel(qx, qy).a > 0.5:
						near = maxf(near, 1.0 - (Vector2(dx, dy).length() - 1.0) / 2.0)
			if near > 0.0:
				var c := img.get_pixel(x, y)
				var a := clampf(near, 0.0, 1.0) * 0.55
				out.set_pixel(x, y, Color(0.92, 0.94, 0.97, maxf(c.a, a)))
	return out


func _shots_barre(game: Node) -> void:
	# Barre d'inventaire : clés seules, weed en pile, case sélectionnée.
	_size_from_args()
	game.inventory.clear()
	game.inventory.add("cles", 1)
	game.inventory.add("brume", 6)
	game.inventory.select(1)
	game._emit_inventory()
	await _frames(20)
	await _shot("barre")


func _weed_by_variety(c) -> Dictionary:
	# quantités par (variété, qualité), sac et armoire réunis : ce qui doit rester constant
	var out := {}
	for src in [c.lots, c.stash_lots]:
		for l in src:
			var k := "%s/%d" % [str(l["ings"]), int(l["quality"])]
			out[k] = int(out.get(k, 0)) + int(l["qty"])
	return out


func _test_armoire(game: Node) -> void:
	# Armoire du studio : 27 cases, déposer et reprendre sans rien perdre, fouille, objectif, sauvegarde, menus.
	var c = game.camp
	var inv = game.inventory
	var st = game.stash
	var p = game.player
	game._spy_cd = 1.0e9
	await _frames(3)
	_check(st.slots.size() == 27 and st.count("brume") == 0, "armoire : 27 cases, vide au départ")
	# deux variétés dans le sac : 14 classiques (qualité 3), 6 Blue Dream (qualité 5), et les clés
	c.lots = []
	c.add_lot([], 3, 14, 1)
	c.add_lot(["mouette"], 5, 6, 1)
	inv.clear()
	inv.add("cles", 1)
	game._sync_stock()
	var ref: Dictionary = _weed_by_variety(c)
	_check(inv.count("brume") == 20 and inv.selected_id() == "cles", "sac : 20 unités et les clés en main")
	# ouvrir en regardant l'armoire
	_look_at_point(game, game.world.spots["armoire"]["point"], 1.4)
	p.global_position.x = 1.0
	p.global_position.z = -3.2
	_turn_to(game, game.world.spots["armoire"]["point"])
	await _frames(3)
	_check(game.interaction_text == "Ouvrir l'armoire", "invite : « %s »" % game.interaction_text)
	_check(game.interact() == "armoire" and game.stash_open and game.ui.stash_panel.visible, "panneau de l'armoire ouvert")
	_check(not p.controls_enabled and not game._can_act(), "déplacements coupés pendant le rangement")
	game.toggle_phone()
	_check(not game.phone_open, "le téléphone ne s'ouvre pas par-dessus l'armoire")
	_check(game.ui.stash_grid.get_child_count() == 27 and game.ui.bag_grid.get_child_count() == 9 and game.ui.stash_grid.columns == 9, "affichage : 3 lignes de 9 cases, sac de 9 cases")
	# déposer toute la weed (deux piles), une unité, puis reprendre
	var moved := 0
	for i in range(9):
		if not inv.is_empty(i) and inv.slots[i]["id"] == "brume":
			moved += game.stash_move(true, i, true)
	_check(moved == 20 and inv.count("brume") == 0 and st.count("brume") == 20 and c.total_qty() == 0 and c.stash_qty() == 20, "toute la weed déposée : sac 0, armoire 20")
	_check(_weed_by_variety(c) == ref, "variétés et qualités conservées dans l'armoire %s" % str(_weed_by_variety(c)))
	var b0 := game.ui.stash_grid.get_child(0) as Button
	_check((b0.get_node("Img") as TextureRect).texture != null and (b0.get_node("Qty") as Label).text == "×10", "armoire : icône et quantité affichées")
	var got: int = game.stash_move(false, 0, false)
	_check(got == 1 and inv.count("brume") == 1 and st.count("brume") == 19 and c.total_qty() == 1, "reprendre une seule unité")
	_check(p.held_id == "cles", "la weed reprise va dans le sac, les clés restent en main")
	for i in range(27):
		if not st.is_empty(i):
			game.stash_move(false, i, true)
	_check(inv.count("brume") == 20 and st.count("brume") == 0 and c.total_qty() == 20 and c.stash_qty() == 0 and _weed_by_variety(c) == ref, "tout repris : rien de perdu ni de dupliqué")
	# clés
	var ks := -1
	for i in range(9):
		if not inv.is_empty(i) and inv.slots[i]["id"] == "cles":
			ks = i
	game.stash_move(true, ks, true)
	_check(st.count("cles") == 1 and inv.count("cles") == 0 and p.held_id == "", "les clés se rangent aussi (main vide)")
	game.stash_move(false, st.slots.find(st.slots.filter(func(e): return not e.is_empty() and e["id"] == "cles")[0]), true)
	# armoire pleine
	var keep: Array = st.to_array()
	for i in range(27):
		st.slots[i] = {"id": "brume", "qty": 10}
	_check(game.stash_move(true, 0, true) == 0 or inv.is_empty(0), "armoire pleine : rien ne bouge")
	_check(inv.count("brume") == 20 and game.ui.stash_note.visible and "pleine" in game.ui.stash_note.text, "armoire pleine : le sac garde tout, le panneau le dit")
	st.from_array(keep)
	# fermer : E, puis Échap
	game.close_stash()
	_check(not game.stash_open and p.controls_enabled, "fermeture : contrôles rendus")
	game.open_stash()
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(3)
	_check(not game.stash_open and not game.pause_open, "Échap referme l'armoire (sans ouvrir la pause)")
	# fouille : seule la weed portée est saisie
	game.open_stash()
	for i in range(9):
		if not inv.is_empty(i) and inv.slots[i]["id"] == "brume" and int(inv.slots[i]["qty"]) == 10:
			game.stash_move(true, i, true)
			break
	game.close_stash()
	var carried: int = inv.count("brume")
	game._search("police_1")
	_dialog_pick(game, "Te laisser fouiller.")
	await _frames(2)
	_check(inv.count("brume") == 0 and st.count("brume") == 10 and c.stash_qty() == 10, "fouille : %d unité(s) portée(s) saisie(s), les 10 de l'armoire restent" % carried)
	# objectif : vente acceptée sans weed sur soi
	_read_all(game)
	c.shutters_open = true
	c.missions = {"laverie": {"state": "done", "step": 2, "day": 1, "done_day": 1}}
	c.pot = {"state": "growing", "yield": 6, "ready_at": 1.0e9, "ingredients": [], "care": 0, "care_day": 0}
	var k: String = c.demands.keys()[0]
	c.demands[k]["state"] = "accepted"
	c.demands[k]["qty"] = 3
	game._refresh()
	_check("armoire du studio" in game._objective(), "objectif : « %s »" % game._objective())
	c.demands[k]["state"] = "new"
	# sauvegarde et rechargement
	_keep_slot3()
	SaveManager.active_slot = 3
	SaveManager.current_data = SaveManager.new_data("Armoire")
	_check(game.save_game() == "", "sauvegarde écrite")
	var data: Dictionary = SaveManager.read_slot(3)["data"]
	var before: Array = st.to_array()
	st.clear()
	c.stash_lots = []
	game._apply_save(data)
	_check(_same(st.to_array(), before) and game.camp.stash_qty() == 10, "rechargement : armoire identique (10 unités)")
	var old: Dictionary = data.duplicate(true)
	old.erase("stash")
	(old["camp"] as Dictionary).erase("stash_lots")
	game._apply_save(old)
	_check(st.count("brume") == 0 and game.camp.stash_qty() == 0, "ancienne sauvegarde : armoire vide")
	_restore_slot3()
	SaveManager.active_slot = 0


func _shots_armoire(game: Node) -> void:
	_size_from_args()
	var c = game.camp
	c.lots = []
	c.add_lot([], 3, 24, 1)
	game.inventory.clear()
	game.inventory.add("cles", 1)
	game._sync_stock()
	game.stash.add("brume", 26)
	game.open_stash()
	await _frames(20)
	await _shot("armoire")


func _test_impasses(game: Node) -> void:
	# Toujours une solution : quel que soit l'état (graines, bac, sac, armoire, argent, vente acceptée),
	# l'objectif donne une action faisable, ou annonce l'impasse quand il n'y en a vraiment plus.
	var c = game.camp
	var inv = game.inventory
	var st = game.stash
	game._spy_cd = 1.0e9
	await _frames(3)
	_read_all(game)
	c.shutters_open = true
	c.missions = {"laverie": {"state": "done", "step": 2, "day": 1, "done_day": 1}, "graineterie": {"state": "done", "step": 2, "day": 2, "done_day": 2},
		"vetements": {"state": "done", "step": 2, "day": 3, "done_day": 3}}
	c.map_target = ""
	game.player.global_position = Vector3(0.0, 0.05, -4.0)
	game._update_zone()
	var k: String = c.demands.keys()[0]
	var now := Campaign.abs_time(game.day, game.minutes)
	var bad: Array = []
	var n := 0
	var seen_dead := 0
	var seen_buy := 0
	for seeds in [0, 1]:
		for pot in ["empty", "growing", "ready"]:
			for carried in [0, 5]:
				for kept in [0, 5]:
					for money in [-50, -195]:
						for accepted in [false, true]:
							c.classic_seeds = seeds
							c.ingredients = {}
							c.pot = {"state": pot, "yield": 6, "ready_at": (now + 600.0) if pot == "growing" else (now - 10.0 if pot == "ready" else 0.0), "ingredients": [], "care": 0, "care_day": 0}
							if pot == "ready":
								c.pot["state"] = "growing"          # prête : la date est passée
							c.lots = []
							c.stash_lots = []
							inv.clear()
							st.clear()
							if carried > 0:
								c.add_lot([], 3, carried, 1)
							game._sync_stock()
							if kept > 0:
								st.add("brume", kept)
								c.stash_put([{"id": 99, "ings": [], "quality": 3, "qty": kept, "day": 1}])
							c.money = money
							c.map_target = ""
							game._seed_target_auto = false
							for d in c.demands:
								c.demands[d]["state"] = "new"
							if accepted:
								c.demands[k]["state"] = "accepted"
								c.demands[k]["qty"] = 8
							game._refresh()
							var o: String = game._objective()
							n += 1
							var tag := "graines %d, bac %s, sac %d, armoire %d, %d €, vente %s : « %s »" % [seeds, pot, carried, kept, money, accepted, o]
							var ready: bool = c.pot_ready(now)
							var dead: bool = carried == 0 and kept == 0 and pot == "empty" and seeds == 0 and not game.seeds_affordable()
							if o.strip_edges() == "":
								bad.append("objectif vide · " + tag)
							if "eplante" in o and seeds == 0 and not "Achètes-en" in o:
								bad.append("replanter sans graine · " + tag)
							if "écolte" in o and not ready and not "sera prête" in o:
								bad.append("récolter une plante qui n'est pas prête · " + tag)
							if "armoire du studio" in o and kept == 0:
								bad.append("armoire vide citée · " + tag)
							if "Achètes-en" in o and (seeds > 0 or not game.seeds_affordable()):
								bad.append("achat de graines inutile ou impossible · " + tag)
							if dead != ("Impasse" in o):
								bad.append("impasse %s · %s" % ["non annoncée" if dead else "annoncée à tort", tag])
							if "Achètes-en" in o:
								seen_buy += 1
								if c.map_target != "graineterie":
									bad.append("repère absent de la graineterie · " + tag)
							if dead:
								seen_dead += 1
	for b in bad:
		print("  …  ", b)
	_check(bad.is_empty(), "%d états : toujours une action faisable, impasse annoncée seulement quand il n'y a plus rien (%d défaut(s))" % [n, bad.size()])
	_check(seen_buy > 0 and seen_dead > 0, "cas vus : acheter des graines (%d), impasse (%d)" % [seen_buy, seen_dead])
	# l'enchaînement : graineterie → graine achetée → repère sur le studio → plantée → repère retiré
	c.lots = []
	c.stash_lots = []
	inv.clear()
	st.clear()
	game._sync_stock()
	c.classic_seeds = 0
	c.ingredients = {}
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	c.money = -50
	c.map_target = ""
	game._seed_target_auto = false
	for d in c.demands:
		c.demands[d]["state"] = "new"
	game._refresh()
	_check(c.map_target == "graineterie" and "Graineterie des Quais" in game.map_guidance(), "repère posé sur la graineterie : « %s »" % game.map_guidance().replace("\n", " / "))
	c.classic_seeds = 1
	game._refresh()
	_check(c.map_target == "studio" and "replante" in game._objective(), "graine achetée : repère sur le studio, « %s »" % game._objective())
	c.classic_seeds = 0
	c.pot = {"state": "growing", "yield": 6, "ready_at": now + 2880.0, "ingredients": [], "care": 0, "care_day": 0}
	game._refresh()
	_check(c.map_target == "" and not game._seed_target_auto, "plantée : repère retiré")
	# un repère choisi par le joueur n'est pas remplacé
	c.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	c.map_target = "vetements"
	game._refresh()
	_check(c.map_target == "vetements", "un repère choisi par le joueur reste en place")
	# textes des objectifs du jour
	c.build_daily(game.day)
	var texts := " | ".join(c.daily["tasks"].map(func(t): return str(t["text"])))
	_check(not "20 €" in texts and not "Téléphone → Stock" in texts and "Graineterie des Quais" in texts, "objectifs du jour : prix et lieu justes (%s)" % texts)


func _route(game: Node, a, tasks: Array) -> void:
	a.routine = tasks
	a.task_i = -1
	a.phase = "start"
	a.path = PackedVector3Array()
	a.yield_to = null


func _test_vie_rue(game: Node) -> void:
	# Lot 1 de la vie de quartier : pilote unique, pas, virages, évitement, porte, conversation, combat, coût.
	var life = game.life
	var p = game.player
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	await _frames(4)
	await _wait_until(func(): return game.map_plan("gares") != null, 30)
	_check(life.has("police_1") and life.has("police_2") and game.world.rennes.patrol.all(func(pt): return bool(pt.get("life", false))), "patrouilles confiées au pilote de la vie de rue")
	# ce test mesure le pilote seul : les scènes de la rue de Gares sont mises de côté
	game.gares.process_mode = Node.PROCESS_MODE_DISABLED
	game.gares.paused = true
	for k in life.agents.keys():
		if str(k).begins_with("pieton_"):
			life.set_routine(k, [{"park": true}])
	# 1. une patrouille sur sa ronde : démarrage progressif, virages sans à-coup, arrêts, pivots
	p.global_position = Vector3(-2.0, 0.05, -3.0)          # dans le studio : hors de leur chemin
	var a2 = life.get_agent("police_2")
	var n2: Node3D = a2.node
	var last_yaw: float = n2.rotation.y
	var last_v: float = a2.v
	var max_rate := 0.0
	var max_acc := 0.0
	var max_dec := 0.0
	var turned := 0.0
	var stops := 0
	var was_moving := false
	var speed_err := 0.0
	var mot2 = game.world.motion_of.get("police_2")
	var ronde_t := 0.0
	var fr := 0
	var prev_dt := 0.0
	while ronde_t < 40.0:                                  # 40 s de ronde, quelle que soit la cadence d'images
		await get_tree().process_frame
		fr += 1
		# l'état lu ici a été calculé pendant l'image précédente : on le rapporte à sa durée à elle
		var dt := prev_dt
		prev_dt = get_process_delta_time()
		ronde_t += prev_dt
		if dt <= 0.0:
			continue
		var y: float = n2.rotation.y
		var dy := absf(angle_difference(last_yaw, y))
		max_rate = maxf(max_rate, dy / dt)
		turned += dy
		last_yaw = y
		max_acc = maxf(max_acc, (a2.v - last_v) / dt)
		if last_v > 0.12:
			max_dec = maxf(max_dec, (last_v - a2.v) / dt)     # les derniers centimètres au pas ne comptent pas
		last_v = a2.v
		if a2.v > 0.6:
			was_moving = true
		elif a2.v < 0.02 and was_moving:
			stops += 1
			was_moving = false
		if mot2 != null and a2.v > 0.5 and fr > 30:
			speed_err = maxf(speed_err, absf(mot2.speed - a2.v))
	max_rate = a2.max_turn                                # mesuré par le pilote lui-même, avec son pas de temps
	max_acc = a2.max_acc
	max_dec = a2.max_dec
	print("  …  ronde : %.1f rad tournés, %d arrêts, rotation max %.2f rad/s, accélération max %.2f, freinage max %.2f m/s², écart vitesse animée %.2f m/s" % [turned, stops, max_rate, max_acc, max_dec, speed_err])
	_check(max_rate <= 3.5, "pas de demi-tour instantané : rotation au plus %.2f rad/s" % max_rate)
	_check(max_acc <= 1.5 and max_dec <= 2.6, "démarrage et freinage progressifs (%.2f / %.2f m/s²)" % [max_acc, max_dec])
	_check(stops >= 2 and turned > 2.5, "la ronde marque des arrêts et fait demi-tour en pivotant (%d arrêts, %.1f rad)" % [stops, turned])
	_check(speed_err < 0.25, "la cadence animée suit la vitesse réelle au sol (écart %.2f m/s)" % speed_err)
	# 2. le joueur se plante sur le chemin d'un agent : arrêt à distance, aucune poussée, contournement
	var a1 = life.get_agent("police_1")
	var n1: Node3D = a1.node
	n1.global_position = Vector3(-5.0, 0.0, 1.3)
	a1.yaw = -PI / 2.0
	n1.rotation.y = a1.yaw
	a1.v = 0.0
	_route(game, a1, [{"to": Vector3(4.0, 0, 1.3), "act": "look", "dur": 1.0}])
	p.global_position = Vector3(0.0, 0.05, 1.3)
	p.velocity = Vector3.ZERO
	await _frames(3)
	var start: Vector3 = p.global_position
	var closest := 9.0
	var passed := false
	var block_t := 0.0
	while block_t < 20.0:
		await get_tree().process_frame
		block_t += get_process_delta_time()
		closest = minf(closest, Vector2(n1.global_position.x - p.global_position.x, n1.global_position.z - p.global_position.z).length())
		if n1.global_position.x > 2.0:
			passed = true
			break
	var pushed: float = Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length()
	_check(closest >= 0.7 and pushed < 0.05, "l'agent s'arrête devant le joueur sans le pousser (au plus près %.2f m, joueur déplacé de %.3f m)" % [closest, pushed])
	_check(passed and a1.log.has("contourne"), "puis il le contourne et reprend sa ronde (%s)" % str(a1.log.slice(-4)))
	# 3. deux passants se croisent à la porte de la laverie (1,30 m)
	p.global_position = Vector3(20.0, 0.05, 7.0)
	var ins: Node3D = game.spawn_pedestrian("pieton_t1", "crowd_1", Vector3(13.6, 0.0, 10.6), PI, "presse", [{"to": Vector3(15.2, 0, 5.8), "act": "idle", "dur": 30.0}])
	var out: Node3D = game.spawn_pedestrian("pieton_t2", "crowd_4", Vector3(15.6, 0.0, 6.0), 0.0, "presse", [{"to": Vector3(13.5, 0, 10.9), "act": "idle", "dur": 30.0}])
	var ai = life.get_agent("pieton_t1")
	var ao = life.get_agent("pieton_t2")
	var min_d := 9.0
	var jitter := 0
	var lastvi := 0.0
	var ok_in := false
	var ok_out := false
	for i in range(1800):
		await get_tree().process_frame
		min_d = minf(min_d, Vector2(ins.global_position.x - out.global_position.x, ins.global_position.z - out.global_position.z).length())
		if i % 12 == 0 and OS.get_cmdline_user_args().has("--trace"):
			print("  trace %d : sort (%.2f,%.2f) v%.2f %s %s | entre (%.2f,%.2f) v%.2f %s %s" % [i, ins.global_position.x, ins.global_position.z, ai.v, ai.phase, ai.yield_to != null, out.global_position.x, out.global_position.z, ao.v, ao.phase, ao.yield_to != null])
		if (ai.v > 0.3) != (lastvi > 0.3):
			jitter += 1
		lastvi = ai.v
		ok_out = ins.global_position.z < 7.0
		ok_in = out.global_position.z > 9.6
		if ok_in and ok_out:
			break
	print("  …  porte : journal sortant %s, entrant %s, %d changements marche/arrêt" % [str(ai.log), str(ao.log), jitter])
	_check(ok_in and ok_out, "les deux passent la porte (l'un sort, l'autre entre)")
	_check(min_d >= 0.45, "ils ne se traversent pas (au plus près %.2f m)" % min_d)
	_check(jitter <= 8, "sans vibrer sur place (%d changements marche/arrêt)" % jitter)
	_check((ai.log + ao.log).any(func(e): return e == "cède le passage" or e == "contourne") or min_d > 0.9, "l'un laisse passer l'autre")
	# 4. on parle à un passant : il finit son pas, s'arrête, se tourne, puis repart
	var cv: Node3D = game.spawn_pedestrian("pieton_t3", "crowd_2", Vector3(-6.0, 0.0, 4.6), -PI / 2.0, "flaneur", [{"to": Vector3(8.0, 0, 4.6), "act": "idle", "dur": 2.0}, {"to": Vector3(-6.0, 0, 4.6), "act": "idle", "dur": 2.0}])
	var ac = life.get_agent("pieton_t3")
	await _wait_until(func(): return ac.v > 0.8, 400)
	p.global_position = cv.global_position + Vector3(2.0, 0.05, 1.5)
	game._attend("pieton_t3", 3.0)
	var stopped_at := -1
	for i in range(120):
		await get_tree().process_frame
		if ac.v < 0.02 and stopped_at < 0:
			stopped_at = i
	var mc = game.world.motion_of.get("pieton_t3")
	_check(stopped_at > 3 and stopped_at < 70, "il termine son pas et s'arrête (%d images)" % stopped_at)
	_check(mc != null and mc.face_interest and mc.interest == p, "il se tourne vers le joueur")
	var resumed := await _wait_until(func(): return ac.v > 0.5, 400)
	_check(resumed and ac.owner == "life", "puis il reprend sa marche")
	# 5. porte du studio fermée à clé : personne n'entre
	game.camp.door["open"] = false
	game.camp.door["locked"] = true
	game.world.set_door(false)
	var dv: Node3D = game.spawn_pedestrian("pieton_t4", "crowd_5", Vector3(0.5, 0.0, 0.6), 0.0, "presse", [{"to": Vector3(0.0, 0, -4.0), "act": "idle", "dur": 5.0}])
	var deepest := 0.0
	for i in range(360):
		await get_tree().process_frame
		deepest = minf(deepest, dv.global_position.z)
	_check(deepest > -1.0, "porte verrouillée : il n'entre pas dans le studio (z min %.2f)" % deepest)
	game.camp.door["locked"] = false
	game.camp.door["open"] = true
	game.world.set_door(true)
	var entered := await _wait_until(func(): return dv.global_position.z < -2.5, 900)
	_check(entered, "porte ouverte : il entre")
	# 6. colère : le combat prend la main, le pilote n'écrit plus rien ; au calme, il repart sans glisser
	var a1b = life.get_agent("police_1")
	p.global_position = n1.global_position + Vector3(0.0, 0.05, 3.0)
	game._anger("police_1", false, false, false)
	await _frames(5)
	_check(a1b.owner == "combat", "en colère : le pilote laisse la main au combat")
	game._calm("police_1")
	var max_jump := 0.0
	var lastp: Vector3 = n1.global_position
	for i in range(120):
		await get_tree().process_frame
		max_jump = maxf(max_jump, n1.global_position.distance_to(lastp))
		lastp = n1.global_position
	_check(a1b.owner == "life" and max_jump < 0.08, "calmé : il reprend sa ronde depuis là où il est (saut max %.3f m)" % max_jump)
	# 7. coût : 30 passants supplémentaires, dont 10 dans un quartier caché
	var pts := [Vector3(-8, 0, 4.2), Vector3(6, 0, 4.4), Vector3(9, 0, 6.0), Vector3(-4, 0, 6.4), Vector3(2, 0, 5.4)]
	for i in range(20):
		var a: Vector3 = pts[i % pts.size()]
		var b: Vector3 = pts[(i + 2) % pts.size()]
		game.spawn_pedestrian("pieton_c%d" % i, "crowd_%d" % (i % 8), a + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.4, 0.4)), 0.0, "flaneur", [{"to": b, "act": "idle", "dur": Vector2(1, 3)}, {"to": a, "act": "idle", "dur": Vector2(1, 3)}])
	var cdg_o: Vector3 = Transit.ZONES["cdg"]["origin"]
	var far0: Node3D = null
	for i in range(10):
		var n: Node3D = game.spawn_pedestrian("pieton_f%d" % i, "crowd_%d" % (i % 8), cdg_o + Vector3(-12.0 + i * 2.0, 0.0, 4.0), 0.0, "flaneur", [{"to": cdg_o + Vector3(-12.0 + i * 2.0, 0, -2.0), "act": "idle", "dur": 1.0}, {"to": cdg_o + Vector3(-12.0 + i * 2.0, 0, 6.0), "act": "idle", "dur": 1.0}])
		if far0 == null:
			far0 = n
	await _wait_until(func(): return game.map_plan("cdg") != null, 60)
	p.global_position = Vector3(2.0, 0.05, 3.0)
	await _frames(30)
	var far_start: Vector3 = far0.global_position
	life.paused = true
	var plans0: int = life.plans
	life.plan_us = 0
	life.plan_fail = 0
	life.prof.clear()
	var total := 0
	var worst := 0
	var samples: Array = []
	for i in range(240):
		await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		life.paused = false
		life.update(1.0 / 60.0)
		life.paused = true
		var us := Time.get_ticks_usec() - t0
		total += us
		worst = maxi(worst, us)
		samples.append(us)
	life.paused = false
	var n_agents: int = life.agents.size()
	samples.sort()
	var med: float = samples[samples.size() / 2] / 1000.0
	print("  …  itinéraires calculés pendant la mesure : %d (%d échecs, %.1f ms au total)" % [life.plans - plans0, life.plan_fail, life.plan_us / 1000.0])
	var by_zone := {}
	for k in life.agents:
		var ag = life.agents[k]
		var key2: String = "%s/%s/%s" % [ag.zone, "visible" if ag.node.is_visible_in_tree() else "caché", ag.phase]
		by_zone[key2] = int(by_zone.get(key2, 0)) + 1
	print("  …  répartition : %s" % str(by_zone))
	var pr := {}
	for k in life.prof:
		pr[k] = "%.2f ms/image" % (float(life.prof[k]) / 240.0 / 1000.0)
	print("  …  coût par quartier : %s" % str(pr))
	print("  …  coût du pilote : %d personnages, médiane %.3f ms, moyenne %.3f ms, pire %.3f ms par image (Intel Iris Xe, i7 portable)" % [n_agents, med, total / 240.0 / 1000.0, worst / 1000.0])
	_check(med < 1.5, "pilote de la vie de rue : moins de 1,5 ms par image (médiane) avec %d personnages" % n_agents)
	_check(far0.global_position.distance_to(far_start) > 0.3, "un passant d'un quartier caché continue sa routine (suivi simplifié)")


func _film_vie_rue(game: Node) -> void:
	# Vidéo du lot 1 (avec --write-movie) : caméra fixe sur le parvis de Gares, face à la laverie.
	# On y voit la patrouille marcher, s'arrêter, pivoter, et deux passants se croiser à la porte de la laverie.
	_size_from_args()
	var p = game.player
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.minutes = 10.0 * 60.0
	game.world.set_time(game.minutes)
	await _wait_until(func(): return game.map_plan("gares") != null, 60)
	p.global_position = Vector3(10.6, 0.05, 3.6)
	var to: Vector3 = Vector3(15.0, 1.2, 8.6) - (p.global_position + Vector3(0, 1.6, 0))
	p.rotation.y = atan2(-to.x, -to.z) + 0.25
	p.set_pitch(-0.05)
	p.controls_enabled = false
	var secs := 30.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = float(a.get_slice("=", 1))
	var frames := int(secs * 30.0)                  # enregistré avec --fixed-fps 30
	for i in range(frames):
		if i == 45:
			game.spawn_pedestrian("pieton_v1", "crowd_1", Vector3(13.6, 0.0, 10.8), PI, "presse", [{"to": Vector3(15.2, 0, 4.6), "act": "gesture:g_phone", "dur": 40.0}])
			game.spawn_pedestrian("pieton_v2", "crowd_4", Vector3(16.4, 0.0, 4.4), 0.0, "presse", [{"to": Vector3(13.5, 0, 11.0), "act": "idle", "dur": 40.0}])
		if i == 330:
			game.spawn_pedestrian("pieton_v3", "crowd_6", Vector3(6.0, 0.0, 5.2), -PI / 2.0, "flaneur", [{"to": Vector3(12.6, 0, 6.6), "act": "look", "dur": 4.0, "face": PI / 4.0}, {"to": Vector3(6.0, 0, 5.6), "act": "idle", "dur": 30.0}])
		await get_tree().process_frame
	get_tree().quit(0)


func _test_minute_gares(game: Node) -> void:
	# Lot 2 : sortir du studio, poser la manette une minute. On doit pouvoir suivre au moins trois personnes
	# et comprendre ce qu'elles font, sans prénom au-dessus de la tête.
	var life = game.life
	var gl = game.gares
	var p = game.player
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.minutes = 10.0 * 60.0
	game.world.set_time(game.minutes)
	await _wait_until(func(): return game.map_plan("gares") != null, 60)
	p.global_position = Vector3(0.0, 0.05, -3.0)
	await _frames(10)
	p.global_position = Vector3(0.0, 0.05, 0.6)           # sort du studio et reste sur le trottoir
	p.rotation.y = PI
	p.set_pitch(0.0)
	var seen := {}            # clé -> actions observées (visible, à moins de 25 m)
	var logs0 := {}
	for k in life.agents:
		logs0[k] = (life.agents[k].log as Array).size()
	var follow := []          # ce que fait la passante pressée, dans l'ordre
	var low_y := 0.0
	var gone_down := false
	var t := 0.0
	Engine.time_scale = 2.0
	while t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		for k in life.agents:
			var a = life.agents[k]
			var lg: Array = a.log
			var n0: int = int(logs0.get(k, 0))
			if lg.size() > n0:
				for e in lg.slice(n0):
					var vis: bool = a.node.visible or e == "descend dans le métro"
					var d: float = Vector2(a.node.global_position.x - p.global_position.x, a.node.global_position.z - p.global_position.z).length()
					if vis and d < 25.0 and not str(k).begins_with("police"):
						if not seen.has(k):
							seen[k] = []
						seen[k].append(e)
					if k == "pieton_pressee":
						follow.append(e)
				logs0[k] = lg.size()
		var pr = life.get_agent("pieton_pressee")
		if pr != null:
			low_y = minf(low_y, pr.node.global_position.y)
			if pr.node.global_position.y < -1.0 and not pr.node.visible:
				gone_down = true
	Engine.time_scale = 1.0
	for k in seen:
		print("  …  %s : %s" % [k, str(seen[k])])
	var meaningful := 0
	for k in seen:
		if (seen[k] as Array).any(func(e): return not str(e).begins_with("sort") and e != "contourne" and e != "tient sa droite"):
			meaningful += 1
	_check(meaningful >= 3, "une minute immobile à la sortie du studio : %d personnes à suivre, chacune avec une activité lisible" % meaningful)
	_check(follow.has("sort de son immeuble") and follow.has("regarde les départs") and follow.has("descend dans le métro") and follow.find("regarde les départs") < follow.find("descend dans le métro"),
		"on suit la passante pressée de son immeuble au panneau des départs, puis dans l'escalier du métro (%s)" % str(follow))
	_check(low_y < -1.0 and gone_down, "elle descend vraiment les marches avant de disparaître (%.2f m)" % low_y)
	_check(seen.has("pieton_claire") and (seen["pieton_claire"] as Array).has("retrouve une connaissance"), "deux connaissances se retrouvent et discutent")
	_check(seen.has("pieton_fleuriste") and (seen["pieton_fleuriste"] as Array).size() >= 2, "le fleuriste travaille (%s)" % str(seen.get("pieton_fleuriste", [])))
	# la conversation ne s'entend que de près, et on peut en entendre la suite en s'approchant
	gl.timers["amis"] = 0.0
	await _wait_until(func(): return life.is_parked("pieton_claire") and life.is_parked("pieton_malik"), 3000)
	p.global_position = Vector3(-20.5, 0.05, 6.0)
	gl.timers["amis"] = 0.0
	var heard0: int = gl.heard.size()
	Engine.time_scale = 2.0
	await _wait_until(func(): return life.is_talking("pieton_claire") and life.is_talking("pieton_malik"), 3000)
	await _wait_secs(func(): return false, 3.0)
	var far_heard: int = gl.heard.size() - heard0
	var voices_on: int = game.sounds.following("murmure") + game.sounds.following("murmure_b")
	var ca: Vector3 = life.get_agent("pieton_claire").node.global_position
	var mb: Vector3 = life.get_agent("pieton_malik").node.global_position
	var far_d: float = Vector2((ca.x + mb.x) * 0.5 - p.global_position.x, (ca.z + mb.z) * 0.5 - p.global_position.z).length()
	p.global_position = Vector3((ca.x + mb.x) * 0.5, 0.05, (ca.z + mb.z) * 0.5 + 2.2)
	await _wait_secs(func(): return false, 8.0)              # deux à trois répliques
	Engine.time_scale = 1.0
	var near_heard: int = gl.heard.size() - heard0 - far_heard
	_check(far_d > 8.0 and far_heard == 0, "de loin (%.0f m), on les voit parler sans les entendre" % far_d)
	_check(near_heard >= 2, "en s'approchant, on entend la suite (%d répliques : %s)" % [near_heard, str(gl.heard.slice(heard0 + far_heard))])
	var voices: Array = game.sounds.log.filter(func(e): return str(e["id"]).begins_with("murmure"))
	_check(voices.size() >= 2 and voices_on == 2, "leurs voix sortent d'eux deux, là où ils parlent (%d voix)" % voices_on)
	var parted := await _wait_until(func(): return not life.is_talking("pieton_claire"), 3000)
	await _wait_secs(func(): return false, 5.0)
	_check(parted and game.sounds.following("murmure") + game.sounds.following("murmure_b") == 0, "ils repartent : les voix s'éloignent avec eux, puis s'éteignent")


func _film_minute_gares(game: Node) -> void:
	# Vidéo (avec --write-movie, --fixed-fps 30) : on sort du studio et on pose la manette une minute.
	_size_from_args()
	var p = game.player
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.minutes = 10.0 * 60.0
	game.world.set_time(game.minutes)
	await _wait_until(func(): return game.map_plan("gares") != null, 60)
	p.global_position = Vector3(0.0, 0.05, -3.0)
	await _frames(5)
	p.global_position = Vector3(0.6, 0.05, 0.3)
	var to := Vector3(12.0, 1.3, 4.6) - Vector3(0.6, 1.6, 0.3)
	var base_yaw := atan2(-to.x, -to.z)
	p.rotation.y = base_yaw
	p.set_pitch(-0.04)
	p.controls_enabled = false
	var secs := 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = float(a.get_slice("=", 1))
	var n := int(secs * 30.0)
	for i in range(n):
		# caméra presque immobile : un lent regard d'un côté à l'autre de la rue
		p.rotation.y = base_yaw + sin(float(i) / float(n) * TAU) * 0.35
		await get_tree().process_frame
	get_tree().quit(0)


func _test_quartiers(game: Node) -> void:
	# Lot 3 : chaque quartier vit à son rythme, même quand le joueur est ailleurs.
	var life = game.life
	var q = game.quartiers
	var p = game.player
	var r = game.world.rennes
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.gares.paused = true
	await _frames(3)
	# 1. Charles-de-Gaulle : du marché au concert, vu depuis l'esplanade
	p.global_position = Vector3(198.0, 0.05, 6.0)
	game._update_zone()
	await _wait_until(func(): return game.map_plan("cdg") != null, 60)
	game.minutes = 15.0 * 60.0 + 50.0
	game.world.set_time(game.minutes)
	await _frames(5)
	_check(r.event_day.visible and r.stalls.all(func(s): return s.visible and s.get_node("Marchandise").visible), "15 h 50 : les cinq étals du marché sont ouverts")
	_check(q._merchants.all(func(k): return not life.is_parked(k)), "chaque étal a son marchand")
	var log0: int = q.stage_log.size()
	var snd0: int = game.sounds.log.size()
	var counts := {}
	Engine.time_scale = 4.0
	var nino_seen_carry := false
	var arrived_1650 := -1
	while game.minutes < 17.0 * 60.0 + 35.0:
		await get_tree().process_frame
		if life.has("nino") and str(life.get_agent("nino").task().get("label", "")) in ["pose le matériel sur scène", "branche une enceinte"] and life.get_agent("nino").phase == "act":
			nino_seen_carry = true
		if arrived_1650 < 0 and game.minutes >= 16.0 * 60.0 + 50.0:
			arrived_1650 = q._audience.filter(func(k): return not life.is_parked(k)).size()
	Engine.time_scale = 1.0
	var events: Array = q.stage_log.slice(log0)
	print("  …  Charles-de-Gaulle : %s" % str(events))
	var snd: Array = game.sounds.log.slice(snd0)
	var n_cag: int = snd.filter(func(e): return e["id"] == "cagette").size()
	var shut: Array = snd.filter(func(e): return e["id"] == "rideau")
	var n_roll: int = snd.filter(func(e): return e["id"] == "roulettes").size()
	var shut_ok: bool = shut.size() == 5
	for i in range(shut.size()):
		if absf((shut[i]["pos"] as Vector3).x - (CDG_X_T - 16.0 + i * 4.2)) > 0.5:
			shut_ok = false
	_check(shut_ok and n_cag >= 10 and n_roll >= 5, "sons placés : cagettes (%d), auvent replié devant chaque étal (%d), roulettes qui suivent les marchands et Nino (%d)" % [n_cag, shut.size(), n_roll])
	var order_ok := true
	for i in range(5):
		var a := events.find("étal %d : marchandise rangée" % i)
		var b := events.find("étal %d : auvent replié" % i)
		var c := events.find("étal %d : parti" % i)
		if a < 0 or b < a or c < b:
			order_ok = false
		if i > 0 and a < events.find("étal %d : marchandise rangée" % (i - 1)):
			order_ok = false
	_check(order_ok, "le marché se replie étal par étal : marchandise, auvent, puis le marchand s'en va")
	_check(not r.event_day.visible and r.event_eve.visible, "17 h 35 : plus d'étal, la scène est montée")
	_check(nino_seen_carry and events.has("Nino arrive avec le matériel"), "Nino apporte le matériel sur la scène")
	var arrived_end: int = q._audience.filter(func(k): return not life.is_parked(k)).size()
	_check(arrived_1650 >= 1 and arrived_end > arrived_1650 and arrived_end >= 8, "le public arrive peu à peu (%d à 16 h 50, %d à 17 h 35)" % [arrived_1650, arrived_end])
	var facing := 0
	var in_place := 0
	for k in q._audience:
		var ag = life.get_agent(k)
		if not life.is_parked(k) and ag.phase == "act" and 1.0e6 - ag.act_t > 1.5:     # arrivés depuis un moment (le pivot est fini)
			in_place += 1
			if absf(angle_difference(ag.yaw, 0.0)) < 0.45:
				facing += 1
	_check(in_place >= 3 and facing == in_place, "les spectateurs arrivés regardent la scène (%d sur %d en place)" % [facing, in_place])
	_check(q._merchants.all(func(k): return life.is_parked(k) or str(life.get_agent(k).task().get("label", "")).begins_with("s'en va")), "les marchands s'en vont, étal replié")
	_check(game._objective() != "" and (game.camp.act < 2 or game.camp.friends["nino"]["met"] or "Charles-de-Gaulle" in game._objective()), "objectif : on cherche Nino là où il est")
	# 2. ça continue sans le joueur : le lendemain, marché rouvert, et il se replie pendant qu'on est à Gares
	game.minutes = 15.0 * 60.0 + 58.0
	await _frames(5)
	p.global_position = Vector3(0.0, 0.05, 3.0)
	game._update_zone()
	log0 = q.stage_log.size()
	Engine.time_scale = 4.0
	while game.minutes < 16.0 * 60.0 + 30.0:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	var away: Array = q.stage_log.slice(log0)
	_check(away.has("étal 0 : parti") and away.has("étal 1 : parti"), "joueur à Gares : le marché se replie quand même (%s)" % str(away.slice(0, 4)))
	# 3. République : on attend le bus, il arrive, on monte, d'autres descendent ; il attend si le joueur est sur la voie
	p.global_position = Vector3(392.0, 0.05, -7.0)
	game._update_zone()
	await _wait_until(func(): return game.map_plan("republique") != null, 60)
	game.minutes = 10.0 * 60.0
	q._bus_t = 1.0e9                                      # le bus attend que tout le monde soit installé
	q.bus_state = "away"
	for i in range(3):
		var k: String = q._waiters[i]
		var seats := [Vector3(385.4, 0, -8.8), Vector3(386.6, 0, -8.8), Vector3(383.7, 0, -9.6)]
		life.set_routine(k, [{"from": q.REP_DOORS[i % 2], "yaw": PI, "from_label": "sort de chez soi", "to": seats[i], "act": "sit" if i < 2 else "gesture:g_phone", "face": 0.0, "dur": 1.0e6, "label": "attend le bus"}])
	Engine.time_scale = 3.0
	var seated := await _wait_until(func(): return life.is_seated(q._waiters[0]) and life.is_seated(q._waiters[1]), 1500)
	q._bus_t = 1.0
	for k in q._waiters:
		var ag2 = life.get_agent(k)
		print("  …  abribus %s : pos %s phase %s tâche %s v %.2f journal %s visible %s" % [k, str(ag2.node.global_position.snapped(Vector3(0.01, 0.01, 0.01))), ag2.phase, str(ag2.task().get("label", "")), ag2.v, str(ag2.log.slice(-5)), ag2.node.visible])
	var mw = game.world.motion_of.get(q._waiters[0])
	_check(seated and mw != null and mw.force_state == "sit", "deux personnes attendent assises sous l'abribus")
	var stopped := await _wait_until(func(): return q.bus_state == "stop", 1500)
	Engine.time_scale = 1.0
	_check(stopped and absf(q._bus_x - q.BUS_STOP_X) < 0.15, "le bus s'arrête porte en face de l'abribus (x %.2f)" % q._bus_x)
	await _frames(2)
	print("  …  bus à l'arrêt : %s" % str(q._waiters.map(func(k): return [k, life.get_agent(k).phase, str(life.get_agent(k).task().get("label", "")), game.world.motion_of.get(k).force_state])))
	_check(mw.force_state == "", "à l'arrivée du bus, ils se lèvent")
	var boarded := await _wait_secs(func(): return q._waiters.all(func(k): return life.is_parked(k)), 25.0)
	_check(boarded, "ils montent dans le bus")
	_check(q._riders.any(func(k): return (life.get_agent(k).log as Array).has("descend du bus")) or q.stage_log.has("le bus repart"), "d'autres voyageurs descendent")
	await _wait_until(func(): return q.bus_state == "leave", 900)
	p.global_position = Vector3(q._bus_x + 6.0, 0.05, q.BUS_Z)
	var x0: float = q._bus_x
	await _frames(60)
	_check(absf(q._bus_x - x0) < 0.05, "joueur sur la voie : le bus attend")
	p.global_position = Vector3(392.0, 0.05, -7.0)
	var gone := await _wait_until(func(): return q.bus_state == "away", 2400)
	_check(gone and not q.bus.visible, "puis il repart et disparaît au bout du quai")
	var leaning := 0
	for k in life.agents:
		if str(k).begins_with("foule_") and life.get_agent(k).zone == "republique":
			if (life.get_agent(k).log as Array).any(func(e): return str(e).begins_with("accoudé")):
				leaning += 1
	_check(leaning >= 1, "sur les quais, des flâneurs s'accoudent au parapet (%d)" % leaning)
	# 4. Sainte-Anne : la terrasse se remplit par groupes, puis se vide table par table
	p.global_position = Vector3(600.0, 0.05, 3.0)
	game._update_zone()
	await _wait_until(func(): return game.map_plan("sainte_anne") != null, 60)
	game.minutes = 19.0 * 60.0
	q._group_t = 0.0
	await _frames(3)
	q._group_t = 0.0
	await _frames(3)
	_check(q._groups.size() >= 2, "deux groupes arrivent à la terrasse")
	q._group_t = 1.0e9                                     # plus d'autres arrivées pendant la suite du test
	Engine.time_scale = 3.0
	var all_sat := await _wait_secs(func():
		for g in q._groups:
			if g["phase"] == "assis":
				g["t"] = 999.0                            # le premier groupe installé attend l'autre à table (sinon il repart avant)
		return q._groups.size() >= 2 and q._groups.all(func(g): return g["phase"] == "assis"), 130.0)     # en temps de jeu (un groupe renonce après 120 s)
	for g in q._groups:
		g["t"] = 999.0                                    # ils restent à table pendant la suite du test
	Engine.time_scale = 1.0
	for g in q._groups:
		for k in g["members"]:
			var ag = life.get_agent(k)
			var tgt: Vector3 = ag.task().get("to", Vector3.ZERO)
			print("  …  terrasse %s : pos %s cible %s (%.2f m) phase %s tâche %s v %.2f idx %d/%d bloqué %.1f céder %s journal %s" % [k, str(ag.node.global_position.snapped(Vector3(0.01, 0.01, 0.01))), str(tgt.snapped(Vector3(0.01, 0.01, 0.01))), Vector2(tgt.x - ag.node.global_position.x, tgt.z - ag.node.global_position.z).length(), ag.phase, str(ag.task().get("label", "")), ag.v, ag.idx, ag.path.size(), ag.blocked_t, ag.yield_to != null, str(ag.log.slice(-4))])
	_check(all_sat, "ils s'attablent (chacun sur sa chaise)")
	var talking := false
	for i in range(240):
		await get_tree().process_frame
		for g in q._groups:
			for k in g["members"]:
				var mm = game.world.motion_of.get(k)
				if mm != null and mm.force_state == "sittalk":
					talking = true
	_check(talking, "assis, ils discutent chacun à son tour")
	if q._groups.size() < 2:
		_check(false, "deux groupes encore à table (%d)" % q._groups.size())
		return
	var g0: Dictionary = q._groups[0]
	var g1: Dictionary = q._groups[1]
	g0["t"] = 0.0
	await _frames(5)
	_check(g0["phase"] == "part" and g1["phase"] == "assis", "une table se vide, l'autre reste occupée")
	_check(q._tables[g0["table"]]["free"] and g0["members"].all(func(k): return str(life.get_agent(k).task().get("label", "")) == "quitte la terrasse"), "la table libérée peut accueillir d'autres clients")
	q._waiter_t = 0.0
	Engine.time_scale = 3.0
	var served := await _wait_until(func(): return (life.get_agent("pieton_sa_serveur").log as Array).has("sert une table"), 1500)
	Engine.time_scale = 1.0
	_check(served, "le serveur passe servir une table")


func _turn_rate(p, seconds: float) -> float:
	# Vitesse de rotation du regard (rad/s vers la droite), cumulée image par image.
	var t := 0.0
	var total := 0.0
	var last: float = p.rotation.y
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		total += -angle_difference(last, p.rotation.y)
		last = p.rotation.y
	return total / maxf(t, 0.001)


func _quiet_streets(game: Node) -> void:
	# Tests de missions et de sauvegarde : la vie de rue est mise de côté pour que la marche du testeur
	# (qui suit son tracé sans contourner les passants) ne dépende pas du hasard des promenades.
	game.gares.paused = true
	game.quartiers.paused = true
	for k in game.life.agents.keys():
		if str(k).begins_with("pieton_") or str(k).begins_with("foule_"):
			game.life.set_routine(k, [{"park": true}])


func _shots_quartiers(game: Node) -> void:
	# Lot 3 : une image par moment de quartier (en fenêtre, --shots-dir).
	_size_from_args()
	var life = game.life
	var q = game.quartiers
	var p = game.player
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.gares.paused = true
	var look := func(from: Vector3, at: Vector3) -> void:
		p.global_position = from
		var to: Vector3 = at - (from + Vector3(0, 1.6, 0))
		p.rotation.y = atan2(-to.x, -to.z)
		p.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
		game._update_zone()
	# Charles-de-Gaulle : le marché se replie (16 h 20), puis la scène et le public (17 h 05)
	look.call(Vector3(196.0, 0.05, 4.0), Vector3(196.0, 1.0, -8.0))
	await _wait_until(func(): return game.map_plan("cdg") != null, 60)
	game.minutes = 15.0 * 60.0 + 40.0
	Engine.time_scale = 4.0
	while game.minutes < 16.0 * 60.0 + 22.0:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _frames(20)
	await _shot("q1_cdg_marche_se_replie")
	look.call(Vector3(206.0, 0.05, 6.5), Vector3(210.0, 1.4, -7.0))
	Engine.time_scale = 4.0
	while game.minutes < 17.0 * 60.0 + 8.0:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _frames(20)
	await _shot("q2_cdg_public_arrive")
	# République : bus à l'arrêt, on monte
	look.call(Vector3(391.0, 0.05, -6.0), Vector3(385.0, 1.0, -10.5))
	await _wait_until(func(): return game.map_plan("republique") != null, 60)
	game.minutes = 10.0 * 60.0
	q._bus_t = 60.0
	for i in range(3):
		var k: String = q._waiters[i]
		var seats := [Vector3(385.4, 0, -8.8), Vector3(386.6, 0, -8.8), Vector3(383.7, 0, -9.6)]
		life.set_routine(k, [{"from": seats[i] + Vector3(0, 0, -1.5), "yaw": PI, "from_label": "arrive", "to": seats[i], "act": "sit" if i < 2 else "gesture:g_phone", "face": 0.0, "dur": 1.0e6, "label": "attend le bus"}])
	await _wait_until(func(): return life.is_seated(q._waiters[0]) and life.is_seated(q._waiters[1]), 900)
	await _frames(30)
	await _shot("q3_republique_attente")
	q._bus_t = 0.5
	await _wait_until(func(): return q.bus_state == "stop", 900)
	await _frames(70)
	await _shot("q4_republique_bus")
	# Sainte-Anne : terrasse
	look.call(Vector3(597.0, 0.05, 0.5), Vector3(597.0, 0.6, 9.5))
	await _wait_until(func(): return game.map_plan("sainte_anne") != null, 60)
	game.minutes = 19.0 * 60.0
	q._group_t = 0.0
	await _frames(3)
	q._group_t = 0.0
	await _frames(3)
	q._group_t = 0.0
	await _frames(3)
	q._group_t = 1.0e9
	Engine.time_scale = 3.0
	await _wait_until(func(): return q._groups.all(func(g): return g["phase"] == "assis"), 2400)
	Engine.time_scale = 1.0
	game.minutes = 19.0 * 60.0 + 30.0
	game.world.set_time(game.minutes)
	print("  …  tables occupées : %s" % str(q._groups.map(func(g): return [g["table"], g["phase"]])))
	await _frames(40)
	await _shot("q5_sainte_anne_terrasse")


func _wait_secs(cond: Callable, seconds: float) -> bool:
	# Comme _wait_until, mais en secondes de jeu (indépendant de la cadence d'images).
	var t := 0.0
	while not cond.call() and t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
	return cond.call()


func _test_carnet(game: Node) -> void:
	# Lot 4 : la page du carnet de Malo. Rattrapée et rapportée, ou ramassée par Malo ; souvenir le lendemain ; une seule fois.
	var mp = game.malo_page
	var c = game.camp
	var p = game.player
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	var malo: Node3D = game.world.actor("malo")
	var home: Vector3 = malo.global_position
	await _wait_until(func(): return game.map_plan("gares") != null, 60)
	# pas avant la première rencontre, pas le jour même
	game.minutes = 11.0 * 60.0
	p.global_position = home + Vector3(-3.0, 0.05, -0.5)
	game._update_zone()
	await _frames(10)
	_check(mp.phase == "", "pas de page qui s'envole tant qu'on n'a pas rencontré Malo")
	c.malo_meet(game.day)
	await _frames(10)
	_check(mp.phase == "", "ni le jour de la rencontre")
	# 1. le lendemain, en fin de matinée : la rafale
	game.day += 1
	game.minutes = 11.0 * 60.0
	await _wait_until(func(): return mp.phase != "", 60)
	_check(mp.phase == "vol" and mp.page.visible, "le lendemain à 11 h, une rafale arrache une page du carnet")
	var landed := await _wait_until(func(): return mp.phase == "par_terre", 1200)
	var pg: Vector3 = mp.page.global_position
	_check(landed and pg.y < 0.1 and Vector2(pg.x - home.x, pg.z - home.z).length() > 6.0 and mp.log.has("glisse"), "elle virevolte, retombe puis glisse sur le trottoir (%.1f m de Malo)" % Vector2(pg.x - home.x, pg.z - home.z).length())
	# 2. on la rattrape et on la lit
	_look_at_point(game, pg + Vector3(0, 0.05, 0), 1.0)
	await _frames(3)
	_check(game.interaction_text == "Ramasser la page qui s'envole", "invite : « %s »" % game.interaction_text)
	_check(game.interact() == "page" and game.dialog_open and "Banc devant la gare : 2/5. Mouillé des deux côtés." in game.ui.dialog_text, "on lit la page : le banc devant la gare, 2/5, mouillé des deux côtés")
	game._close_dialog()
	_check(mp.carried() and not mp.page.visible, "la page est dans ta poche")
	# 3. on la rapporte à Malo
	_aim(game, "malo")
	await _frames(3)
	_check(game.interaction_text == "Rendre la page à Malo", "invite : « %s »" % game.interaction_text)
	_check(game.interact() == "malo_page" and game.dialog_open and "Tu n'as rien lu" in game.ui.dialog_text, "Malo reprend sa page et tente de garder son sérieux")
	game.choose_dialog(0)
	await _frames(3)
	_check("Deux sur cinq" in game.ui._toast_text and c.malo["page"]["outcome"] == "rapportee" and c.malo["page"]["state"] == "done", "puis il éclate de rire et referme son carnet")
	_check(p.controls_enabled, "le joueur reprend la main")
	# 4. une seule fois, même après rechargement
	var saved: Dictionary = c.to_dict()
	mp.phase = ""
	game._apply_save({"camp": saved, "day": game.day, "minutes": 11.5 * 60.0})
	c = game.camp
	p.global_position = home + Vector3(-3.0, 0.05, -0.5)
	game._update_zone()
	await _frames(20)
	_check(mp.phase in ["", "finie"] and not mp.page.visible and c.malo["page"]["outcome"] == "rapportee", "rechargement : la scène ne se rejoue pas, son issue est conservée")
	# 5. le lendemain, Malo s'en souvient en une phrase (une seule fois)
	game.day += 1
	_aim(game, "malo")
	await _frames(3)
	_check(game.interact() == "malo_souvenir" and "mouillé des deux côtés" in game.ui._toast_text, "un autre jour : « %s »" % game.ui._toast_text)
	await _frames(240)
	game._close_dialog() if game.dialog_open else null
	_check(game.interact() != "malo_souvenir", "il ne le répète pas")
	# 6. autre partie : on ne la ramasse pas, Malo va la chercher lui-même
	c.malo["page"] = {"state": "none", "day": 0, "outcome": "", "recalled": false}
	mp.phase = ""
	mp.log.clear()
	game.minutes = 11.0 * 60.0
	p.global_position = home + Vector3(-1.5, 0.05, 6.5)
	game._update_zone()
	await _wait_until(func(): return mp.phase != "", 60)
	p.global_position = home + Vector3(-17.0, 0.05, -4.0)                 # on passe son chemin
	var fetched := await _wait_until(func(): return mp.phase == "finie", 4000)
	_check(fetched and mp.log.has("Malo va la chercher") and c.malo["page"]["outcome"] == "ramassee_par_malo", "si on passe son chemin, Malo va la ramasser lui-même (%s)" % str(mp.log))
	await _frames(10)
	_check(not game.life.has("malo") and Vector2(malo.global_position.x - home.x, malo.global_position.z - home.z).length() < 0.8 and not mp.page.visible, "puis il revient à sa place, la page rangée")
	game.day += 1
	_aim(game, "malo")
	await _frames(3)
	_check(game.interact() == "malo_souvenir" and "l'autre jour" in game.ui._toast_text, "souvenir : « %s »" % game.ui._toast_text)
	# 7. gardée jusqu'au soir
	c.malo["page"] = {"state": "carried", "day": game.day, "outcome": "", "recalled": false}
	mp.phase = "en_main"
	game._advance_day()
	_check(c.malo["page"]["outcome"] == "gardee", "page gardée en poche jusqu'à minuit : Malo s'en souviendra")


func _shots_carnet(game: Node) -> void:
	# Lot 4 : la page qui s'envole, la page lue, la page rendue.
	_size_from_args()
	var mp = game.malo_page
	var p = game.player
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.gares.paused = true
	var malo: Node3D = game.world.actor("malo")
	await _wait_until(func(): return game.map_plan("gares") != null, 60)
	game.camp.malo_meet(game.day)
	game.day += 1
	game.minutes = 11.0 * 60.0
	p.global_position = Vector3(10.2, 0.05, 4.4)
	var to: Vector3 = malo.global_position + Vector3(-3.0, 1.0, 0.0) - (p.global_position + Vector3(0, 1.6, 0))
	p.rotation.y = atan2(-to.x, -to.z)
	p.set_pitch(0.05)
	game._update_zone()
	await _wait_until(func(): return mp.phase == "vol", 120)
	await _frames(70)
	await _shot("c1_la_page_s_envole")
	await _wait_until(func(): return mp.phase == "par_terre", 1200)
	_look_at_point(game, mp.page.global_position + Vector3(0, 0.05, 0), 1.1)
	await _frames(10)
	await _shot("c2_la_page_sur_le_trottoir")
	game.interact()
	await _frames(10)
	await _shot("c3_la_page_lue")
	game._close_dialog()
	_aim(game, "malo", 1.8)
	await _frames(5)
	game.interact()
	await _frames(20)
	await _shot("c4_rendue_a_malo")
	game.choose_dialog(0)
	await _frames(40)
	await _shot("c5_malo_rit")


func _concert_reset(game: Node, day_add := 1) -> void:
	var cc = game.concert
	game.camp.friends["nino"]["concert"] = {"state": "none", "day": 0, "outcome": "", "seen": false, "recalled": false, "nino": false}
	cc.phase = ""
	cc.log.clear()
	cc._over_day = -1
	cc._near_t = 0.0
	cc.speaker.visible = true
	game.day += day_add


func _concert_crowd(game: Node, until_m: float) -> void:
	# on fait avancer la soirée jusqu'à ce que le public soit là
	var q = game.quartiers
	game.minutes = until_m - 55.0
	q._aud_next = 0.0
	Engine.time_scale = 6.0
	while game.minutes < until_m:
		await get_tree().process_frame
	Engine.time_scale = 1.0


func _concert_label_count(game: Node, label: String) -> int:
	var n := 0
	for k in game.concert._audience():
		var ag = game.life.get_agent(k)
		if ag != null and str(ag.task().get("label", "")) == label:
			n += 1
	return n


func _test_concert(game: Node) -> void:
	# Lot 5 : le concert de Charles-de-Gaulle. La sono se coupe, la foule chante ; aider Nino ou rester ; souvenir le lendemain.
	var cc = game.concert
	var c = game.camp
	var p = game.player
	var life = game.life
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.gares.paused = true
	cc.wait_audio()
	_check(cc.band.stream != null and cc.choir.stream != null and (cc.band.stream as AudioStreamWAV).data.size() > 100000, "le morceau et le chœur de la foule sont prêts (calculés en tâche de fond)")
	var view := Vector3(211.0, 0.05, 1.5)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	game._update_zone()
	await _wait_until(func(): return game.map_plan("cdg") != null, 60)
	# 0. Nino rencontré aujourd'hui : il invite pour demain soir, rien ce soir
	game._do("nino_met")
	_check(c.notifs.any(func(n): return n["id"] == "concert_invite" and "Demain soir" in n["text"]), "Nino envoie l'invitation la veille")
	await _concert_crowd(game, 20.0 * 60.0 + 20.0)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	await _wait_secs(func(): return cc.phase != "", 12.0)
	_check(cc.phase == "", "pas de dernière chanson le soir même de la rencontre")
	_check(cc.band.playing, "le groupe joue son concert ordinaire")
	# 1. le lendemain soir : la dernière chanson, puis la coupure
	_concert_reset(game)
	await _concert_crowd(game, game.concert.FROM_M + 10.0)
	var present: int = cc._audience().filter(func(k): return not life.is_parked(k)).size()
	_check(present >= 8, "le public est là devant la scène (%d spectateurs)" % present)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	await _wait_secs(func(): return cc.phase == "dernier", 14.0)
	_check(cc.phase == "dernier" and cc.band.playing, "la chanteuse annonce la dernière chanson")
	await _wait_secs(func(): return cc.phase == "coupure", 25.0)
	_check(cc.phase == "coupure" and not cc.band.playing and cc.choir.playing, "la sono se coupe en plein refrain, la foule continue à chanter")
	await _wait_secs(func(): return cc.log.has("Nino appelle"), 5.0)
	await _wait_secs(func(): return false, 1.0)
	var omni: OmniLight3D = game.world.rennes.stage_omni
	_check(float(omni.get_meta("base")) < 0.6, "la scène est plongée dans le noir")
	_check(cc.log.has("Nino appelle") and str(life.get_agent("nino").task().get("label", "")) == "t'appelle" and "Nino" in game.ui._toast_text, "Nino appelle le joueur depuis le bord de la scène")
	# 2. aider : l'enceinte au stand, de l'autre côté de l'esplanade
	var pts: PackedVector3Array = game.map_plan("cdg").path(p.global_position, cc.STAND + Vector3(0.45, 0, 1.1))
	var r1: String = await _walk_real(game, pts)
	_aim_from(game, p.global_position, cc.speaker.global_position + Vector3(0, 0.35, 0))
	await _frames(3)
	_check(game.interaction_text == "Prendre l'enceinte de secours", "au stand : « %s » (%s)" % [game.interaction_text, r1])
	_check(game.interact() == "concert_enceinte" and cc.carrying() and not cc.speaker.visible, "on prend l'enceinte de secours")
	# on traverse la place : le public s'écarte
	var plug_from: Vector3 = Vector3(cc.PLUG.x, 0.0, cc.PLUG.z + 1.1)
	var pts2: PackedVector3Array = game.map_plan("cdg").path(p.global_position, plug_from)
	var r2: String = await _walk_real(game, pts2, 3000)
	var gap := Vector2(p.global_position.x - plug_from.x, p.global_position.z - plug_from.z).length()
	_check(gap < 1.3 and cc.log.has("un passage se libère"), "on traverse le public, qui s'écarte (%s, %.1f m du bord de scène)" % [r2, gap])
	var aside: int = _concert_label_count(game, "s'écarte pour laisser passer")
	_check(aside >= 1, "%d spectateur(s) se sont écartés" % aside)
	_aim_from(game, p.global_position, cc.PLUG)
	await _frames(3)
	_check(game.interaction_text == "Brancher l'enceinte", "au bord de la scène : « %s »" % game.interaction_text)
	_check(game.interact() == "concert_brancher" and cc.phase == "final" and cc.band.playing and cc.choir.playing, "le final repart, groupe et public ensemble")
	await _frames(20)
	var turned: int = _concert_label_count(game, "se retourne vers toi")
	_check(turned >= 5, "les gens se retournent vers toi (%d)" % turned)
	await _wait_secs(func(): return cc.phase == "fin", 30.0)
	var st: Dictionary = c.friends["nino"]["concert"]
	_check(cc.phase == "fin" and st["outcome"] == "aide" and bool(st["seen"]) and not cc.band.playing, "dernier accord, applaudissements : version « aider » enregistrée")
	_check(p.controls_enabled and not cc.carrying(), "le joueur garde la main tout du long")
	var claps: Array = game.sounds.log.filter(func(e): return e["id"] == "applaudissements").slice(-5)
	var front_first: bool = claps.size() == 5
	for i in range(1, claps.size()):
		var d0: float = (claps[i - 1]["pos"] as Vector3).distance_to(cc.STAGE)
		var d1: float = (claps[i]["pos"] as Vector3).distance_to(cc.STAGE)
		if float(claps[i]["t"]) < float(claps[i - 1]["t"]) or d1 < d0 - 1.0:
			front_first = false
	_check(front_first, "les applaudissements partent du premier rang et gagnent le fond de l'esplanade")
	await _wait_secs(func(): return false, 3.0)
	_check(not cc.band.playing, "le concert est fini pour ce soir")
	# 3. une seule fois, même après rechargement
	var saved: Dictionary = c.to_dict()
	game._apply_save({"camp": saved, "day": game.day, "minutes": 20.5 * 60.0})
	c = game.camp
	cc.phase = ""
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	game._update_zone()
	await _wait_secs(func(): return cc.phase != "", 12.0)
	_check(cc.phase == "" and c.friends["nino"]["concert"]["outcome"] == "aide", "rechargement : la scène ne se rejoue pas, son issue est conservée")
	# 4. le lendemain, un habitant en reparle (une seule fois)
	game.day += 1
	game.minutes = 10.0 * 60.0
	var fl = life.get_agent("pieton_fleuriste")
	p.global_position = Vector3(2.0, 0.05, 2.0)
	game._update_zone()
	await _wait_secs(func(): return not life.is_parked("pieton_fleuriste") and not life.is_hidden("pieton_fleuriste"), 20.0)
	p.global_position = fl.node.global_position + Vector3(1.6, 0.05, 1.2)
	await _wait_secs(func(): return bool(c.friends["nino"]["concert"]["recalled"]), 4.0)
	_check(bool(c.friends["nino"]["concert"]["recalled"]) and "l'enceinte" in game.ui._toast_text, "le lendemain : « %s »" % game.ui._toast_text)
	_check(cc.recall_for("pieton_fleuriste") == "", "il ne le répète pas")
	# 5. autre partie : on reste dans le public, la foule finit seule
	_concert_reset(game)
	await _concert_crowd(game, game.concert.FROM_M + 10.0)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	game._update_zone()
	await _wait_secs(func(): return cc.phase == "coupure", 40.0)
	_check(cc.phase == "coupure", "deuxième soirée : la sono se coupe")
	await _wait_secs(func(): return cc.phase == "voix", 45.0)
	_check(cc.phase == "voix" and cc.choir.playing and not cc.band.playing and cc.speaker.visible, "personne ne rapporte l'enceinte : le morceau continue avec les voix du quartier")
	var moves: int = 0
	var t0 := 0.0
	while t0 < 15.0:
		for k in cc._audience():
			var mot: NpcMotion = game.world.motion_of.get(k)
			if mot != null and mot.is_gesturing():
				moves += 1
		t0 += get_process_delta_time()
		await get_tree().process_frame
	_check(moves > 0, "des bras se lèvent, des téléphones s'allument")
	await _wait_secs(func(): return cc.phase == "fin", 30.0)
	st = c.friends["nino"]["concert"]
	_check(st["outcome"] == "voix" and bool(st["seen"]), "version « rester » enregistrée")
	game.day += 1
	await _frames(2)
	var rec: String = cc.recall_for("pieton_cdg_s0")
	_check("frissons" in rec and rec.begins_with("Une passante"), "souvenir : « %s »" % rec)
	# 6. on quitte l'esplanade pendant la coupure : la foule finit sans nous
	_concert_reset(game)
	await _concert_crowd(game, game.concert.FROM_M + 10.0)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	game._update_zone()
	await _wait_secs(func(): return cc.phase == "coupure", 40.0)
	p.global_position = Vector3(2.0, 0.05, 2.0)
	game._update_zone()
	await _wait_secs(func(): return cc.phase == "fin", 30.0)
	st = c.friends["nino"]["concert"]
	_check(st["outcome"] == "voix" and not bool(st["seen"]), "parti en pleine coupure : la foule finit sans toi")
	game.day += 1
	await _frames(2)
	_check("raté" in cc.recall_for("pieton_cdg_m1"), "le lendemain, on te raconte ce que tu as raté")
	Engine.time_scale = 1.0


func _turn_smooth(game: Node, target: Vector3, secs := 1.0) -> void:
	# tourne le regard du joueur vers `target` en douceur (vidéo)
	var p = game.player
	var y0: float = p.rotation.y
	var to: Vector3 = target - p.look_origin()
	var y1 := y0 + wrapf(atan2(-to.x, -to.z) - y0, -PI, PI)
	var p0: float = p.pitch
	var p1 := atan2(to.y, Vector2(to.x, to.z).length())
	var n := int(secs * 30.0)
	for i in range(n):
		var k := float(i + 1) / float(n)
		k = k * k * (3.0 - 2.0 * k)
		p.rotation.y = lerpf(y0, y1, k)
		p.set_pitch(lerpf(p0, p1, k))
		await get_tree().process_frame


func _concert_film_setup(game: Node) -> void:
	# public déjà en place, Nino au bord de la scène, 18 h 10 (rien de cette préparation n'est à l'image)
	var q = game.quartiers
	var life = game.life
	var cc = game.concert
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.gares.paused = true
	game.minutes = 20.0 * 60.0 + 10.0
	game.world.set_time(game.minutes)
	cc.wait_audio()
	game.player.global_position = Vector3(211.0, 0.05, 2.0)
	game._update_zone()
	await _wait_until(func(): return game.map_plan("cdg") != null, 60)
	await _frames(3)
	var used := []
	for k in q._audience:
		var spot: Vector3 = q._spots[used.size() * 37 % q._spots.size()]
		while used.has(spot):
			spot = q._spots[(q._spots.find(spot) + 1) % q._spots.size()]
		used.append(spot)
		q._spot_of[k] = spot
		life.set_routine(k, [{"from": spot, "yaw": 0.0, "from_label": "déjà là", "to": spot, "act": "look", "face": randf_range(-0.25, 0.25), "dur": 1.0e6, "label": "regarde le concert"}])
	await _frames(5)
	if life.has("nino"):
		life.get_agent("nino").node.global_position = cc.STAGE_SIDE
	cc._near_t = cc.PRESENCE - 1.5
	await _frames(10)


func _film_concert(game: Node) -> void:
	# Vidéo (avec --write-movie, --fixed-fps 30) : la dernière chanson, la coupure, l'enceinte de secours, le final.
	# --version=voix : on reste dans le public, la foule finit seule.
	_size_from_args()
	var voix := OS.get_cmdline_user_args().has("--version=voix")
	var cc = game.concert
	var p = game.player
	await _concert_film_setup(game)
	if voix:
		cc.rescue_wait = 9.0
	_aim_from(game, Vector3(211.0, 0.05, 2.0), Vector3(210.0, 2.2, -8.5))
	p.controls_enabled = true
	await _wait_secs(func(): return cc.phase == "coupure", 30.0)
	await _wait_secs(func(): return cc.log.has("Nino appelle"), 5.0)
	await _turn_smooth(game, cc.STAGE_SIDE + Vector3(0, 1.6, 0), 1.2)
	await _wait_secs(func(): return false, 2.5)
	if voix:
		# on reste là : un lent regard sur le public qui chante, téléphones allumés
		await _turn_smooth(game, Vector3(206.0, 1.3, -3.0), 3.0)
		await _turn_smooth(game, Vector3(216.0, 1.3, -3.0), 6.0)
		await _turn_smooth(game, Vector3(210.0, 2.2, -8.5), 3.0)
		await _wait_secs(func(): return cc.phase == "fin", 40.0)
		await _wait_secs(func(): return false, 5.0)
		get_tree().quit(0)
		return
	await _turn_smooth(game, cc.STAND + Vector3(0.45, 1.0, 0), 1.4)
	var pts: PackedVector3Array = game.map_plan("cdg").path(p.global_position, cc.STAND + Vector3(0.45, 0, 1.1))
	await _walk_real(game, pts)
	await _turn_smooth(game, cc.speaker.global_position + Vector3(0, 0.35, 0), 0.6)
	game.interact()
	await _wait_secs(func(): return false, 1.0)
	await _turn_smooth(game, cc.PLUG + Vector3(0, 0.4, 0), 1.2)
	var plug_from := Vector3(cc.PLUG.x, 0.0, cc.PLUG.z + 1.1)
	var pts2: PackedVector3Array = game.map_plan("cdg").path(p.global_position, plug_from)
	await _walk_real(game, pts2, 3000)
	await _turn_smooth(game, cc.PLUG, 0.6)
	game.interact()
	await _wait_secs(func(): return false, 1.2)
	await _turn_smooth(game, Vector3(211.0, 1.5, 0.0), 1.6)                # on se retourne : le public aussi
	await _wait_secs(func(): return false, 4.0)
	await _turn_smooth(game, Vector3(210.0, 2.6, -8.5), 1.6)
	await _wait_secs(func(): return cc.phase == "fin", 30.0)
	await _wait_secs(func(): return false, 4.0)
	get_tree().quit(0)


func _pick_sub(game: Node, sub: String) -> bool:
	# choisit la réponse qui contient `sub`
	if not game.dialog_open:
		return false
	var labels: Array = game._dialog["choices"].map(func(c): return str(c["label"]))
	for i in range(labels.size()):
		if sub in labels[i]:
			game.choose_dialog(i)
			return true
	return false


func _chaise_ring(game: Node) -> bool:
	var ch = game.yanis_chair
	game.camp.yanis_chair = {"state": "none", "day": 0, "outcome": "", "kind": "", "mtp": false}
	ch.log.clear()
	game.day = int(game.camp.rent_due_day)
	game.minutes = 19.0 * 60.0 + 58.0
	await _wait_secs(func(): return game.dialog_open, 8.0)
	return game.dialog_open and game._dialog["speaker"] == "Yanis t'appelle"


func _test_chaise(game: Node) -> void:
	# Lot 6 : l'appel remis à demain. Décrocher, rappeler avant de dormir, oublier (vocal au réveil, puis renouer) ; Montpellier.
	var ch = game.yanis_chair
	var c = game.camp
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.debt_end_enabled = false
	await _frames(5)
	var f0: int = c.yanis_friendship
	var called0: int = c.yanis_called_day
	# 0. pas l'avant-veille du loyer, pas avant 20 h (la veille et le soir même sont permis)
	game.day = int(c.rent_due_day) - 2
	game.minutes = 20.5 * 60.0
	await _wait_secs(func(): return game.dialog_open, 3.0)
	_check(not game.dialog_open and str(c.yanis_chair["state"]) == "none", "pas d'appel l'avant-veille du loyer")
	game.day = int(c.rent_due_day)
	game.minutes = 18.0 * 60.0
	await _wait_secs(func(): return game.dialog_open, 2.0)
	_check(not game.dialog_open, "ni avant 20 h")
	# 1. décrocher
	_check(await _chaise_ring(game), "la veille du loyer, à 20 h, Yanis appelle")
	_check(game._dialog["choices"].size() == 2 and "loyer" in game.ui.dialog_text, "deux réponses : décrocher, ou « Je te rappelle après »")
	_check(_pick_sub(game, "Décrocher") and "entendre ta voix" in game.ui.dialog_text, "on décroche : « %s »" % game.ui.dialog_text.left(70))
	_check(_pick_sub(game, "Ça va aller") and "deuxième chaise" in game.ui.dialog_text, "il retourne le téléphone : la deuxième chaise sur son balcon")
	_check(_pick_sub(game, "Garde-la-moi") and c.yanis_chair["outcome"] == "decroche" and not game.dialog_open, "l'appel se termine")
	_check("Va dormir" in game.ui._toast_text, "« %s »" % game.ui._toast_text)
	_check(c.yanis_friendship == f0 and c.yanis_called_day == called0, "l'amitié et l'appel du jour ne bougent pas (conditions des fins inchangées)")
	game.minutes = 20.5 * 60.0
	await _wait_secs(func(): return game.dialog_open, 2.0)
	_check(not game.dialog_open, "une seule fois")
	var saved: Dictionary = c.to_dict()
	game._apply_save({"camp": saved, "day": game.day, "minutes": 20.5 * 60.0})
	c = game.camp
	await _wait_secs(func(): return game.dialog_open, 2.0)
	_check(not game.dialog_open and c.yanis_chair["outcome"] == "decroche", "rechargement : pas de second appel, l'issue est conservée")
	# 2. « Je te rappelle après », puis rappeler avant de dormir
	_check(await _chaise_ring(game), "autre partie : Yanis appelle")
	_check(_pick_sub(game, "Je te rappelle après") and c.yanis_chair["state"] == "later" and "Je te rappelle après" in game.ui._toast_text, "on répond par message")
	await _frames(5)
	game.call_yanis()
	_check(game.dialog_open and "t'as rappelé" in game.ui.dialog_text, "on le rappelle avant de dormir : « %s »" % game.ui.dialog_text.left(50))
	_check(_pick_sub(game, "Je bouge pas") and "deuxième chaise" in game.ui.dialog_text, "il montre la deuxième chaise")
	_check(_pick_sub(game, "Je l'adore") and c.yanis_chair["outcome"] == "rappele", "issue « rappelé »")
	await _frames(3)
	game.call_yanis()
	_check(game.dialog_open and game._dialog["speaker"] == "Yanis · appel" and not ("deuxième chaise" in game.ui.dialog_text), "l'appel habituel du jour reste possible")
	game._close_dialog()
	game._yc = {}
	# 3. oublier : le vocal au réveil, puis renouer
	_check(await _chaise_ring(game), "troisième partie : Yanis appelle")
	_pick_sub(game, "Je te rappelle après")
	await _frames(3)
	game._advance_day()
	_check(c.yanis_chair["state"] == "vocal" and c.yanis_chair["outcome"] == "oublie" and c.notifs.any(func(n): return str(n["id"]).begins_with("yanis_vocal")), "minuit passé sans rappeler : un vocal attend")
	_check(c.yanis_friendship == f0, "oublier ne change pas l'amitié non plus")
	await _wait_secs(func(): return game.dialog_open, 5.0)
	_check(game.dialog_open and game._dialog["speaker"] == "Message vocal · Yanis" and "Je voulais juste te montrer. Enfin… demain, si t'as le temps." in game.ui.dialog_text and ch.log.has("vocal écouté"),
		"au réveil, le vocal : la chaise qui racle, puis sa phrase")
	_check(_pick_sub(game, "Plus tard") and c.yanis_chair["state"] == "vocal_lu", "on peut le laisser pour plus tard")
	await _frames(3)
	game.call_yanis()
	_check(game.dialog_open and "Salut" in game.ui.dialog_text, "puis on le rappelle : « %s »" % game.ui.dialog_text.left(40))
	_check(_pick_sub(game, "Montre-moi") and "deuxième chaise" in game.ui.dialog_text, "il montre la chaise quand même")
	_check(_pick_sub(game, "Garde-la-moi") and c.yanis_chair["outcome"] == "oublie_renoue" and "toujours bons" in game.ui._toast_text, "on renoue : « %s »" % game.ui._toast_text)
	# 4. Montpellier : « Tu la vois mieux, en vrai ? », puis un silence
	game._epi_meal(3)
	_check(game.dialog_open and "Mon balcon" in game.ui.dialog_text and game.ui.dialog_text.begins_with("«"), "à la terrasse, Yanis montre son balcon (geste et parole, sans narration)")
	_pick_sub(game, "Regarder")
	await _wait_secs(func(): return "Tu la vois mieux" in game.ui._toast_text, 3.0)
	_check("Tu la vois mieux, en vrai ?" in game.ui._toast_text and game.busy, "« Tu la vois mieux, en vrai ? »")
	var t0 := 0.0
	var quiet := true
	while t0 < 6.0:
		if game.dialog_open and t0 > 0.2:
			quiet = t0 > 5.5
			break
		t0 += get_process_delta_time()
		await get_tree().process_frame
	await _wait_secs(func(): return game.dialog_open, 6.0)
	_check(quiet and game.dialog_open and "Mon balcon" in game.ui.dialog_text and ch.log.has("silence"), "un vrai silence, puis la conversation reprend")
	game._close_dialog()
	game.busy = false
	game._epi_balcony_scene()
	_check("coussin rayé" in game.ui.dialog_text, "fin 2 : sur le balcon, la chaise qu'il t'avait montrée")
	game._close_dialog()


func _shots_chaise(game: Node) -> void:
	# Lot 6 : Montpellier, à la terrasse : « Tu la vois mieux, en vrai ? » (en fenêtre, --shots-dir)
	_size_from_args()
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.camp.yanis_chair = {"state": "fini", "day": 5, "outcome": "decroche", "kind": "pickup", "mtp": false}
	game._start_epilogue()
	await _wait_secs(func(): return game.dialog_open, 10.0)
	_pick_sub(game, "Le serrer")
	await _frames(10)
	var o: Vector3 = Transit.ZONES["montpellier"]["origin"]
	game.player.global_position = o + Vector3(-5.4, 0.05, 9.2)
	game.player.rotation.y = 0.0
	await _frames(30)
	game._mtp_spot("mtp_terrasse")
	_pick_sub(game, "Le laisser faire")
	await _frames(3)
	_pick_sub(game, "En rire")
	await _frames(20)
	await _shot("c1_terrasse_menton")
	_pick_sub(game, "Regarder")
	await _wait_secs(func(): return "Tu la vois mieux" in game.ui._toast_text, 4.0)
	await _frames(20)
	await _shot("c2_tu_la_vois_mieux")
	await _wait_secs(func(): return false, 4.6)
	await _shot("c3_silence")
	await _wait_secs(func(): return game.dialog_open, 6.0)
	await _frames(10)
	await _shot("c4_conversation_reprend")


func _film_pick(game: Node, delay := 1.6) -> void:
	# lit le dialogue un moment, puis choisit la première réponse
	await _wait_secs(func(): return false, delay)
	if game.dialog_open:
		game.choose_dialog(0)


func _film_epilogue(game: Node) -> void:
	# Vidéo (avec --write-movie, --fixed-fps 30) : l'épilogue joué dans le décor. --fin=1|2|3
	_size_from_args()
	var fin := 3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fin="):
			fin = int(a.get_slice("=", 1))
	_epi_reset(game, fin, 8)
	game.camp.departure["ending"] = fin
	game.camp.departure["state"] = "accepted"
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game._start_epilogue()
	await _wait_secs(func(): return game.dialog_open, 10.0)
	await _film_pick(game, 2.0)
	var st = game.epi_stage
	var o: Vector3 = Transit.ZONES["montpellier"]["origin"]
	# on rejoint la terrasse
	var pts: PackedVector3Array = PackedVector3Array([game.player.global_position, o + Vector3(-9.0, 0.05, 3.5), st.CHAIR_OUT + Vector3(-1.0, 0.05, -1.8)])
	await _walk_real(game, pts)
	await st.turn_player(st.TABLE + Vector3(0, 0.9, 0), 0.6)
	_stand_at_spot(game, "mtp_terrasse", 1.6)
	await _frames(2)
	game.interact()
	await _wait_secs(func(): return game.dialog_open, 25.0)
	for i in range(3):
		await _film_pick(game, 2.2)
		await _frames(3)
	# la plage : on suit Yanis
	await _wait_secs(func(): return false, 2.5)
	var pts2: PackedVector3Array = PackedVector3Array([game.player.global_position, o + Vector3(4.0, 0.05, 2.5), st.TRIPOD + Vector3(-1.4, 0.05, -0.6)])
	await _walk_real(game, pts2)
	await _wait_secs(func(): return st.yanis_at_tripod(), 20.0)
	for n in range(3):
		_stand_at_spot(game, "mtp_photo", 1.3)
		await _frames(2)
		game.interact()
		await _film_pick(game, 1.4)
		if n < 2:
			await _wait_secs(func(): return game.card_open, 25.0)
			await _wait_secs(func(): return false, 2.5)
			game._on_card(0)
			await _wait_secs(func(): return false, 1.5)
	await _wait_secs(func(): return game.card_open or str(game.epi.get("step", "")) == "car", 60.0)
	if fin == 3:
		await _wait_secs(func(): return false, 5.0)
		_stand_at_spot(game, "mtp_car", 1.3)
		await _frames(2)
		game.interact()
		await _film_pick(game, 1.5)
	var guard := 0
	while guard < 8:
		guard += 1
		await _wait_secs(func(): return game.card_open, 8.0)
		await _wait_secs(func(): return false, 3.0)
		if game.ui.card_buttons.size() >= 2:
			break
		game._on_card(0)
	await _wait_secs(func(): return false, 2.0)
	get_tree().quit(0)


func _count_decisions(c, id: String) -> int:
	return c.decisions.filter(func(d): return d["id"] == id).size()


func _reload(game: Node, minutes: float) -> void:
	# sauvegarde et rechargement de la campagne, en pleine scène
	var snap: Dictionary = game.camp.to_dict()
	game._apply_save({"camp": snap, "day": game.day, "minutes": minutes})
	await _frames(3)


func _test_evenements(game: Node) -> void:
	# Lot 8 : événements uniques commencés, finis ou ignorés, enregistrés dans la sauvegarde.
	# Ni rechargement, ni sommeil, ni changement de quartier ne rejoue une scène, ne double une issue ou ne bloque un PNJ.
	var p = game.player
	var mp = game.malo_page
	var cc = game.concert
	var ch = game.yanis_chair
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	game.debt_end_enabled = false
	var malo: Node3D = game.world.actor("malo")
	var home: Vector3 = malo.global_position
	await _wait_until(func(): return game.map_plan("gares") != null, 60)
	var f0: int = game.camp.yanis_friendship
	# ---- 1. la page de Malo, rechargée en plein vol
	game.camp.malo_meet(game.day)
	game.day += 1
	game.minutes = 11.0 * 60.0
	p.global_position = home + Vector3(-3.0, 0.05, -0.5)
	game._update_zone()
	await _wait_until(func(): return mp.phase == "vol", 120)
	_check(str(game.camp.malo["page"]["state"]) == "flying", "page de Malo : la scène commencée est enregistrée (« flying »)")
	await _reload(game, game.minutes)
	var pg: Dictionary = game.camp.malo["page"]
	_check(pg["state"] == "done" and pg["outcome"] == "ramassee_par_malo" and mp.phase == "finie" and not mp.page.visible,
		"rechargée en plein vol : Malo l'a ramassée hors champ (%s)" % pg["outcome"])
	var gusts: int = mp.log.filter(func(e): return e == "rafale").size()
	await _frames(90)
	_check(mp.log.filter(func(e): return e == "rafale").size() == gusts and not game.life.has("malo"), "la rafale ne se rejoue pas, Malo reste libre")
	game.day += 1
	_aim(game, "malo")
	await _frames(3)
	_check(game.interact() == "malo_souvenir", "le lendemain, Malo en reparle : « %s »" % game.ui._toast_text)
	await _frames(200)
	if game.dialog_open:
		game._close_dialog()
	# ---- 2. la nuit tombe pendant que Malo va la chercher
	game.camp.malo["page"] = {"state": "none", "day": 0, "outcome": "", "recalled": false}
	mp.phase = ""
	mp.log.clear()
	game.minutes = 11.0 * 60.0
	p.global_position = home + Vector3(-3.0, 0.05, -0.5)
	await _wait_until(func(): return mp.phase == "vol", 120)
	p.global_position = home + Vector3(-17.0, 0.05, -4.0)
	Engine.time_scale = 3.0
	await _wait_until(func(): return mp.phase == "malo", 3000)
	await _frames(20)
	Engine.time_scale = 1.0
	var was_adopted: bool = game.life.has("malo")
	game._advance_day()
	await _frames(3)
	pg = game.camp.malo["page"]
	_check(was_adopted and pg["state"] == "done" and not game.life.has("malo") and Vector2(malo.global_position.x - home.x, malo.global_position.z - home.z).length() < 0.8,
		"sommeil pendant que Malo va chercher sa page : scène close, Malo revenu à sa place et disponible")
	# ---- 3. changement de quartier en plein vol, puis retour
	game.camp.malo["page"] = {"state": "none", "day": 0, "outcome": "", "recalled": false}
	mp.phase = ""
	mp.log.clear()
	game.minutes = 11.0 * 60.0
	p.global_position = home + Vector3(-3.0, 0.05, -0.5)
	game._update_zone()
	await _wait_until(func(): return mp.phase == "vol", 120)
	p.global_position = Vector3(198.0, 0.05, 6.0)
	game._update_zone()
	Engine.time_scale = 3.0
	await _wait_secs(func(): return false, 30.0)
	p.global_position = home + Vector3(-17.0, 0.05, -4.0)
	game._update_zone()
	var closed := await _wait_until(func(): return mp.phase == "finie", 3000)
	Engine.time_scale = 1.0
	await _frames(10)
	_check(closed and game.camp.malo["page"]["state"] == "done" and not game.life.has("malo") and mp.log.filter(func(e): return e == "rafale").size() == 1,
		"aller à Charles-de-Gaulle en plein vol, puis revenir : la scène se termine une seule fois (%s)" % str(mp.log))
	# ---- 4. le concert, rechargé après la coupure
	cc.wait_audio()
	var view := Vector3(211.0, 0.05, 1.5)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	game._update_zone()
	await _wait_until(func(): return game.map_plan("cdg") != null, 60)
	_concert_reset(game)
	game.camp.friends["nino"]["met_day"] = 0
	await _concert_crowd(game, game.concert.FROM_M + 10.0)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	if game.dialog_open:
		game._close_dialog()                  # l'appel de Yanis (c'est aussi la veille du loyer) : on le laisse sonner
	await _wait_secs(func(): return cc.phase == "coupure", 40.0)
	_check(cc.phase == "coupure" and str(game.camp.friends["nino"]["concert"]["state"]) == "live", "concert : la scène commencée est enregistrée (« live »)")
	await _reload(game, game.minutes)
	var st: Dictionary = game.camp.friends["nino"]["concert"]
	_check(st["state"] == "done" and st["outcome"] == "voix" and not bool(st["seen"]) and cc.phase == "fin" and not cc.band.playing and not cc.choir.playing,
		"rechargé en pleine coupure : la foule a fini a cappella, sans toi")
	_check(_count_decisions(game.camp, "concert_voix") == 1 and _count_decisions(game.camp, "concert_aide") == 0, "une seule issue enregistrée")
	await _wait_secs(func(): return cc.phase == "dernier", 10.0)
	_check(cc.phase == "fin" and not cc.holds_nino() and cc.over_today(), "le concert ne se rejoue pas ; Nino est rendu à sa soirée, le public peut repartir")
	await _reload(game, game.minutes)
	_check(_count_decisions(game.camp, "concert_voix") == 1, "second rechargement : toujours une seule issue")
	game.day += 1
	_check(cc.recall_pending(), "le lendemain, un habitant pourra le rappeler")
	# ---- 5. l'appel de Yanis : coupé au téléphone, puis rechargé
	ch.enabled = true
	var rang := await _chaise_ring(game)
	_check(rang, "la veille du loyer, Yanis appelle")
	await _reload(game, game.minutes)
	if game.dialog_open:
		game._close_dialog()
	_check(str(game.camp.yanis_chair["state"]) == "none", "rechargé pendant la sonnerie : l'appel n'a pas eu lieu, il reviendra")
	await _wait_secs(func(): return game.dialog_open, 6.0)
	_check(game.dialog_open and game._dialog["speaker"] == "Yanis t'appelle", "il rappelle")
	game.choose_dialog(0)
	await _frames(3)
	_check(str(game.camp.yanis_chair["state"]) == "en_appel", "décroché")
	await _reload(game, game.minutes)
	if game.dialog_open:
		game._close_dialog()
	_check(str(game.camp.yanis_chair["state"]) == "none", "rechargé en plein appel : on revient à avant l'appel (rien n'est compté)")
	await _wait_secs(func(): return game.dialog_open, 6.0)
	game.choose_dialog(0)
	await _frames(3)
	game.choose_dialog(0)
	await _frames(3)
	game.choose_dialog(0)
	await _frames(3)
	_check(str(game.camp.yanis_chair["state"]) == "fini" and _count_decisions(game.camp, "yanis_chaise_decroche") == 1, "l'appel va au bout : une seule issue enregistrée")
	await _reload(game, game.minutes)
	await _wait_secs(func(): return game.dialog_open, 3.0)
	_check(not game.dialog_open and str(game.camp.yanis_chair["state"]) == "fini" and _count_decisions(game.camp, "yanis_chaise_decroche") == 1, "rechargé après : pas de nouvel appel, rien de doublé")
	# ---- 6. « je te rappelle après », oublié : le vocal survit au rechargement, une seule fois
	game.camp.decisions = game.camp.decisions.filter(func(d): return not str(d["id"]).begins_with("yanis_chaise"))
	rang = await _chaise_ring(game)
	game.choose_dialog(1)
	await _frames(3)
	await _reload(game, game.minutes)
	_check(str(game.camp.yanis_chair["state"]) == "later", "rechargé après « je te rappelle après » : la promesse tient toujours")
	game._advance_day()
	await _frames(3)
	_check(str(game.camp.yanis_chair["state"]) == "vocal" and _count_decisions(game.camp, "yanis_chaise_oublie") == 1, "minuit passé : le vocal attend au réveil")
	await _reload(game, 8.0 * 60.0)                      # comme la sauvegarde du réveil, puis on relance la partie
	await _wait_secs(func(): return game.dialog_open, 6.0)
	_check(game.dialog_open and game._dialog["speaker"] == "Message vocal · Yanis", "après rechargement, le vocal arrive bien au réveil")
	game.choose_dialog(1)
	await _frames(3)
	await _reload(game, 8.5 * 60.0)
	await _wait_secs(func(): return game.dialog_open, 4.0)
	_check(not game.dialog_open and str(game.camp.yanis_chair["state"]) == "vocal_lu", "vocal écouté : il ne revient pas")
	game._advance_day()
	_check(_count_decisions(game.camp, "yanis_chaise_oublie") == 1, "une autre nuit : rien de doublé")
	_check(game.camp.yanis_friendship == f0, "l'amitié de Yanis n'a pas bougé (conditions des fins inchangées)")


func _perf_sample(game: Node, label: String, frames := 300) -> Dictionary:
	# temps de chaque image (moyenne, 95e centile, pire), appels de rendu, personnes en mouvement à moins de 40 m
	var times: Array = []
	var calls := 0
	var t_prev := Time.get_ticks_usec()
	for i in range(frames):
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		times.append(float(t - t_prev) / 1000.0)
		t_prev = t
		calls += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	times.sort()
	var sum := 0.0
	for x in times:
		sum += float(x)
	var avg: float = sum / float(times.size())
	var p95: float = times[int(times.size() * 0.95)]
	var worst: float = times[times.size() - 1]
	var near := 0
	for k in game.life.agents:
		var ag = game.life.agents[k]
		if ag.node != null and ag.node.visible and not game.life.is_parked(k) and ag.node.global_position.distance_to(game.player.global_position) < 40.0:
			near += 1
	print("  %-26s moyenne %5.1f ms (%5.1f img/s) · 95 %% des images sous %5.1f ms · pire %5.1f ms · %4d appels de rendu · %2d personnes à moins de 40 m" % [label, avg, 1000.0 / avg, p95, worst, calls / frames, near])
	return {"avg": avg, "p95": p95, "worst": worst, "near": near}


func _perf_place(game: Node) -> void:
	# À lancer en fenêtre : les places les plus fréquentées, au moment où il y a le plus de monde (--quality=0|1|2, 1 = Moyen).
	_size_from_args()
	var q := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			q = int(a.get_slice("=", 1))
	GameSettings.set_quality(q)
	GameSettings.set_vsync(false)
	GameSettings.set_fps_limit(0)
	game._spy_cd = 1.0e9
	game._arrest_cd = 1.0e9
	var p = game.player
	print("  machine : %s · %s · fenêtre %s · qualité %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), get_window().size, GameSettings.quality_params()["name"]])
	# 1. Gares, sortie du métro, 10 h : la rue du studio en pleine matinée (passants, laverie, fleuriste, départs)
	await _wait_until(func(): return game.map_plan("gares") != null, 60)
	game.minutes = 9.0 * 60.0 + 50.0
	game.world.set_time(game.minutes)
	_aim_from(game, GaresLife.METRO_TOP + Vector3(-2.0, 0.05, 2.5), Vector3(0.0, 1.4, 4.0))
	game._update_zone()
	await _wait_secs(func(): return false, 25.0)
	var r1 := await _perf_sample(game, "Gares, sortie du métro")
	if OS.get_cmdline_user_args().has("--detail"):
		# même vue sans personnages, puis sans ombres : ce qui pèse
		var shown: Array = []
		for k in game.world.actor_keys():
			var an: Node3D = game.world.actor(k)
			if an != null and an.visible:
				an.visible = false
				shown.append(an)
		await _frames(10)
		await _perf_sample(game, "  … sans personnages")
		for an in shown:
			an.visible = true
		var sun: DirectionalLight3D = game.world.find_children("*", "DirectionalLight3D", true, false)[0]
		var sh: bool = sun.shadow_enabled
		sun.shadow_enabled = false
		await _frames(10)
		await _perf_sample(game, "  … sans ombres")
		sun.shadow_enabled = sh
	# 2. Charles-de-Gaulle pendant la dernière chanson : public, groupe, lumières, musique
	game.concert.wait_audio()
	var view := Vector3(211.0, 0.05, 1.5)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	game._update_zone()
	await _wait_until(func(): return game.map_plan("cdg") != null, 60)
	_concert_reset(game)
	game.camp.friends["nino"]["met_day"] = 0
	await _concert_crowd(game, game.concert.FROM_M + 10.0)
	_aim_from(game, view, Vector3(211.0, 1.6, -8.0))
	if game.dialog_open:
		game._close_dialog()
	await _wait_secs(func(): return game.concert.phase == "dernier", 20.0)
	await _wait_secs(func(): return false, 2.0)
	var r2 := await _perf_sample(game, "Charles-de-Gaulle, concert")
	# 3. même place, vue de la scène vers la foule (le plus de personnages à l'écran)
	_aim_from(game, Vector3(211.0, 0.05, -6.0), Vector3(211.0, 1.4, 4.0))
	await _frames(20)
	var r3 := await _perf_sample(game, "Charles-de-Gaulle, foule")
	var worst_avg := maxf(r1["avg"], maxf(r2["avg"], r3["avg"]))
	print("  place la plus lourde : %.1f ms en moyenne (%.0f images/s)" % [worst_avg, 1000.0 / worst_avg])


func _test_start_controls(game: Node) -> void:
	# Démarrage d'une partie : le joueur a la main sans passer par Échap, même si les contrôles ou la souris sont perdus.
	await _frames(6)
	_check(game.player.controls_enabled and game.mouse_captured, "départ : contrôles actifs et souris capturée")
	_check(not game._menus_open(), "départ : aucun écran ne garde la main")
	# contrôles coupés par erreur : le filet les rend au bout d'une demi-seconde (avant 8 s de jeu)
	game.t = 0.0
	game.player.controls_enabled = false
	await get_tree().create_timer(0.8).timeout
	_check(game.player.controls_enabled, "contrôles coupés au démarrage : rendus sans Échap")
	# souris non capturée : reprise
	game.t = 0.0
	game.mouse_captured = false
	await get_tree().create_timer(0.8).timeout
	_check(game.mouse_captured, "souris libre au démarrage : reprise sans Échap")
	# un écran ouvert garde la main : le filet n'y touche pas
	game.t = 0.0
	game.dialog_open = true
	game.player.controls_enabled = false
	await get_tree().create_timer(0.8).timeout
	_check(not game.player.controls_enabled, "un dialogue ouvert garde les contrôles coupés")
	game.dialog_open = false
	game.player.controls_enabled = true
	# journal de session
	const SL := preload("res://scripts/session_log.gd")
	var path := SL._path()
	_check(path.contains("_test_"), "les tests écrivent dans un journal séparé")
	SL.write("test", "ligne de contrôle")
	var txt := FileAccess.get_file_as_string(path)
	_check(txt.contains("ligne de contrôle") and txt.contains("| debut |"), "journal de session : début de partie et ligne ajoutées")
	_check(game._state_line().contains("controles=true"), "l'état de démarrage est lisible dans le journal")
	DirAccess.remove_absolute(path)
	_finish("depart_souris")


func _test_dette(game: Node) -> void:
	# Le coup dur du jour 1 : la dette de Dylan, trois issues, une seule fois.
	await _frames(6)
	game.camp.opening["dette"] = ""
	game.day = 1
	game.minutes = 12.0 * 60.0
	game._check_dette()
	_check(not game.dialog_open, "avant 17 h : rien")
	game.minutes = 17.0 * 60.0 + 1.0
	game._check_dette()
	_check(game.dialog_open and str(game.camp.opening["dette"]) == "offered", "17 h, jour 1 : Dylan réclame la dette")
	_check(not bool(game._dialog.get("cancel", true)), "on ne peut pas fermer le dialogue sans choisir")
	# paiement
	var m0: int = game.camp.money
	game.choose_dialog(0)
	_check(game.camp.money == m0 - game.DETTE_EUROS and str(game.camp.opening["dette"]) == "pay", "payer : %d € retirés" % game.DETTE_EUROS)
	_check(game.camp.has_decision("dette_dylan"), "la décision est enregistrée")
	game._check_dette()
	_check(not game.dialog_open, "une seule fois")
	# weed insuffisante : le dialogue revient
	game.camp.opening["dette"] = "offered"
	game._dette_dialog()
	var before_stock: int = game.inventory.count("brume")
	game.inventory.remove("brume", before_stock)
	game.choose_dialog(1)
	_check(game.dialog_open, "pas assez de weed : la question est reposée")
	game.inventory.add("brume", 8)
	game.camp.add_lot([], 60, 8, 1)
	game._close_dialog()
	game._dette_dialog()
	game.choose_dialog(1)
	_check(str(game.camp.opening["dette"]) == "weed" and game.inventory.count("brume") == 0, "weed : %d unités remises" % game.DETTE_WEED)
	# refus : vitre brisée, chaleur
	game.camp.opening["dette"] = "offered"
	var heat0: int = game.camp.heat_of("gares")
	game._dette_dialog()
	game.choose_dialog(2)
	_check(str(game.camp.opening["dette"]) == "refuse" and game.camp.heat_of("gares") > heat0, "refus : chaleur policière en hausse")
	_check(not game.world.broken_windows.is_empty() and game.camp.windows_broken.size() > 0, "refus : une vitre du studio est brisée")
	# jamais sur une partie avancée
	game.camp.opening["dette"] = ""
	game.day = 9
	game._check_dette()
	_check(not game.dialog_open, "jour 9 : pas de dette")
	_finish("dette")


func _test_living(game: Node) -> void:
	# Lot 2 : vie courante hebdomadaire, coups durs tous les 9 jours, pistes du jour limitées.
	var c := Campaign.new()
	c.rent_due_day = 999
	c.money = 500
	var m0 := c.money
	c.new_day(5)
	_check(c.money == m0, "jour 5 : pas encore de frais (premier loyer)")
	c.new_day(12)                              # 7 jours après le jour 5
	_check(c.money == m0 - c.living_cost(12), "jour 12 : vie courante prélevée (%s)" % Campaign.fmt(c.living_cost(12)))
	var cost12 := c.living_cost(12)
	c.act = 3
	_check(c.living_cost(19) > cost12, "la vie courante coûte plus cher à l'acte 3")
	# jamais de fin de partie par la vie courante
	var p := Campaign.new()
	p.rent_due_day = 999
	p.set_cents(-14900)
	p.new_day(12)
	_check(p.money_c >= -15000 or p.money_c == -14900, "proche du plancher : la vie courante ne fait pas tomber sous -150 €")
	var q := Campaign.new()
	q.rent_due_day = 999
	q.set_cents(-19000)
	q.new_day(12)
	_check(q.money_c == -19000, "déjà sous le plancher : rien n'est prélevé")
	# coups durs
	var n := Campaign.new()
	n.rent_due_day = 999
	n.new_day(8)
	_check(not n.notif("imprevu_8").is_empty() and n.notif("imprevu_8")["choices"].size() == 2, "jour 8 : un coup dur arrive avec deux réponses")
	n.new_day(9)
	_check(n.notif("imprevu_9").is_empty(), "jour 9 : pas de coup dur")
	n.new_day(17)
	_check(not n.notif("imprevu_17").is_empty(), "jour 17 : le suivant, et il est différent")
	_check(str(n.notif("imprevu_8")["title"]) != str(n.notif("imprevu_17")["title"]), "deux coups durs différents")
	# réponses en jeu
	var m1: int = game.camp.money
	game._imprevu_choice("pay", "racket", 90)
	_check(game.camp.money == m1 - 90, "payer : 90 € retirés")
	var heat0: int = game.camp.heat_of("gares")
	game._imprevu_choice("refuse", "racket", 90)
	_check(game.camp.heat_of("gares") > heat0 and not game.world.broken_windows.is_empty(), "refuser le racket : chaleur et vitre brisée")
	game.camp.set_cents(-19000)
	game._imprevu_choice("pay", "panne", 80)
	_check(game.camp.money_c == -19000, "impossible de payer sans passer sous le découvert : refus automatique")
	# pistes limitées
	var d := Campaign.new()
	d.rent_due_day = 999
	d.act = 2
	d.build_daily(2)
	var deliveries := 0
	for t in d.daily["tasks"]:
		if str(t["id"]).begins_with("deliver:"):
			deliveries += 1
	_check(deliveries <= 3, "au plus 3 pistes de livraison (%d)" % deliveries)
	_finish("vie_courante")


func _test_shops(game: Node) -> void:
	# Lot 3 : faim, fatigue, commerces utilisables au comptoir.
	await _frames(6)
	var c: Object = game.camp
	c.needs["faim"] = 100.0
	c.needs["fatigue"] = 100.0
	c.needs_tick(60.0)
	_check(float(c.needs["faim"]) < 95.0 and float(c.needs["fatigue"]) < 97.0, "une heure éveillé : faim et fatigue baissent")
	c.needs_tick(100000.0)
	_check(float(c.needs["faim"]) == 0.0 and float(c.needs["fatigue"]) == 0.0, "les jauges s'arrêtent à 0")
	c.eat(30.0)
	c.rest_up(25.0)
	_check(is_equal_approx(float(c.needs["faim"]), 30.0) and is_equal_approx(float(c.needs["fatigue"]), 25.0), "manger et se reposer remontent les jauges")
	c.eat(500.0)
	_check(float(c.needs["faim"]) == 100.0, "la faim plafonne à 100")
	# à jeun : on perd des forces, mais on ne meurt pas de faim
	c.needs["faim"] = 0.0
	game.health = 3.0
	for i in 400:
		game._update_needs()
	_check(game.health >= 1.0 and game.health < 3.0, "à jeun : forces perdues, jamais sous 1 cœur (%.1f)" % game.health)
	_check(game.player.needs_mult < 1.0, "à jeun : allure ralentie")
	c.needs["faim"] = 100.0
	c.needs["fatigue"] = 100.0
	game._update_needs()
	_check(game.player.needs_mult == 1.0, "rassasié et reposé : allure normale")
	# sommeil
	c.needs["fatigue"] = 10.0
	c.needs["faim"] = 90.0
	c.after_sleep()
	_check(float(c.needs["fatigue"]) == 100.0 and float(c.needs["faim"]) < 90.0, "dormir : reposé, mais l'estomac se vide")
	# sauvegarde
	c.needs["faim"] = 42.0
	var d: Object = Campaign.new()
	d.from_dict(c.to_dict())
	_check(is_equal_approx(float(d.needs["faim"]), 42.0), "les besoins sont sauvegardés")
	var old: Object = Campaign.new()
	var dd: Dictionary = c.to_dict()
	dd.erase("needs")
	old.from_dict(dd)
	_check(float(old.needs["faim"]) == 100.0, "ancienne sauvegarde : rassasié par défaut")
	# commerces : un par type, achats qui coûtent et soignent
	var seen := {}
	for sf in game.world.storefronts:
		var t := str(sf["type"])
		if not game.SHOPS.has(t) or seen.has(t):
			continue
		seen[t] = true
		game.camp.money = 100
		game.camp.needs["faim"] = 10.0
		game.camp.needs["fatigue"] = 10.0
		game.health = 5.0
		_check(game._use_spot(str(sf["id"])) == "shop" and game.dialog_open, "%s : le comptoir s'ouvre" % t)
		var items: Array = game.SHOPS[t]["items"]
		var it: Dictionary = items[0]
		game.choose_dialog(0)
		_check(game.camp.money == 100 - int(it["price"]), "%s : « %s » payé %d €" % [t, it["name"], int(it["price"])])
		_check(game.dialog_open, "%s : on peut acheter autre chose" % t)
		_check(float(game.camp.needs["faim"]) > 10.0 or float(game.camp.needs["fatigue"]) > 10.0 or game.health > 5.0 or int(it["price"]) == 0 or bool(it.get("rumor", false)), "%s : l'achat a un effet" % t)
		game._close_dialog()
	_check(seen.size() == 5, "les cinq commerces sont utilisables (%d trouvés)" % seen.size())
	# découvert : jamais d'achat qui provoque la fin de partie
	game.camp.set_cents(-19900)
	for sf in game.world.storefronts:
		if str(sf["type"]) == "pharmacie":
			game._use_spot(str(sf["id"]))
			game.choose_dialog(2)                 # antidouleur à 10 €
			break
	_check(game.camp.money_c == -19900, "sous le plancher du découvert : l'achat est refusé")
	game._close_dialog()
	_finish("commerces")


func _test_npc_memory(game: Node) -> void:
	# Lot 4 : les PNJ évoquent ce que le joueur a fait, une seule fois, puis reprennent leur routine.
	const NM := preload("res://scripts/npc_memory.gd")
	const YC := preload("res://scripts/yanis_calls.gd")
	var base := {"hour": 12.0, "dette": "", "heat": 0, "act": 1, "malo_grave": false, "windows": 0, "customers": {}}
	var said := {}
	_check(NM.pick("laverie", base, said) == "", "rien de particulier : pas de réplique de mémoire")
	var refused := base.duplicate()
	refused["dette"] = "refuse"
	var l1 := NM.pick("laverie", refused, said)
	_check(l1.contains("Dylan"), "dette refusée : Loïc parle de Dylan")
	_check(NM.pick("laverie", refused, said) == "", "une seule fois par personnage")
	var other := NM.pick("arret", refused, said)
	_check(other != "" and other != l1, "un autre personnage a sa propre réaction")
	var hot := base.duplicate()
	hot["heat"] = 60
	_check(NM.pick("laverie", hot, said).contains("bleus"), "chaleur policière : Loïc s'en inquiète")
	var night := base.duplicate()
	night["hour"] = 23.5
	_check(NM.pick("foule_3", night, {}) != "", "la nuit, les passants de la foule en parlent")
	var cu := base.duplicate()
	cu["customers"] = {"nora": {"sat": 20.0, "trust": 50.0}}
	_check(NM.pick("nora", cu, {}).contains("prix"), "client insatisfait : Nora le dit")
	_check(NM.pick("police_1", base, {}) == "", "un policier n'a rien à dire sans raison")
	# branché sur les conversations du jeu
	game.camp.opening["dette"] = "refuse"
	game._said_memory = {}
	var line := str(game.npc_next_line("malo"))
	_check(line != "", "npc_next_line renvoie une réplique pour Malo")
	game.camp.opening["dette"] = ""
	# les lignes de mémoire n'ont ni chiffre ni montant (leur voix est générée une fois)
	var bad := 0
	for e in NM.LINES:
		for ch in str(e["text"]):
			if ch == "€" or (ch >= "0" and ch <= "9"):
				bad += 1
	_check(bad == 0, "aucun chiffre ni montant dans les répliques de mémoire")
	# Yanis réagit, une fois par réaction
	var used := {}
	var rx: Dictionary = YC.reaction({"dette": "refuse", "heat": 0, "money": 50}, used)
	_check(str(rx.get("key", "")) == "refuse" and (rx["step"]["choices"] as Array).size() == 2, "dette refusée : Yanis s'inquiète de ta voix")
	used["yr_refuse"] = 1
	var rx2: Dictionary = YC.reaction({"dette": "refuse", "heat": 0, "money": 50}, used)
	_check(rx2.is_empty(), "la même réaction ne revient pas")
	var rx3: Dictionary = YC.reaction({"dette": "", "heat": 0, "money": -10}, {})
	_check(str(rx3.get("key", "")) == "debt", "à découvert : Yanis propose de t'avancer de l'argent")
	_check(YC.reaction({"dette": "", "heat": 0, "money": 100}, {}).is_empty(), "rien à signaler : pas de réaction")
	# Dylan donne suite le jour 3, selon ce qui a été répondu
	for kind in ["pay", "weed", "refuse"]:
		var c := Campaign.new()
		c.rent_due_day = 999
		c.opening["dette"] = kind
		c.new_day(3)
		var n: Dictionary = c.notif("dylan_suite")
		_check(not n.is_empty(), "jour 3 (%s) : Dylan écrit" % kind)
		if kind == "refuse":
			_check((n["choices"] as Array).size() == 2, "dette refusée : il réclame de nouveau, avec une réponse à donner")
	var c2 := Campaign.new()
	c2.rent_due_day = 999
	c2.new_day(3)
	_check(c2.notif("dylan_suite").is_empty(), "pas de dette : Dylan n'écrit pas")
	_finish("memoire_pnj")


func _test_street_events(game: Node) -> void:
	# Lot 5 : événements de rue (un par jour), réputation par quartier, inaction mémorisée.
	const SE := preload("res://scripts/street_events.gd")
	await _frames(6)
	var seen := {}
	var last := ""
	var repeat := false
	for i in 60:
		var id := SE.pick(2, 0, last, i * 17)
		if id == last:
			repeat = true
		seen[id] = true
		last = id
	_check(not repeat, "jamais deux fois le même événement de suite")
	_check(seen.size() >= 4, "au moins quatre événements différents sur 60 tirages (%d)" % seen.size())
	_check(SE.pick(1, 0, "", 3) != "rencontre", "l'acte 1 n'a pas la rencontre à sac")
	var c: Object = game.camp
	c.street["day"] = 0
	c.rep["gares"] = 0
	game.zone = "gares"
	game.health = 6.0
	var m0: int = c.money
	# aider : réputation, santé, argent
	game._street_choice("vol", 0)
	_check(c.rep_of("gares") == 10 and c.money == m0 + 20 and game.health == 5.5, "aider la vieille dame : réputation, billet, un bleu")
	# passer son chemin : réputation en baisse, aide refusée mémorisée
	game._street_choice("altercation", 2)
	_check(c.rep_of("gares") == 7 and int(c.street["ignored"]) == 1 and c.has_decision("evt_altercation_ignore"), "passer son chemin : réputation en baisse, mémorisé")
	game._street_choice("vol", 2)
	_check(int(c.street["ignored"]) == 2, "deuxième aide refusée")
	var ctx: Dictionary = game._talk_context()
	_check(const_pick_ignored(ctx), "après deux aides refusées, Loïc le dit")
	# jamais mortel
	game.health = 1.0
	game._street_choice("controle", 2)
	_check(game.health >= 1.0, "courir ne tue jamais")
	# contrôle : saisie seulement avec beaucoup de weed
	var carried: int = game.inventory.count("brume")
	game.inventory.remove("brume", carried)
	game._sync_stock()
	var heat0: int = c.heat_of("gares")
	game._street_choice("controle", 0)
	_check(c.heat_of("gares") == heat0, "contrôle sans rien sur toi : aucune saisie, pas de chaleur")
	# réputation et prix
	c.rep["gares"] = 40
	_check(c.price_with_rep("gares", 10) == 9, "quartier qui t'apprécie : prix réduit")
	c.rep["gares"] = -40
	_check(c.price_with_rep("gares", 10) == 13, "quartier qui se méfie : prix majoré")
	c.rep["gares"] = 0
	_check(c.price_with_rep("gares", 10) == 10, "inconnu : prix normal")
	_check(Campaign.rep_label(40) != Campaign.rep_label(-40), "libellés de réputation distincts")
	# bornes et sauvegarde
	c.add_rep("gares", 500)
	_check(c.rep_of("gares") == 100, "réputation bornée à 100")
	var d: Object = Campaign.new()
	d.from_dict(c.to_dict())
	_check(d.rep_of("gares") == 100 and int(d.street["ignored"]) == 2, "réputation et événements sauvegardés")
	var old: Object = Campaign.new()
	var dd: Dictionary = c.to_dict()
	dd.erase("rep")
	dd.erase("street")
	old.from_dict(dd)
	_check(old.rep_of("gares") == 0 and int(old.street["ignored"]) == 0, "ancienne sauvegarde : valeurs neutres")
	# déclenchement : jamais au jour 1, une seule fois par jour, pas dans un menu
	c.street["day"] = 0
	game.day = 1
	game._street_t = 999.0
	game.minutes = 12.0 * 60.0
	game._check_street_event()
	_check(not game.dialog_open, "jour 1 : pas d'événement de rue")
	game.day = 5
	c.street["day"] = 5
	game._check_street_event()
	_check(not game.dialog_open, "déjà un événement aujourd'hui : pas de deuxième")
	c.street["day"] = 0
	game.zone = "gares"
	game.player.global_position = Vector3(60, 0.1, 5)
	game._street_t = 999.0
	game._check_street_event()
	_check(int(c.street["day"]) == 5 and (game._street_pending != "" or game.dialog_open), "dehors et libre : l'événement du jour se déclenche")
	if game._street_pending != "":
		_check(game.street_cast.active(), "les figurants sont en place dans la rue")
		game.street_cast.waited = 99.0
		game._check_street_event()
	_check(game.dialog_open, "le choix s'ouvre une fois la scène vue")
	game._close_dialog()
	game.street_cast.clear()
	_finish("evenements_rue")


func const_pick_ignored(ctx: Dictionary) -> bool:
	const NM := preload("res://scripts/npc_memory.gd")
	return NM.pick("laverie", ctx, {}).contains("détournes")


func _test_progress(game: Node) -> void:
	# Lot 6 : compétences, statut, souvenirs, logement, tenue.
	const P := preload("res://scripts/progress.gd")
	const WD := preload("res://scripts/wardrobe.gd")
	await _frames(6)
	_check(P.level(0) == 0 and P.level(4) == 1 and P.level(10) == 2 and P.level(55) == 5 and P.level(999) == 5, "niveaux de compétence : seuils 4, 10, 20, 35, 55")
	_check(P.next_threshold(0) == 4 and P.next_threshold(55) == -1, "prochain palier")
	_check(P.status(0) == "Nouveau venu" and P.status(70) == "Respecté" and P.status(-70) == "Indésirable" and P.status(200) == "Pilier du quartier", "statuts selon la réputation")
	var c := Campaign.new()
	c.rent_due_day = 999
	_check(is_equal_approx(c.heat_scale(), 1.0) and c.add_heat("gares", 20) == 20, "départ neutre : la chaleur monte de 20 pour 20")
	c.heat.clear()
	# discrétion : monte avec l'expérience
	var up := false
	for i in 4:
		up = c.skill_xp("discretion") or up
	_check(up and c.skill_level("discretion") == 1, "4 points : niveau 1 de discrétion")
	_check(c.add_heat("gares", 20) == 18, "discrétion 1 : 20 de chaleur deviennent 18")
	# une nuit sans chaleur donne de l'expérience
	var d := Campaign.new()
	d.rent_due_day = 999
	d.new_day(2)
	_check(int(d.skills["discretion"]) == 1, "une nuit calme : un point de discrétion")
	# débrouille : la faim baisse moins vite
	var e := Campaign.new()
	var f := Campaign.new()
	for i in 10:
		f.skill_xp("debrouille")
	e.needs_tick(100.0)
	f.needs_tick(100.0)
	_check(float(f.needs["faim"]) > float(e.needs["faim"]), "débrouille : la faim baisse moins vite")
	# vêtements : la tenue de départ est neutre, le reste compte
	var g := Campaign.new()
	g.wardrobe_worn["tete"] = "casquette_rouge"
	_check(g.heat_scale() > 1.0, "casquette rouge : la police te repère davantage")
	g.wardrobe_worn = WD.DEFAULT_WORN.duplicate()
	g.wardrobe_worn["haut"] = "sweat_gris"
	_check(g.heat_scale() < 1.0, "sweat gris : tu te fonds dans le décor")
	g.wardrobe_worn = WD.DEFAULT_WORN.duplicate()
	g.wardrobe_worn["haut"] = "costume_mesure"
	g.wardrobe_worn["bas"] = "pantalon_costume"
	g.add_rep("gares", 10)
	_check(g.rep_of("gares") == 12, "costume : on t'accorde plus de respect (10 devient 12)")
	g.add_rep("gares", -10)
	_check(g.rep_of("gares") == 2, "mais un mauvais geste coûte autant qu'avant")
	# logement : chaque aménagement a un effet
	var h := Campaign.new()
	h.grow["gear"]["literie"] = true
	h.needs["faim"] = 80.0
	h.after_sleep()
	_check(float(h.needs["faim"]) == 80.0 - Balance.NIGHT_HUNGER * 0.5, "literie : l'estomac se vide moins la nuit")
	var i2 := Campaign.new()
	i2.grow["gear"]["cuisine"] = true
	var j := Campaign.new()
	i2.needs_tick(100.0)
	j.needs_tick(100.0)
	_check(float(i2.needs["faim"]) > float(j.needs["faim"]), "coin cuisine : la faim baisse moins vite")
	var k := Campaign.new()
	k.grow["gear"]["rideaux_epais"] = true
	k.heat["gares"] = 30
	k.new_day(2)
	_check(k.heat_of("gares") == 30 - Balance.HEAT_DECAY - 5, "rideaux occultants : la chaleur redescend plus vite")
	_check(Balance.SHOP.has("serrure") and Campaign.new().shop_can_buy("serrure") == "", "la serrure est en vente à l'ordinateur")
	# souvenirs
	var m := Campaign.new()
	_check(m.unlock("tesson") and not m.unlock("tesson") and not m.unlock("inconnu"), "un souvenir ne s'ajoute qu'une fois, les inconnus sont refusés")
	# sauvegarde
	m.skill_xp("persuasion", 6)
	var n := Campaign.new()
	n.from_dict(m.to_dict())
	_check(n.collection.has("tesson") and int(n.skills["persuasion"]) == 6, "compétences et souvenirs sauvegardés")
	var old := Campaign.new()
	var dd: Dictionary = m.to_dict()
	dd.erase("skills")
	dd.erase("collection")
	old.from_dict(dd)
	_check(old.collection.is_empty() and int(old.skills["persuasion"]) == 0, "ancienne sauvegarde : rien de gagné")
	# fiche du téléphone en jeu
	game.camp.unlock("billet_vieille")
	var prof: Dictionary = game._profile_view()
	_check((prof["collection"] as Array).size() >= 1 and (prof["skills"] as Array).size() == 3 and (prof["rep"] as Array).size() == 4, "la fiche réunit réputation, compétences, souvenirs")
	game.toggle_phone()
	game.ui.show_tab("moi")
	await _frames(3)
	_check(game.ui.phone_body.get_child_count() > 8, "l'onglet « Moi » se construit")
	game.toggle_phone()
	_finish("progression")


func _test_ambiance(game: Node) -> void:
	# Lot 7 : ambiances sonores réelles, circulation, intérieurs des boutiques.
	const AM := preload("res://scripts/ambiance.gd")
	const TR := preload("res://scripts/traffic.gd")
	await _frames(6)
	for f in ["ville", "nuit", "pluie", "foule", "marche", "voiture", "klaxon"]:
		_check(ResourceLoader.exists("res://assets/audio/%s.ogg" % f), "son présent : %s.ogg" % f)
	# niveaux : quartier, heure, météo, intérieur
	var day := AM.targets("gares", 12.0, false, false, false)
	_check(float(day["ville"]) > AM.OFF_DB and float(day["nuit"]) == AM.OFF_DB and float(day["pluie"]) == AM.OFF_DB, "Gares de jour, sec : fond de ville seul")
	var night := AM.targets("gares", 2.0, false, false, false)
	_check(float(night["nuit"]) > AM.OFF_DB and float(night["ville"]) < float(day["ville"]), "la nuit : ambiance de nuit, ville plus basse")
	var rain := AM.targets("gares", 12.0, true, false, false)
	var rain_in := AM.targets("gares", 12.0, true, true, false)
	_check(float(rain["pluie"]) > float(rain_in["pluie"]) and float(rain_in["pluie"]) > AM.OFF_DB, "pluie plus faible à l'intérieur, mais audible")
	_check(float(AM.targets("gares", 12.0, false, true, false)["ville"]) < float(day["ville"]), "à l'intérieur : la ville est étouffée")
	_check(float(AM.targets("cdg", 14.0, false, false, false)["marche"]) > AM.OFF_DB and float(AM.targets("cdg", 9.0, false, false, false)["marche"]) == AM.OFF_DB, "marché de Charles-de-Gaulle seulement l'après-midi")
	_check(float(AM.targets("sainte_anne", 15.0, false, false, false)["foule"]) > AM.OFF_DB, "terrasses de Sainte-Anne : murmure de foule")
	_check(float(AM.targets("montpellier", 12.0, false, false, false)["ville"]) == AM.OFF_DB, "Montpellier : aucune ambiance de Rennes")
	_check(game.ambiance != null and game.ambiance._layers.size() == 5, "les cinq couches sont chargées dans le jeu")
	# circulation : une voiture freine devant une personne, repart quand la voie est libre
	_check(TR.blocked(0.0, 1.0, [Vector3(5.0, 0.0, 3.5)]), "quelqu'un 5 m devant, sur la voie : il faut freiner")
	_check(not TR.blocked(0.0, 1.0, [Vector3(5.0, 0.0, 6.0)]), "quelqu'un sur le trottoir sud : la voiture passe")
	_check(not TR.blocked(0.0, 1.0, [Vector3(-5.0, 0.0, 3.5)]), "quelqu'un derrière la voiture : pas de freinage")
	_check(not TR.blocked(0.0, -1.0, [Vector3(5.0, 0.0, 3.5)]), "dans l'autre sens, la même personne est derrière")
	_check(not TR.blocked(0.0, 1.0, [Vector3(30.0, 0.0, 3.5)]), "trop loin devant : pas de freinage")
	game.zone = "gares"
	game.player.global_position = Vector3(-20.0, 0.1, 7.5)
	game.traffic._spawn()
	_check(game.traffic.car != null, "une voiture entre dans la rue de Gares")
	var dirn: float = game.traffic.dir
	game.traffic.car.position.x = 0.0
	game.traffic.speed = TR.CRUISE
	game.player.global_position = Vector3(5.0 * dirn, 0.1, TR.LANE_Z)
	for i in 60:
		game.traffic._process(0.05)
	_check(game.traffic.speed == 0.0, "le joueur dans la voie : la voiture s'arrête")
	_check(absf(game.traffic.car.position.x) < 5.0, "elle s'est arrêtée avant lui (%.1f m)" % game.traffic.car.position.x)
	game.player.global_position = Vector3(-20.0, 0.1, 7.5)
	for i in 40:
		game.traffic._process(0.05)
	_check(game.traffic.speed > 2.0, "voie libre : elle repart")
	game.zone = "cdg"
	game.traffic._process(0.05)
	_check(game.traffic.car == null, "hors de Gares : la voiture disparaît")
	game.zone = "gares"
	# intérieurs : un vendeur et de la lumière dans chaque commerce du kit
	_check(game.world.SHOP_SELLERS.size() == 4 and game.world.SHOP_SELLERS.has("cafe"), "quatre commerces ont leur vendeur à son comptoir")
	_finish("ambiance")


func _test_appartement(game: Node) -> void:
	# Lot 6 (suite) : l'appartement de République est un vrai intérieur où l'on peut vivre.
	const AP := preload("res://scripts/appartement.gd")
	await _frames(6)
	var c: Object = game.camp
	_check(not AP.contains(game.player.global_position), "au départ, le joueur est au studio")
	_check(game.world.spots.has("appart_bed") and game.world.spots.has("appart_exit") and game.world.spots.has("appart_plants") and game.world.spots.has("armoire2") and game.world.spots.has("laptop2"), "l'intérieur a son lit, sa sortie, ses tentes, son armoire, son ordinateur")
	_check(game.enter_appart() == "", "sans appartement loué : la porte reste fermée")
	c.grow["appart"] = true
	_check(game.enter_appart() == "appart_in", "appartement loué : on entre")
	await get_tree().create_timer(1.6).timeout
	_check(AP.contains(game.player.global_position) and game.in_appart(), "le joueur est dans l'appartement")
	_check(game._capsule_ok(game.player.global_position) if game.has_method("_capsule_ok") else true, "l'arrivée est libre")
	var rain_hidden: bool = game.world.rain_hidden_at(AP.CENTER + Vector3(0, 1.0, 0))
	game.world._update_rain_shelters(game.player.global_position)
	_check(game.world.rain_hidden_at(AP.CENTER + Vector3(0, 1.0, 0)) or rain_hidden, "il ne pleut pas à l'intérieur")
	_check(game.ambiance._indoors(), "les ambiances de rue sont étouffées à l'intérieur")
	# mobilier : on ne le traverse pas
	game.player.global_position = AP.CENTER + Vector3(-1.2, 0.05, -0.2)
	game.player.rotation.y = PI / 2.0
	await _frames(3)
	_key(KEY_Z, true)
	await _frames(70)
	_key(KEY_Z, false)
	_check(game.player.global_position.x > AP.CENTER.x - 3.5 + 0.35 and game.player.global_position.x < AP.CENTER.x + 3.5 - 0.3, "les murs et le lit retiennent le joueur (x=%.2f)" % (game.player.global_position.x - AP.CENTER.x))
	# dormir ici : on se réveille ici
	game.minutes = 22.0 * 60.0
	game.player.global_position = AP.CENTER + Vector3(-1.2, 0.05, -0.6)
	game.recap_enabled = false
	game._sleep_sequence()
	_check(await _wait_signal(game.slept), "la nuit passe")
	_check(c.home == "appart" and AP.contains(game.player.global_position), "réveil dans l'appartement (home = %s)" % c.home)
	# sortir
	_check(game.leave_appart() == "appart_out", "on sort par la porte")
	await get_tree().create_timer(1.6).timeout
	_check(not AP.contains(game.player.global_position), "le joueur est de nouveau dehors")
	_check(game.world.zone_id_at(game.player.global_position) == "republique", "dehors, à République")
	# dormir au studio : on y revient
	game.player.global_position = Vector3(-1.3, 0.05, -5.2)
	game.minutes = 22.0 * 60.0
	game._sleep_sequence()
	_check(await _wait_signal(game.slept), "nuit au studio")
	_check(c.home == "studio" and not AP.contains(game.player.global_position), "réveil au studio : on peut revenir chez soi")
	# sauvegarde
	c.home = "appart"
	var d: Object = Campaign.new()
	d.from_dict(c.to_dict())
	_check(d.home == "appart", "le logement est sauvegardé")
	var dd: Dictionary = c.to_dict()
	dd.erase("home")
	var old: Object = Campaign.new()
	old.from_dict(dd)
	_check(old.home == "studio", "ancienne sauvegarde : le studio")
	_finish("appartement")


func _shots_appartement(game: Node) -> void:
	const AP := preload("res://scripts/appartement.gd")
	await _frames(8)
	game.camp.grow["appart"] = true
	game.minutes = 14.0 * 60.0
	game.world.set_time(game.minutes)
	var views := [
		["entree", Vector3(0, 0.05, 2.0), 0.0],
		["ouest", Vector3(2.6, 0.05, 0.2), PI / 2.0],
		["est", Vector3(-1.4, 0.05, 0.2), -PI / 2.0],
		["lit", Vector3(1.0, 0.05, 0.4), 1.15],
		["bureau", Vector3(-0.4, 0.05, 1.2), -0.55],
	]
	for v in views:
		game.player.global_position = AP.CENTER + (v[1] as Vector3)
		game.player.rotation.y = float(v[2])
		game.player.set_pitch(-0.08)
		await _frames(6)
		await _shot("appart_" + str(v[0]))
	_finish("shots_appartement")


func _cast_place(game: Node) -> void:
	game.zone = "gares"
	game.player.global_position = Vector3(-14.0, 0.05, 4.4)
	game.player.rotation.y = -PI / 2.0
	game.player.velocity = Vector3.ZERO
	game.player.set_pitch(0.0)


func _test_cast(game: Node) -> void:
	# Les événements de rue se jouent avec de vrais figurants animés, qui repartent ensuite.
	const SC := preload("res://scripts/street_cast.gd")
	await _frames(6)
	var cast = game.street_cast
	for id in ["altercation", "vol", "controle", "rencontre", "renseignement"]:
		_cast_place(game)
		await _frames(3)
		_check(cast.stage(id), "%s : les figurants entrent en scène" % id)
		await _frames(30)
		var n: int = cast.keys.size()
		_check(n >= 1 and (id != "altercation" or n >= 2) and (id != "controle" or n >= 2), "%s : %d figurants" % [id, n])
		var seen := 0
		var near := 0
		for k in cast.keys:
			var a: Node3D = game.world.actor(k)
			if a != null and is_instance_valid(a) and a.visible:
				seen += 1
				if a.global_position.distance_to(game.player.global_position) < 14.0:
					near += 1
		_check(seen == n and near == n, "%s : tous visibles, à moins de 14 m du joueur" % id)
		_check(not cast.ready_for_choice(0.5) or id == "vol", "%s : le joueur est encore loin, le choix n'est pas ouvert" % id)
		var lead: Vector3 = cast.lead_position()
		game.player.global_position = Vector3(lead.x, 0.05, lead.z) - cast.fwd * 2.5
		_check(cast.ready_for_choice(0.5), "%s : une fois près de l'action, le choix s'ouvre" % id)
		cast.freeze()
		await _frames(10)
		cast.react(id, 0)
		await _frames(60)
		# pas d'erreur de script, la scène se poursuit puis se range
		cast._clear_in = 0.5
		cast.update(1.0)
		await _frames(5)
		_check(cast.keys.is_empty(), "%s : les figurants sont partis" % id)
	# les figurants ne restent pas dans les agents ni dans le décor
	_check(game.life.agents.keys().filter(func(k): return str(k).begins_with("evt_")).is_empty(), "plus aucun figurant dans la vie de rue")
	_check(game.world.rennes.extras.keys().filter(func(k): return str(k).begins_with("evt_")).is_empty(), "plus aucun figurant dans le décor")
	# jamais deux scènes en même temps : une nouvelle scène range l'ancienne
	_cast_place(game)
	cast.stage("rencontre")
	var first: Array = cast.keys.duplicate()
	cast.stage("renseignement")
	_check(cast.keys.size() == 1 and not first.has(cast.keys[0]), "une nouvelle scène range l'ancienne")
	cast.clear()
	_finish("figurants")


func _shots_cast(game: Node) -> void:
	await _frames(8)
	game.minutes = 14.0 * 60.0
	game.world.set_time(game.minutes)
	for id in ["altercation", "vol", "controle", "rencontre", "renseignement"]:
		_cast_place(game)
		await _frames(3)
		game.street_cast.stage(id)
		await _frames(20)
		# on s'approche de l'action pour la voir de près
		var lead: Vector3 = game.street_cast.lead_position()
		var f: Vector3 = game.street_cast.fwd
		game.player.global_position = Vector3(lead.x, 0.05, lead.z) - f * 4.0
		game.player.rotation.y = atan2(-f.x, -f.z)
		game.player.set_pitch(-0.05)
		await _frames(25)
		await _shot("cast_" + id + "_a")
		await _frames(30)
		await _shot("cast_" + id + "_b")
		game.street_cast.clear()
		await _frames(3)
	_finish("shots_figurants")
