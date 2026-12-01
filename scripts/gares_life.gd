class_name GaresLife
extends Node
# Metteur en scène de la rue de Gares (studio → rue → métro). Il ne déplace personne lui-même :
# il donne des routines au pilote de la vie de rue (street_life.gd) et déclenche les petites scènes.
#
# Scènes lisibles sans prénom au-dessus des têtes :
#   - la passante pressée : sort de son immeuble, lève les yeux vers le panneau des départs, file au métro et descend ;
#   - la laverie : une habituée paie et s'en va, un client lui laisse le passage à la porte, attend son tour, paie, plie son linge, repart ;
#   - deux connaissances : elles se reconnaissent, l'une ralentit, l'autre fait deux pas, elles discutent (on entend
#     la suite en s'approchant), puis chacune reprend son chemin ;
#   - le fleuriste du parvis travaille ; un passant hésite devant ses seaux et repart sans rien ;
#   - avant chaque départ de train, des voyageurs filent vers les quais.
# À la sortie du studio, les scènes s'enchaînent pour qu'une minute immobile suffise à en voir au moins trois.

const Transit := preload("res://scripts/transit.gd")

# lieux (monde, quartier de Gares)
const DOOR_SE := Vector3(13.8, 0.0, -0.45)       # porte d'immeuble côté studio, près du métro
const DOOR_SW := Vector3(-17.4, 0.0, -0.45)      # porte d'immeuble côté studio, vers l'arrêt de bus
const DOOR_NW := Vector3(-8.4, 0.0, 8.45)        # porte d'immeuble en face, côté ouest
const BOARD := Vector3(18.4, 0.0, 4.0)            # devant le panneau des départs
const METRO_TOP := Vector3(15.0, 0.0, 1.2)        # haut de l'escalier du métro
const METRO_LOW := Vector3(17.6, -1.75, 1.2)      # en bas des marches (on y disparaît, on en remonte)
const PLATFORM := Vector3(20.6, 0.0, 7.6)         # portillon des quais
const LAV_QUEUE := Vector3(14.95, 0.0, 10.05)     # laverie : on attend son tour près de l'entrée
const LAV_PAY := Vector3(15.85, 0.0, 10.2)        # laverie : devant la centrale de paiement
const LAV_FOLD := Vector3(11.0, 0.0, 11.75)       # laverie : table de pliage
const CART := Vector3(6.0, 0.0, 6.8)              # charrette du fleuriste, devant les immeubles d'en face (Malo attend sur le parvis)
const FACE_E := -PI / 2.0                          # tourné vers +x
const FACE_W := PI / 2.0
const FACE_N := PI                                 # vers +z (le nord de la rue)
const FACE_S := 0.0                                # vers -z

const TALKS := [
	[["Claire", "Malik ? Ça alors !"], ["Malik", "Claire ! Tu es toujours dans le quartier ?"],
		["Claire", "Toujours au-dessus de la boulangerie. Le four me réveille à quatre heures."],
		["Malik", "Moi j'ai déménagé à Sainte-Anne. Je repasse pour la laverie, la mienne est en panne."],
		["Claire", "Viens au concert de l'esplanade un de ces soirs."], ["Malik", "Promis. File, ton métro !"]],
	[["Claire", "Malik ! Deux fois en une semaine, c'est louche."], ["Malik", "Je te suis, c'est évident."],
		["Claire", "Tu as vu le panneau ? Encore un TER supprimé."], ["Malik", "Comme d'habitude. On se fait un café samedi ?"],
		["Claire", "Samedi, oui. Celui des quais, pas l'autre."], ["Malik", "Celui des quais. À samedi !"]],
]

var game: Node
var life: StreetLife
var timers := {}            # scène -> secondes avant le prochain départ
var met := false            # les deux connaissances se sont reconnues dans cette scène
var _talk := []             # répliques en cours
var _talk_i := 0
var _talk_t := 0.0
var _talk_n := 0
var _was_inside := true
var _burst_t := -1.0        # sortie du studio : enchaînement garanti
var heard: Array = []       # répliques effectivement affichées au joueur (tests)
var _nav_i := 0
var paused := false         # tests qui mesurent autre chose : plus aucune scène ne démarre


