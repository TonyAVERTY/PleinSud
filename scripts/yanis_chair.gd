class_name YanisChair
extends Node
# Moment triste de la campagne : l'appel remis à demain. Une seule fois par partie.
#
# La veille d'un prélèvement de loyer (le jour d'échéance, à partir de 20 h), Yanis appelle. Trois issues :
#   - décrocher : il voulait entendre ta voix, et te montre la deuxième chaise qu'il vient d'installer sur son balcon ;
#   - « Je te rappelle après », puis rappeler avant de dormir : même chaise, montrée au rappel ;
#   - oublier de rappeler : au réveil, un vocal (la chaise qui racle le carrelage, puis sa phrase). On peut le
#     rappeler ensuite et renouer.
# Le souvenir est enregistré (yanis_chair dans la sauvegarde, pas dans les souvenirs que Yanis évoque au repas). À Montpellier, à la terrasse, Yanis montre son balcon : « Tu la vois mieux, en vrai ? »,
# suivi d'un vrai silence. Les conditions des trois fins ne changent pas.

const Transit := preload("res://scripts/transit.gd")
const FROM_M := 20.0 * 60.0
const VOICE_DELAY := 2.5          # au réveil, le vocal arrive juste après le bandeau du matin
const SILENCE := 4.0              # Montpellier : le silence après la question

var game: Node
var log: Array = []
var _voice_t := -1.0
var enabled := true               # les tests qui ne portent pas sur cet appel le coupent


func setup(g: Node) -> void:
	game = g


func state() -> Dictionary:
	return game.camp.yanis_chair


func shown() -> bool:
	# Yanis a montré la chaise (au téléphone, ou au moins dans son vocal)
	return str(state()["outcome"]) != ""


func eligible() -> bool:
	var c = game.camp
	return enabled and str(state()["state"]) == "none" and game.day == int(c.rent_due_day) and str(c.rent_status) != "paid" \
		and fposmod(game.minutes, 1440.0) >= FROM_M and not game.epilogue and game.zone != "montpellier" \
		and game._can_act() and not game.dying and not (game.concert != null and game.concert.busy())     # pas en plein concert


func ring() -> void:
	# le téléphone vibre : Yanis appelle
	state()["state"] = "ringing"
	state()["day"] = game.day
	log.append("Yanis appelle")
	GameSettings.play_sfx("phone")
	game.open_dialog("Yanis t'appelle", "Le téléphone vibre dans ta poche. « Yanis », avec la photo de classe en fond d'écran. Demain matin, le loyer part.",
		[{"label": "Décrocher.", "do": "chair:pickup"}, {"label": "Répondre par message : « Je te rappelle après. »", "do": "chair:later"}], false)


func do(arg: String) -> void:
	match arg:
		"pickup":
			_call_start("pickup")
		"later":
			state()["state"] = "later"
			log.append("je te rappelle après")
			GameSettings.play_sfx("message")
			game.ui.toast("Tu tapes : « Je te rappelle après. » Yanis : « Ok ! Pas trop tard, j'ai un truc à te montrer. »", 6.0)
		"show":
			_show_chair()
		"end":
			_end_call()
		"voice_call":
			_call_start("renoue")
		"voice_later":
			state()["state"] = "vocal_lu"
			game.ui.toast("Le vocal reste là, en haut de tes messages.", 4.0)
		"mtp":
			_mtp_look()


func intercept_call() -> bool:
	# appel lancé depuis le téléphone : le rappel promis, ou celui qui renoue après le vocal
	match str(state()["state"]):
		"later":
			_call_start("rappel")
			return true
		"vocal", "vocal_lu":
			_call_start("renoue")
			return true
	return false


func _call_start(kind: String) -> void:
	var st := state()
	st["state"] = "en_appel"
	st["kind"] = kind
	# appel à part : il ne remplace pas l'appel du jour et ne touche pas à l'amitié (les conditions des fins ne bougent pas)
	if game.phone_open:
		game.toggle_phone()
	GameSettings.play_sfx("phone")
	log.append("appel : " + kind)
	match kind:
		"pickup":
			game.open_dialog("Yanis · appel", game._gull("« Demain, c'est ton loyer, hein ? Je dis rien. Je voulais juste entendre ta voix. »"),
				[{"label": "« Ça va aller. »", "do": "chair:show"}, {"label": game._gull("« Je suis pas {sûr|sûre} d'y arriver. »"), "do": "chair:show"}], false)
		"rappel":
			game.open_dialog("Yanis · appel", "« Ah, t'as rappelé ! Attends, attends, bouge pas. »",
				[{"label": "« Je bouge pas. »", "do": "chair:show"}], false)
		"renoue":
			game.open_dialog("Yanis · appel", "« … Salut. » Un silence. « T'inquiète. Hier, c'était rien. »",
				[{"label": game._gull("« Pardon. Je me suis {endormi|endormie} avec le téléphone dans la main. »"), "do": "chair:show"},
				{"label": "« Montre-moi, maintenant. »", "do": "chair:show"}], false)


