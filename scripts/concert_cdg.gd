class_name ConcertCdg
extends Node
# Moment d'action de la campagne : le concert de Charles-de-Gaulle, une seule fois par partie.
#
# Le soir, sur l'esplanade, le groupe attaque sa dernière chanson. La sono se coupe en plein refrain : la foule
# continue à chanter, et Nino appelle le joueur depuis le bord de la scène. Deux versions, toutes deux jouées en
# entier :
#   - « aider » : le joueur va chercher l'enceinte de secours au stand de l'asso, de l'autre côté de l'esplanade,
#     traverse le public (qui s'écarte), la branche au bord de la scène : le final repart, les gens se retournent ;
#   - « rester » : il reste dans le public, et le morceau finit avec les seules voix du quartier.
# Le lendemain, un habitant en reparle. Le metteur en scène ne déplace personne lui-même : il donne des routines
# à la vie de rue (StreetLife), comme les autres.

const AudioGen := preload("res://scripts/audio_gen.gd")
const STAGE := Vector3(210.0, 2.6, -8.6)            # enceintes de la scène
const CROWD := Vector3(211.0, 1.6, -3.4)            # le public, devant la scène
const STAND := Vector3(203.4, 0.0, 7.6)             # stand de l'asso, de l'autre côté de l'esplanade
const PLUG := Vector3(212.0, 1.32, -6.75)           # où brancher l'enceinte, au bord de la scène
const STAGE_SIDE := Vector3(216.4, 0.0, -6.6)
const FACE_S := 0.0
const FROM_M := 20.0 * 60.0                        # la dernière chanson, à la nuit tombée : à partir de 20 h…
const UNTIL_M := 21.0 * 60.0 + 15.0                # …et jusqu'à 21 h 15 (le public repart à 22 h 30)
const BAND_FROM := 17.0 * 60.0
const BAND_UNTIL := 22.0 * 60.0 + 30.0
const PRESENCE := 8.0                              # secondes passées devant la scène avant la dernière chanson
const LAST_SONG := 2                               # boucles du morceau avant la coupure
const RESCUE_WAIT := 40.0                          # sans enceinte au bout de ce délai : la foule finit seule
const CARRY_MAX := 90.0
const LOOP := AudioGen.SONG_LEN
const CHOIR_DB := -4.0
const LYRICS := ["On reste encore un peu,", "la nuit n'est pas pressée,", "et si la ville s'endort,", "on chantera pour elle."]

var game: Node
var life: StreetLife
var phase := ""                    # "" | dernier | coupure | porte | final | voix | fin
var log: Array = []                # ce qui s'est passé (tests)
var band: AudioStreamPlayer3D
var choir: AudioStreamPlayer3D
var fx: AudioStreamPlayer3D
var stand: Node3D
var speaker: Node3D                # l'enceinte de secours sur le stand…
var _held_fp: Node3D               # …dans les bras du joueur (première personne)
var _held_tp: Node3D               # …(vue extérieure)
var _plugged: Node3D               # …branchée au bord de la scène
var _singer: Node3D
var _guitar: Node3D
var _t := 0.0                      # temps dans la phase
var _ct := 0.0                     # temps depuis le début du morceau en cours (boucles calées sur LOOP)
var _near_t := 0.0
var _end_at := 0.0
var _bar := -1
var _story_until := 0.0
var _crowd_t := 0.0
var _aside := {}                   # spectateur -> sa place (il s'est écarté pour laisser passer)
var _over_day := -1                # soir où le concert est fini (le public repart, plus de musique)
var _gen_task := -1
var _band_wav: AudioStreamWAV
var _choir_wav: AudioStreamWAV
var _glow_base: Array = []
var _omni_base := 2.0
var _lights := 1.0
var _lights_to := 1.0
var _clock := 0.0
var rescue_wait := RESCUE_WAIT