func setup(g: Node) -> void:
	game = g
	life = g.life
	_build_stall()
	var cast := {"pieton_pressee": ["crowd_7", "presse"], "pieton_habituee": ["crowd_5", "presse"], "pieton_client": ["crowd_2", "flaneur"],
		"pieton_claire": ["crowd_1", "flaneur"], "pieton_malik": ["crowd_6", "flaneur"], "pieton_fleuriste": ["crowd_4", "flaneur"],
		"pieton_hesitant": ["crowd_0", "flaneur"], "pieton_nav0": ["crowd_2", "presse"], "pieton_nav1": ["crowd_5", "presse"],
		"pieton_nav2": ["crowd_0", "presse"], "pieton_nav3": ["crowd_1", "presse"]}
	for k in cast:
		game.spawn_pedestrian(k, cast[k][0], DOOR_SE, 0.0, cast[k][1], [{"park": true}], {"zone": "gares"})
	life.set_routine("pieton_fleuriste", _florist_routine())
	life.get_agent("pieton_fleuriste").node.global_position = CART + Vector3(0, 0, 0.9)
	timers = {"pressee": 4.0, "laverie": 20.0, "amis": 9.0, "hesitant": 30.0, "nav": 6.0}


func _build_stall() -> void:
	# Charrette du fleuriste sur le parvis, seaux de fleurs autour (obstacles réels : ils sont sur le plan de marche).
	var w = game.world
	w.box(w, CART + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 0.85), Color(0.42, 0.3, 0.2))
	w.box(w, CART + Vector3(0, 1.75, 0.05), Vector3(1.9, 0.06, 1.2), Color(0.86, 0.36, 0.3), false)
	for px in [-0.75, 0.75]:
		w.box(w, CART + Vector3(px, 1.3, 0.55), Vector3(0.05, 0.9, 0.05), Color(0.25, 0.22, 0.2), false)
	var cols := [Color(0.95, 0.85, 0.2), Color(0.9, 0.3, 0.45), Color(0.95, 0.95, 0.9), Color(0.55, 0.3, 0.75)]
	for i in range(4):
		var bp: Vector3 = CART + [Vector3(-1.2, 0, -0.7), Vector3(1.2, 0, -0.7), Vector3(-1.15, 0, 0.2), Vector3(1.15, 0, 0.2)][i]
		w.cyl(w, bp + Vector3(0, 0.22, 0), 0.2, 0.44, Color(0.35, 0.38, 0.42))
		for k in range(5):
			w.ball(w, bp + Vector3(cos(k * 1.3) * 0.11, 0.55 + 0.05 * (k % 2), sin(k * 1.3) * 0.11), 0.08, cols[i])
	for k in range(6):
		w.ball(w, CART + Vector3(-0.6 + k * 0.24, 0.98, -0.1 + 0.08 * (k % 2)), 0.09, cols[k % 4])


func _florist_routine() -> Array:
	# Il travaille : arrange la charrette, va chercher un seau, revient, recommence (gestes différents à chaque place).
	return [
		{"to": CART + Vector3(0, 0, 0.75), "act": "gesture:ual_interact", "face": FACE_S, "dur": Vector2(4, 7), "label": "arrange ses fleurs"},
		{"to": CART + Vector3(-1.75, 0, -0.75), "act": "gesture:ual_pickup", "face": FACE_E, "dur": 2.4, "label": "prend un seau"},
		{"to": CART + Vector3(0.2, 0, 0.75), "act": "gesture:g_take", "face": FACE_S, "dur": Vector2(3, 5), "label": "compose un bouquet"},
		{"to": CART + Vector3(1.75, 0, 0.75), "act": "gesture:ual_pickup", "face": FACE_W, "dur": 2.4, "label": "remplit un seau"},
		{"to": CART + Vector3(0, 0, 0.75), "act": "look", "face": FACE_S, "dur": Vector2(3, 6), "label": "guette les clients"},
	]