func _show_chair() -> void:
	GameSettings.play_sfx("chaise")
	var kind := str(state().get("kind", "pickup"))
	var lead := "Un raclement de pieds sur du carrelage. « Attends, je retourne le téléphone. »" if kind != "renoue" \
		else "Il retourne le téléphone sans rien dire."
	game.open_dialog("Yanis · appel", lead + " À l'écran, son balcon : une deuxième chaise, vert passé, avec un coussin rayé, coincée devant la porte-fenêtre. « Je l'ai montée ce soir. Elle bloque la porte. Mais elle est là. »",
		[{"label": "« Elle est moche. Je l'adore. »", "do": "chair:end"}, {"label": "« Garde-la-moi. »", "do": "chair:end"}], false)


func _end_call() -> void:
	var st := state()
	var c = game.camp
	var kind := str(st.get("kind", "pickup"))
	var outcome: String = {"pickup": "decroche", "rappel": "rappele", "renoue": "oublie_renoue"}[kind]
	st["state"] = "fini"
	st["outcome"] = outcome
	c.decide("yanis_chaise_" + outcome, game.day, {"decroche": "Tu as décroché : Yanis t'a montré la deuxième chaise de son balcon.",
		"rappele": "Tu as rappelé Yanis avant de dormir : il t'a montré la deuxième chaise.",
		"oublie_renoue": "Tu as rappelé Yanis après son vocal : il t'a montré la chaise quand même."}[outcome])
	c.add_notif("appel_chaise_%d" % game.day, "Yanis", "Appel avec Yanis", "Appel du jour %d.\nYanis t'a montré la deuxième chaise de son balcon : vert passé, coussin rayé, coincée devant la porte-fenêtre." % game.day)
	c.read_notif("appel_chaise_%d" % game.day)
	log.append("fin : " + outcome)
	GameSettings.play_sfx("message")
	game.ui.toast({"decroche": "Yanis : « Va dormir. Demain, tu me dis pour le loyer. »", "rappele": "Yanis : « Merci d'avoir rappelé. Allez, file. »",
		"oublie_renoue": "Yanis : « On est bons. On est toujours bons. »"}[outcome], 5.0)
	game._refresh()


func end_of_day() -> void:
	# minuit passé sans avoir rappelé : Yanis laisse un vocal, qu'on trouve au réveil
	var st := state()
	if str(st["state"]) == "later":
		st["state"] = "vocal"
		st["outcome"] = "oublie"
		game.camp.decide("yanis_chaise_oublie", game.day, "Tu avais promis de rappeler Yanis. Tu as oublié.")
		game.camp.add_notif("yanis_vocal_%d" % (game.day + 1), "Yanis", "Message vocal · 0:14",
			"Un raclement de pieds de chaise sur du carrelage. Un souffle. « Je voulais juste te montrer. Enfin… demain, si t'as le temps. »")
		log.append("vocal")
		_voice_t = VOICE_DELAY


func _play_voice() -> void:
	# le vocal, au réveil : on l'entend avant de le lire
	game.camp.read_notif("yanis_vocal_%d" % game.day)
	GameSettings.play_sfx("chaise")
	log.append("vocal écouté")
	game.open_dialog("Message vocal · Yanis", "Arrivé à 0 h 41. Quatorze secondes. D'abord un raclement de pieds de chaise sur du carrelage, un souffle, puis sa voix, plus basse que d'habitude :\n\n« Je voulais juste te montrer. Enfin… demain, si t'as le temps. »",
		[{"label": "Le rappeler.", "do": "chair:voice_call"}, {"label": "Plus tard.", "do": "chair:voice_later"}], false)


func on_load() -> void:
	# après un rechargement : le vocal pas encore écouté arrive de nouveau, une fois
	_voice_t = VOICE_DELAY if str(state()["state"]) == "vocal" else -1.0


func update(delta: float) -> void:
	if game == null:
		return
	if eligible():
		ring()
		return
	if _voice_t >= 0.0 and str(state()["state"]) == "vocal":
		if game._can_act() and not game.epilogue:
			_voice_t -= delta
			if _voice_t < 0.0:
				_play_voice()


# ---------------------------------------------------------------- Montpellier

func mtp_dialog() -> bool:
	# à la terrasse, avant de parler du balcon : Yanis le montre du menton
	if not shown():
		return false
	game.open_dialog("La terrasse", "Yanis lève le menton vers le bout de la place : son balcon, la table bistro, la guirlande. Deux chaises. La deuxième, vert passé, devant la porte-fenêtre.",
		[{"label": "Regarder.", "do": "chair:mtp"}], false)
	return true


func _mtp_look() -> void:
	game.busy = true
	game.player.controls_enabled = false
	log.append("Montpellier : le balcon")
	var o: Vector3 = Transit.ZONES["montpellier"]["origin"]
	var target: Vector3 = o + Vector3(-20.0, 0.9, -13.0)
	var p = game.player
	var to: Vector3 = target - p.look_origin()
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-to.x, -to.z), k)
		p.set_pitch(lerpf(p.pitch, atan2(to.y, Vector2(to.x, to.z).length()), k)), 0.0, 1.0, 1.4)
	var mot: NpcMotion = game.world.motion_of.get("yanis")
	if mot != null:
		mot.play_gesture("g_hand_out")
	await get_tree().create_timer(1.6).timeout
	game.ui.toast("Yanis : « Tu la vois mieux, en vrai ? »", 3.2)
	await get_tree().create_timer(3.2 + SILENCE).timeout          # personne ne dit rien
	log.append("silence")
	state()["mtp"] = true
	game.busy = false
	game._epi_meal(3)