func setup(g: Node) -> void:
	game = g
	life = g.life
	var r = g.world.rennes
	band = _player3d(STAGE, "Musique", 1.0)
	choir = _player3d(CROWD, "Effets", 0.0)
	fx = _player3d(CROWD, "Effets", 0.0)
	band.volume_db = 2.0              # le groupe couvre la foule ; à la coupure, la foule seule est plus douce…
	choir.volume_db = CHOIR_DB
	_build_stand(r)
	_singer = _musician(r, "scene_chanteuse", "crowd_5", Vector3(210.0, 1.2, -8.2))
	_guitar = _musician(r, "scene_guitariste", "crowd_6", Vector3(207.2, 1.2, -9.0))
	for m in r.stage_glow:
		var mi := m as MeshInstance3D
		mi.material_override = (mi.material_override as StandardMaterial3D).duplicate()
		_glow_base.append((mi.material_override as StandardMaterial3D).emission_energy_multiplier)
	if r.stage_omni != null:
		_omni_base = float(r.stage_omni.get_meta("base"))
	# le morceau est long à calculer : on le prépare en tâche de fond pendant qu'on joue
	_gen_task = WorkerThreadPool.add_task(_generate)


func _generate() -> void:
	_band_wav = AudioGen.band()
	_choir_wav = AudioGen.choir()


func _ready_audio() -> bool:
	if _gen_task >= 0:
		if not WorkerThreadPool.is_task_completed(_gen_task):
			return false
		WorkerThreadPool.wait_for_task_completion(_gen_task)
		_gen_task = -1
		band.stream = _band_wav
		choir.stream = _choir_wav
	return band.stream != null


func wait_audio() -> void:
	# tests : attendre la fin du calcul du morceau
	if _gen_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_gen_task)
		_gen_task = -1
		band.stream = _band_wav
		choir.stream = _choir_wav