# ---------- boucle ----------

func update(delta: float) -> void:
	if paused or game == null or game.epilogue or game.zone != "gares" and not _any_busy():
		return
	var h := fposmod(game.minutes, 1440.0) / 60.0
	var day_time := h >= 7.0 and h < 22.0
	# sortie du studio : les scènes s'enchaînent tout de suite (une minute immobile suffit à en voir trois)
	var inside: bool = Rect2(-3.2, -7.0, 6.4, 5.9).has_point(Vector2(game.player.global_position.x, game.player.global_position.z))
	if _was_inside and not inside and day_time and _burst_t < 0.0:
		_burst_t = 120.0
		timers["pressee"] = minf(float(timers["pressee"]), 2.0)
		timers["amis"] = minf(float(timers["amis"]), 5.0)
		timers["laverie"] = minf(float(timers["laverie"]), 10.0)
		timers["hesitant"] = minf(float(timers["hesitant"]), 16.0)
	_was_inside = inside
	if _burst_t >= 0.0:
		_burst_t -= delta
	if not day_time:
		return
	for k in timers.keys():
		timers[k] = float(timers[k]) - delta
	if float(timers["pressee"]) <= 0.0 and life.is_parked("pieton_pressee"):
		_start_pressee()
	if float(timers["laverie"]) <= 0.0 and life.is_parked("pieton_client") and life.is_parked("pieton_habituee"):
		_start_laverie()
	if float(timers["amis"]) <= 0.0 and life.is_parked("pieton_claire") and life.is_parked("pieton_malik"):
		_start_amis()
	if float(timers["hesitant"]) <= 0.0 and life.is_parked("pieton_hesitant"):
		_start_hesitant()
	if float(timers["nav"]) <= 0.0:
		_start_navetteur()
	_watch_friends(delta)


func _any_busy() -> bool:
	return not life.is_parked("pieton_claire") or not life.is_parked("pieton_malik")


# ---------- scènes ----------

func _start_pressee() -> void:
	timers["pressee"] = randf_range(45.0, 80.0)
	life.set_routine("pieton_pressee", [
		{"from": DOOR_SE, "yaw": FACE_N, "from_label": "sort de son immeuble", "to": BOARD, "act": "look", "face": FACE_E, "dur": 2.8, "label": "regarde les départs"},
		{"to": BOARD + Vector3(-0.4, 0, -0.6), "act": "gesture:g_phone", "face": FACE_W, "dur": 1.6, "label": "regarde l'heure"},
		{"to": METRO_TOP, "speed": 1.45, "act": "descend", "dir": Vector3(1, 0, 0), "len": 2.6, "drop": 1.75, "dur": 3.2, "face": FACE_E, "label": "file au métro"},
		{"park": true}])


func _start_laverie() -> void:
	timers["laverie"] = randf_range(70.0, 110.0)
	life.set_routine("pieton_client", [
		{"from": DOOR_NW, "yaw": FACE_S, "from_label": "sort de chez lui, son sac de linge", "to": LAV_QUEUE, "act": "look", "face": FACE_E, "dur": 3.5, "label": "attend son tour"},
		{"to": LAV_PAY, "act": "gesture:ual_interact", "face": FACE_E, "dur": 3.5, "label": "paie au comptoir"},
		{"to": LAV_FOLD, "act": "gesture:g_take", "face": FACE_N, "dur": 6.0, "label": "plie son linge"},
		{"to": DOOR_SW, "act": "vanish", "face": FACE_S, "dur": 1.0, "label": "rentre chez lui"},
		{"park": true}])
	# l'habituée finit de payer et sort au moment où le client arrive à la porte : il lui laisse le passage
	get_tree().create_timer(13.0, false).timeout.connect(func():
		if life.is_parked("pieton_habituee"):
			life.set_routine("pieton_habituee", [
				{"from": LAV_PAY, "yaw": FACE_E, "from_label": "à la centrale", "to": LAV_PAY, "act": "gesture:ual_interact", "face": FACE_E, "dur": 2.5, "label": "paie sa machine"},
				{"to": PLATFORM, "act": "vanish", "face": FACE_E, "dur": 1.0, "speed": 1.1, "label": "part prendre son train"},
				{"park": true}]))


func _start_amis() -> void:
	# Malik remonte du métro et part vers l'ouest ; Claire sort de chez elle un peu plus tard et va au métro :
	# ils se croisent vers le milieu de la rue, devant la laverie.
	timers["amis"] = randf_range(90.0, 140.0)
	met = false
	life.set_routine("pieton_malik", [
		{"from": METRO_LOW, "rise_to": METRO_TOP + Vector3(0.1, 0, 0), "yaw": FACE_W, "from_label": "remonte du métro", "to": DOOR_SW, "act": "vanish", "face": FACE_S, "dur": 1.0, "label": "rentre chez lui"},
		{"park": true}])
	get_tree().create_timer(3.0, false).timeout.connect(func():
		life.set_routine("pieton_claire", [
			{"from": DOOR_NW, "yaw": FACE_S, "from_label": "sort de son immeuble", "to": METRO_TOP, "act": "descend", "dir": Vector3(1, 0, 0), "len": 2.6, "drop": 1.75, "dur": 3.0, "face": FACE_E, "label": "descend au métro"},
			{"park": true}]))


func _watch_friends(delta: float) -> void:
	var a = life.get_agent("pieton_claire")
	var b = life.get_agent("pieton_malik")
	if a == null or b == null:
		return
	if not met and a.node.visible and b.node.visible and a.phase == "go" and b.phase in ["go", "rise"]:
		var d: float = Vector2(a.node.global_position.x - b.node.global_position.x, a.node.global_position.z - b.node.global_position.z).length()
		if d < 9.5:
			# ils se reconnaissent, même d'un trottoir à l'autre : elle ralentit, il traverse vers elle
			met = true
			var pa: Vector3 = a.node.global_position
			var pb: Vector3 = b.node.global_position
			var u: Vector3 = (pb - pa)
			u.y = 0.0
			u = u.normalized()
			var mid: Vector3 = pa + u * minf(1.8, d * 0.3)
			var ya := atan2(-u.x, -u.z)
			life.push_task("pieton_claire", {"to": mid - u * 0.55, "speed": 0.45, "act": "talk", "with": "pieton_malik", "face": ya, "dur": 18.0, "label": "retrouve une connaissance"})
			life.push_task("pieton_malik", {"to": mid + u * 0.55, "speed": 0.9, "act": "talk", "with": "pieton_claire", "face": ya + PI, "dur": 18.0, "label": "retrouve une connaissance"})
			_talk = TALKS[_talk_n % TALKS.size()]
			_talk_n += 1
			_talk_i = 0
			_talk_t = 0.6
	if _talk_i < _talk.size() and life.is_talking("pieton_claire") and life.is_talking("pieton_malik"):
		_talk_t -= delta
		if _talk_t <= 0.0:
			_talk_t = 2.9
			var line: Array = _talk[_talk_i]
			_talk_i += 1
			if _talk_i == 1 and game.zone == "gares":
				# leurs voix, à l'endroit où ils parlent ; quand ils repartent, elles s'éloignent avec eux et s'éteignent
				for kk in [["pieton_claire", "murmure_b"], ["pieton_malik", "murmure"]]:
					var who_k: String = kk[0]                       # la conversation finit dès que l'un des deux repart
					game.sounds.attach(str(kk[1]), life.get_agent(who_k).node, -9.0, func(): return not (life.is_talking("pieton_claire") and life.is_talking("pieton_malik")), 40.0, 4.0, 3.0, Vector3(0, 1.55, 0))
			var who := "pieton_claire" if line[0] == "Claire" else "pieton_malik"
			var mot: NpcMotion = game.world.motion_of.get(who)
			if mot != null and not mot.is_gesturing():
				mot.play_gesture(["g_shrug", "g_wave", "g_hand_out"][_talk_i % 3])
			# on n'entend la conversation qu'en s'approchant
			var mid2: Vector3 = (a.node.global_position + b.node.global_position) * 0.5
			if Vector2(mid2.x - game.player.global_position.x, mid2.z - game.player.global_position.z).length() < 8.0:
				game.ui.toast("%s : « %s »" % [line[0], line[1]], 2.8)
				heard.append(line[1])