func _player3d(pos: Vector3, bus: String, _v: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = bus
	p.unit_size = 9.0
	p.max_distance = 75.0
	p.position = pos
	game.world.add_child(p)
	return p


func _speaker_mesh(parent: Node3D, pos: Vector3, scale := 1.0) -> Node3D:
	# petite enceinte noire sur roulettes : caisse, haut-parleur, poignée
	var w = game.world
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	w.box(n, Vector3(0, 0.3, 0), Vector3(0.42, 0.6, 0.36), Color(0.08, 0.08, 0.09), false)
	w.cyl(n, Vector3(0, 0.36, 0.185), 0.14, 0.02, Color(0.2, 0.2, 0.22), 0.0, Vector3(PI / 2.0, 0, 0))
	w.cyl(n, Vector3(0, 0.12, 0.185), 0.05, 0.02, Color(0.2, 0.2, 0.22), 0.0, Vector3(PI / 2.0, 0, 0))
	w.box(n, Vector3(0, 0.63, 0), Vector3(0.22, 0.04, 0.05), Color(0.25, 0.25, 0.27), false)
	w.ball(n, Vector3(0.15, 0.52, 0.185), 0.015, Color(0.2, 1.0, 0.4), 2.0)
	for c in n.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if scale < 1.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return n


func _build_stand(r) -> void:
	# stand de l'asso, de l'autre côté de l'esplanade : table pliante, nappe, glacière, l'enceinte de secours
	var w = game.world
	stand = Node3D.new()
	stand.name = "StandAsso"
	r.event_eve.add_child(stand)
	w.box(stand, STAND + Vector3(0, 0.37, 0), Vector3(1.8, 0.74, 0.7), Color(0.55, 0.15, 0.15))
	w.box(stand, STAND + Vector3(0, 0.75, 0), Vector3(1.85, 0.03, 0.75), Color(0.85, 0.82, 0.75), false)
	w.box(stand, STAND + Vector3(-0.6, 0.92, 0.0), Vector3(0.45, 0.32, 0.32), Color(0.2, 0.45, 0.75), false)
	r._label(stand, "ASSO DU QUARTIER · BUVETTE", STAND + Vector3(0, 1.55, -0.3), 0.006, Color(1.0, 0.95, 0.8), true)
	speaker = _speaker_mesh(stand, STAND + Vector3(0.45, 0.77, 0.0))


func _musician(r, key: String, kind: String, pos: Vector3) -> Node3D:
	var n: Node3D = r._person(r.event_eve, pos, Color(0.5, 0.5, 0.5), PI, kind, key)
	return n


func _motion(key: String) -> NpcMotion:
	return game.world.motion_of.get(key)


# ---------------------------------------------------------------- état sauvegardé

func state() -> Dictionary:
	var f: Dictionary = game.camp.friends["nino"]
	if not f.has("concert"):
		f["concert"] = {"state": "none", "day": 0, "outcome": "", "seen": false, "recalled": false, "nino": false}
	return f["concert"]


func busy() -> bool:
	return phase != "" and phase != "fin"


func holds_nino() -> bool:
	return phase in ["dernier", "coupure", "porte", "final", "voix"]


func over_today() -> bool:
	# fini ce soir (lu dans la sauvegarde : après un rechargement, le public repart quand même)
	var st := state()
	var done_today: bool = str(st["state"]) == "done" and int(st["day"]) == game.day
	return (_over_day == game.day or done_today) and fposmod(game.minutes, 1440.0) >= 12.0 * 60.0


func on_load() -> void:
	# après un rechargement : la scène en cours s'arrête (l'état vient de la sauvegarde)
	if phase != "":
		band.stop()
		choir.stop()
		fx.stop()
		_drop_held()
		game.world.spots.erase("concert_enceinte")
		game.world.spots.erase("concert_brancher")
		if phase != "fin":
			_nino_routine("free")
		_lights_to = 1.0
	phase = "fin" if str(state()["state"]) == "done" else ""


func carrying() -> bool:
	return phase == "porte"


func eligible() -> bool:
	if phase != "" or str(state()["state"]) != "none" or game.epilogue or game.busy or game.dialog_open:
		return false
	var f: Dictionary = game.camp.friends["nino"]
	if bool(f["met"]) and int(f.get("met_day", 0)) >= game.day:
		return false                         # rencontré aujourd'hui : il l'a invité pour demain soir
	var m := fposmod(game.minutes, 1440.0)
	return game.zone == "cdg" and m >= FROM_M and m <= UNTIL_M and game.world.rennes.event_eve.visible \
		and life.has("nino") and game.player.global_position.distance_to(Vector3(211.0, 0, -4.0)) < 26.0


# ---------------------------------------------------------------- déroulé

func _story(text: String, secs: float) -> void:
	game.ui.toast(text, secs)
	_story_until = _clock + secs


func _lyrics() -> void:
	# sous-titres du refrain, une ligne par mesure (2,4 s), sauf pendant une réplique
	var bar := int(fposmod(_ct, LOOP) / (LOOP / 4.0))
	if bar == _bar:
		return
	_bar = bar
	if _clock < _story_until or not _near(30.0):
		return
	var who: String = {"dernier": "La chanteuse", "final": "Tout le monde", "coupure": "Le public", "porte": "Le public", "voix": "Le quartier"}.get(phase, "")
	game.ui.toast("♪ %s : « %s » ♪" % [who, LYRICS[bar]], LOOP / 4.0 - 0.1)


func _near(d: float) -> bool:
	return game.zone == "cdg" and game.player.global_position.distance_to(CROWD) < d


func start() -> void:
	# « Merci Charles-de-Gaulle ! Une dernière ! »
	phase = "dernier"
	_t = 0.0
	_ct = 0.0
	_bar = -1
	state()["day"] = game.day
	state()["state"] = "live"                # commencé : un rechargement ne le rejoue pas (voir Campaign.settle_events)
	_ready_audio()
	if band.stream != null:
		band.play(0.0)
	log.append("dernière chanson")
	_story("La chanteuse, au micro : « Merci Charles-de-Gaulle ! Une dernière, et vous chantez avec nous ! »", 4.2)
	_nino_routine("cheer")


func _cut() -> void:
	# la sono lâche en plein refrain : la foule continue
	phase = "coupure"
	_t = 0.0
	band.stop()
	fx.stream = AudioGen.power_cut()
	fx.position = STAGE
	fx.play()
	if choir.stream != null:
		choir.play(fposmod(_ct, LOOP))
	_lights_to = 0.12
	log.append("coupure")
	_story("Clac. La sono se coupe en plein refrain. Une seconde de silence… puis la foule continue, plus fort.", 4.5)
	_nino_routine("call")
	var mot := _motion("scene_chanteuse")
	if mot != null:
		mot.play_gesture("g_shrug")


func _call_player() -> void:
	log.append("Nino appelle")
	_story("Nino, depuis le bord de la scène, te fait signe : « Hé ! L'enceinte de secours, au stand de l'asso, de l'autre côté ! Vite ! »", 6.0)


func take_speaker() -> String:
	# le joueur prend l'enceinte au stand
	if phase != "coupure":
		return ""
	phase = "porte"
	_t = 0.0
	speaker.visible = false
	game.world.spots.erase("concert_enceinte")
	_held_fp = _speaker_mesh(game.player.cam, Vector3(0.0, -0.4, -0.56), 0.42)
	_held_tp = _speaker_mesh(game.player, Vector3(0.0, 0.72, -0.38), 1.0)
	_held_fp.rotation = Vector3(0.35, 0.0, 0.0)            # on la voit de face, un peu par-dessus
	_held_tp.rotation.y = PI
	GameSettings.play_sfx("click")
	log.append("enceinte prise")
	_story("Tu soulèves l'enceinte de secours. Lourde. Maintenant, traverser la place jusqu'à la scène.", 4.0)
	return "concert_enceinte"


func plug() -> String:
	# branchée au bord de la scène : le final repart, les gens se retournent
	if phase != "porte":
		return ""
	phase = "final"
	_t = 0.0
	_drop_held()
	_plugged = _speaker_mesh(game.world.rennes.event_eve, Vector3(PLUG.x, 1.2, PLUG.z + 0.05), 1.0)
	game.world.spots.erase("concert_brancher")
	if band.stream != null:
		band.play(fposmod(_ct, LOOP))         # le groupe reprend en mesure avec la foule
	_lights_to = 1.25
	var loops := ceilf((_ct + 0.01) / LOOP) + 1.0
	_end_at = loops * LOOP
	log.append("final relancé")
	_story("Tu enfonces la prise. Le son revient d'un coup, énorme. Le public se retourne vers toi en hurlant le refrain.", 5.0)
	for k in _audience():
		var ag = life.get_agent(k)
		if ag == null or life.is_parked(k):
			continue
		var pos: Vector3 = ag.node.global_position
		var spot: Vector3 = _aside.get(k, _spot(k))
		var to: Vector3 = game.player.global_position - pos
		life.set_routine(k, [
			{"to": pos, "act": "look", "face": atan2(-to.x, -to.z), "dur": randf_range(3.5, 5.5), "label": "se retourne vers toi"},
			{"to": spot, "act": "gesture:g_wave", "face": FACE_S + randf_range(-0.2, 0.2), "dur": 2.0, "label": "lève les bras"},
			{"to": spot, "act": "look", "face": FACE_S + randf_range(-0.2, 0.2), "dur": 1.0e6, "label": "regarde le concert"}])
	_aside.clear()
	_nino_routine("cheer")
	return "concert_brancher"


func _stay() -> void:
	# personne n'a rapporté d'enceinte : le morceau finit avec les voix du quartier
	phase = "voix"
	_t = 0.0
	_drop_held()
	speaker.visible = true
	game.world.spots.erase("concert_enceinte")
	game.world.spots.erase("concert_brancher")
	_back_to_spots()
	var loops := ceilf((_ct + 0.01) / LOOP) + 1.0
	_end_at = loops * LOOP
	choir.volume_db = CHOIR_DB + 3.0     # …et quand elle finit seule, elle chante plus fort
	log.append("la foule finit seule")
	if _near(30.0):
		_story("Personne ne rallume rien. Des téléphones s'allument un à un. La chanteuse pose son micro et chante avec eux.", 5.5)
	_nino_routine("cheer")
	var mot := _motion("scene_chanteuse")
	if mot != null:
		mot.play_gesture("g_wave")


func _finish(outcome: String) -> void:
	phase = "fin"
	_t = 0.0
	band.stop()
	choir.stop()
	choir.volume_db = CHOIR_DB
	# les applaudissements partent du premier rang et gagnent le fond de l'esplanade
	for r in [[Vector3(0, 0, -2.2), 0.0, 1.0], [Vector3(-3.0, 0, 0.0), 0.3, -1.0], [Vector3(3.0, 0, 0.6), 0.45, -1.0], [Vector3(0, 0, 3.4), 0.75, -2.0], [Vector3(-2.0, 0, 6.0), 1.1, -4.0]]:
		game.sounds.play_at("applaudissements", CROWD + r[0], float(r[2]), float(r[1]), 7.0)
	_lights_to = 1.0
	_over_day = game.day
	var seen := _near(32.0)
	var st := state()
	st["state"] = "done"
	st["outcome"] = outcome
	st["seen"] = seen
	log.append("fin : " + outcome)
	if seen:
		if outcome == "aide":
			_story("Dernier accord. L'esplanade applaudit. Nino, au micro : « Applaudissez qui vous savez ! » Il te montre du doigt.", 6.0)
		else:
			_story("Le refrain s'éteint sur la dernière syllabe, tenue par toute l'esplanade. Puis les applaudissements. Nino : « Pas besoin de sono. Ce quartier, c'est une chorale. »", 7.0)
	game.camp.decide("concert_" + outcome, game.day, "Le concert de Charles-de-Gaulle : %s." % ("tu as rapporté l'enceinte de secours" if outcome == "aide" else "la foule a fini la chanson a cappella"))
	_nino_routine("free")


func _drop_held() -> void:
	for h in [_held_fp, _held_tp]:
		if h != null:
			h.queue_free()
	_held_fp = null
	_held_tp = null


func _audience() -> Array:
	return game.quartiers._audience


func _spot(k: String) -> Vector3:
	var ag = life.get_agent(k)
	return game.quartiers._spot_of.get(k, ag.node.global_position if ag != null else Vector3.ZERO)


func _back_to_spots() -> void:
	for k in _aside.keys():
		life.set_routine(k, [{"to": _aside[k], "act": "look", "face": FACE_S + randf_range(-0.2, 0.2), "dur": 1.0e6, "label": "regarde le concert"}])
	_aside.clear()


func _nino_routine(kind: String) -> void:
	if not life.has("nino"):
		return
	match kind:
		"call":
			var to: Vector3 = game.player.global_position - STAGE_SIDE
			life.set_routine("nino", [{"to": STAGE_SIDE, "act": "gesture:g_beckon", "face": atan2(-to.x, -to.z), "dur": 2.4, "label": "t'appelle"}])
			var mot := _motion("nino")
			if mot != null:
				mot.interest = game.player
				mot.face_interest = true
		"cheer":
			life.set_routine("nino", [{"to": STAGE_SIDE, "act": "gesture:g_wave", "face": PI - 0.5, "dur": 2.6, "label": "chante avec la foule"}])
			_free_look()
		"free":
			life.set_routine("nino", [{"to": STAGE_SIDE, "act": "gesture:g_wave", "face": PI, "dur": 1.0e6, "label": "tient le bord de scène"}])
			_free_look()


func _free_look() -> void:
	var mot := _motion("nino")
	if mot != null:
		mot.interest = null
		mot.face_interest = false


func _crowd_sings(delta: float) -> void:
	# pendant la coupure, des bras se lèvent et des téléphones s'allument
	_crowd_t -= delta
	if _crowd_t > 0.0:
		return
	_crowd_t = randf_range(0.5, 1.1)
	var aud := _audience()
	if aud.is_empty():
		return
	var k: String = aud[randi() % aud.size()]
	var ag = life.get_agent(k)
	var mot := _motion(k)
	if ag == null or mot == null or life.is_parked(k) or ag.phase != "act" or mot.is_gesturing():
		return
	mot.play_gesture("g_phone" if (phase == "voix" or randf() < 0.35) else "g_wave")


func _make_way() -> void:
	# l'enceinte dans les bras : les spectateurs sur le chemin s'écartent
	var pp: Vector3 = game.player.global_position
	var dir := Vector3(PLUG.x - pp.x, 0, PLUG.z - pp.z)
	if dir.length() < 0.1:
		return
	dir = dir.normalized()
	var perp := Vector3(-dir.z, 0, dir.x)
	for k in _audience():
		if life.is_parked(k):
			continue
		var ag = life.get_agent(k)
		if ag == null:
			continue
		var pos: Vector3 = ag.node.global_position
		var rel := Vector3(pos.x - pp.x, 0, pos.z - pp.z)
		if rel.length() > 2.6 or rel.dot(dir) < -0.4:
			continue
		if _aside.has(k):
			# déjà écarté : on ne le redécale que s'il est encore dans le passage, une fois arrivé
			if absf(rel.dot(perp)) > 0.75 or rel.dot(dir) < 0.0 or ag.phase != "act":
				continue
		var s := 1.0 if rel.dot(perp) >= 0.0 else -1.0
		var to: Vector3 = pp - pos
		if not _aside.has(k):
			_aside[k] = _spot(k)
		life.set_routine(k, [{"to": pos + perp * s * 1.05, "act": "look", "face": atan2(-to.x, -to.z), "dur": 1.0e6, "label": "s'écarte pour laisser passer"}])
		if not log.has("un passage se libère"):
			log.append("un passage se libère")
			_story("« Pardon, pardon… » Devant toi, le public s'écarte sans cesser de chanter.", 3.5)


func _lights_update(delta: float) -> void:
	_lights = move_toward(_lights, _lights_to, delta * (3.0 if _lights_to > _lights else 6.0))
	var r = game.world.rennes
	for i in range(r.stage_glow.size()):
		var mat := (r.stage_glow[i] as MeshInstance3D).material_override as StandardMaterial3D
		mat.emission_energy_multiplier = float(_glow_base[i]) * _lights
	if r.stage_omni != null:
		r.stage_omni.set_meta("base", _omni_base * _lights)


func _music_duck() -> void:
	# près de la scène, la nappe de fond s'efface derrière le concert
	var mp: AudioStreamPlayer = GameSettings.music_player
	if mp == null:
		return
	var k := 0.0
	if (band.playing or choir.playing) and game.zone == "cdg":
		k = clampf(1.0 - (game.player.global_position.distance_to(CROWD) - 12.0) / 45.0, 0.0, 1.0)
	mp.volume_db = linear_to_db(maxf(0.02, 1.0 - 0.9 * k))


func _band_ambient() -> void:
	# hors de la scène jouée, le groupe joue son concert ordinaire de 17 h à 22 h 30
	if busy():
		return
	var m := fposmod(game.minutes, 1440.0)
	var want: bool = m >= BAND_FROM and m < BAND_UNTIL and game.world.rennes.event_eve.visible and not over_today() and game.zone == "cdg"
	if want and not band.playing and _ready_audio():
		band.play(randf() * LOOP)
	elif not want and band.playing:
		band.stop()


func update(delta: float) -> void:
	if game == null:
		return
	_clock += delta
	_lights_update(delta)
	_music_duck()
	_band_ambient()
	_recall_check()
	if phase == "" or phase == "fin":
		if phase == "" and eligible():
			_near_t += delta
			if _near_t >= PRESENCE and _ready_audio():
				start()
		else:
			_near_t = 0.0
		if phase == "fin":
			_t += delta
		return
	_t += delta
	_ct += delta
	_lyrics()
	if phase != "dernier":
		_crowd_sings(delta)
	# le joueur quitte l'esplanade en pleine scène : la foule finit sans lui
	if game.zone != "cdg" and phase in ["coupure", "porte"]:
		_stay()
	match phase:
		"dernier":
			if _ct >= LAST_SONG * LOOP - LOOP / 4.0 * 1.5:     # en plein milieu de la troisième mesure
				_cut()
		"coupure":
			if _t > 2.5 and not log.has("Nino appelle"):
				_call_player()
				game.world.spots["concert_enceinte"] = {"point": speaker.global_position + Vector3(0, 0.35, 0), "dot": 0.85}
			if _t > 3.0 and life.has("nino") and life.get_agent("nino").phase == "act" and life.get_agent("nino").act_t < 0.2:
				_nino_routine("call")                     # il continue de faire signe, tourné vers le joueur
			if _t > rescue_wait:
				_stay()
		"porte":
			game.world.spots["concert_brancher"] = {"point": PLUG, "dot": 0.8}
			_make_way()
			var fp: bool = game.player.view_mode == 0
			if _held_fp != null:
				_held_fp.visible = fp
				_held_tp.visible = not fp
			if _t > CARRY_MAX:
				_stay()
		"final":
			if _ct >= _end_at:
				_finish("aide")
		"voix":
			if _ct >= _end_at:
				_finish("voix")


# ---------------------------------------------------------------- souvenirs

func _recall_text(k: String) -> String:
	var st := state()
	var when := "hier soir" if int(st["day"]) == game.day - 1 else "l'autre soir"
	var woman: bool = game.quartiers.kind_of.has(k) and int(str(game.quartiers.kind_of[k]).trim_prefix("crowd_")) % 2 == 1
	if not game.quartiers.kind_of.has(k):
		woman = game.gares.prompt_for(k).ends_with("passante")
	var who := "Une passante" if woman else "Un passant"
	if k == "pieton_fleuriste":
		who = "Le fleuriste"
	match [str(st["outcome"]), bool(st["seen"])]:
		["aide", true], ["aide", false]:
			return "%s t'arrête : « C'est toi, avec l'enceinte, %s ? Toute l'esplanade s'est retournée. Le final, on l'a eu grâce à toi. »" % [who, when]
		["voix", true]:
			return "%s : « Tu étais au concert, %s ? Quand la sono a lâché et que tout le monde a continué à chanter… J'en ai encore des frissons. »" % [who, when]
		["voix", false]:
			return "%s : « Tu as raté un truc, %s : la sono a lâché pendant la dernière chanson, et c'est le quartier qui l'a finie, sans micro. »" % [who, when]
	return ""


func recall_pending() -> bool:
	var st := state()
	return str(st["state"]) == "done" and not bool(st["recalled"]) and int(st["day"]) < game.day


func recall_for(k: String) -> String:
	# un habitant (un passant piloté) en reparle, une seule fois
	if not recall_pending():
		return ""
	var t := _recall_text(k)
	if t != "":
		state()["recalled"] = true
		log.append("souvenir : " + k)
	return t


func _recall_check() -> void:
	# le lendemain, le premier passant qu'on croise de près en reparle de lui-même
	if not recall_pending() or game.busy or game.dialog_open or game.epilogue or Engine.get_process_frames() % 10 != 0:
		return
	var pp: Vector3 = game.player.global_position
	for k in life.agents:
		var key := str(k)
		if not key.begins_with("pieton_") or life.is_parked(key) or life.is_hidden(key) or life.is_talking(key):
			continue
		var ag = life.agents[k]
		if ag.zone != game.zone or (ag.node as Node3D).global_position.distance_to(pp) > 3.2:
			continue
		var t := recall_for(key)
		if t != "":
			game._attend(key, 4.5)
			game.ui.toast(t, 7.0)
		return


func nino_line() -> String:
	# ce que dit Nino si on lui parle pendant la scène, ou la première fois après
	match phase:
		"dernier":
			return "Nino : « Écoute ça ! C'est la dernière, profite ! »"
		"coupure":
			return "Nino : « L'enceinte de secours ! Au stand de l'asso, de l'autre côté de l'esplanade ! »"
		"porte":
			return "Nino : « Ici, au bord de la scène ! Branche-la ! »"
		"final", "voix":
			return "Nino chante trop fort pour t'entendre."
	var st := state()
	if str(st["state"]) == "done" and not bool(st.get("nino", false)) and int(st["day"]) < game.day:
		st["nino"] = true
		return "Nino : « Mon héros de la rallonge ! Je te dois une bière. Et un câble. »" if str(st["outcome"]) == "aide" \
			else "Nino : « T'as entendu ça, l'autre soir ? Pas besoin de sono. Ce quartier, c'est une chorale. »"
	return ""