const WOMEN := ["pieton_pressee", "pieton_habituee", "pieton_claire", "pieton_nav1", "pieton_nav3"]


func prompt_for(key: String) -> String:
	if key == "pieton_fleuriste":
		return "Parler au fleuriste"
	return "Parler à la passante" if WOMEN.has(key) else "Parler au passant"


func talk_heard() -> bool:
	# Une conversation de passants est en cours et le joueur est assez près pour l'entendre.
	if not (life.is_talking("pieton_claire") and life.is_talking("pieton_malik")):
		return false
	var a: Vector3 = life.get_agent("pieton_claire").node.global_position
	return Vector2(a.x - game.player.global_position.x, a.z - game.player.global_position.z).length() < 8.0


func _start_hesitant() -> void:
	timers["hesitant"] = randf_range(60.0, 100.0)
	life.set_routine("pieton_hesitant", [
		{"from": DOOR_SE, "yaw": FACE_N, "from_label": "sort de son immeuble", "to": CART + Vector3(0, 0, -1.0), "act": "look", "face": FACE_N, "dur": 3.0, "label": "regarde les fleurs"},
		{"to": CART + Vector3(-1.0, 0, -1.05), "act": "look", "face": FACE_N - 0.4, "dur": 2.4, "label": "hésite"},
		{"to": CART + Vector3(-1.05, 0, -1.1), "act": "gesture:g_shrug", "face": FACE_N, "dur": 1.6, "label": "renonce"},
		{"to": DOOR_SW, "act": "vanish", "face": FACE_S, "dur": 1.0, "label": "repart sans rien"},
		{"park": true}])


func _start_navetteur() -> void:
	# Les départs rythment la rue : à moins de huit minutes d'un train, les voyageurs se pressent vers les quais.
	var soon := false
	for dep in Transit.next_departures(game.minutes, 1):
		soon = int(dep["time"]) - int(game.minutes) <= 8
	timers["nav"] = randf_range(7.0, 13.0) if soon else randf_range(22.0, 40.0)
	for i in range(4):
		var k := "pieton_nav%d" % ((_nav_i + i) % 4)
		if not life.is_parked(k):
			continue
		_nav_i += i + 1
		var origins := [[DOOR_SW, FACE_N, "sort de son immeuble"], [DOOR_SE, FACE_N, "sort de son immeuble"], [DOOR_NW, FACE_S, "sort de son immeuble"]]
		var o: Array = origins[randi() % origins.size()]
		if randf() < 0.35 and not soon:
			# un voyageur qui arrive : il sort des quais et descend au métro
			life.set_routine(k, [
				{"from": PLATFORM, "yaw": FACE_W, "from_label": "arrive du train", "to": METRO_TOP, "act": "descend", "dir": Vector3(1, 0, 0), "len": 2.6, "drop": 1.75, "dur": 3.0, "face": FACE_E, "label": "descend au métro"},
				{"park": true}])
		else:
			life.set_routine(k, [
				{"from": o[0], "yaw": o[1], "from_label": str(o[2]), "to": PLATFORM, "speed": 1.15 if soon else 0.9, "act": "vanish", "face": FACE_E, "dur": 1.0, "label": "part prendre son train"},
				{"park": true}])
		return
