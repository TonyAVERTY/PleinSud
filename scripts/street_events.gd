extends RefCounted
# Événements de rue : environ un par jour, quand le joueur est dehors et libre. Chaque événement est une scène à choix
# avec ses conséquences (argent, réputation du quartier, chaleur policière, santé). Passer son chemin est un choix
# comme un autre : il est mémorisé (« ignoré ») et pèse sur la réputation.
# Effets d'un choix : money, rep, heat, health, ignore (true : compte comme une aide refusée), control (contrôle de police).

const EVENTS := {
	"altercation": {"title": "Des cris dans la rue", "min_act": 1, "weight": 3,
		"text": "Deux hommes s'empoignent devant une vitrine. L'un d'eux te remarque : « Toi, là-bas. Tu as tout vu, hein ? Dis-lui qu'il a tort. » Les passants s'écartent, personne ne bouge.",
		"choices": [
			{"label": "Intervenir et les séparer.", "fx": {"rep": 8, "heat": 10, "health": -1.0}, "after": "Tu prends un coup à l'épaule, mais ils reculent. Quelqu'un dans le petit attroupement hoche la tête. Un agent a dû entendre le bruit."},
			{"label": "Calmer les choses à la parole.", "fx": {"rep": 4}, "after": "Ta voix tient mieux que tes poings. Les deux hommes se séparent en grommelant. Tu as gagné un peu de respect."},
			{"label": "Passer ton chemin.", "fx": {"rep": -3, "ignore": true}, "after": "Tu changes de trottoir. Derrière toi, un cri, un bruit sourd. Quelqu'un te regarde partir, et s'en souviendra."}]},
	"vol": {"title": "Au voleur !", "min_act": 1, "weight": 3,
		"text": "Un gamin arrache le sac d'une vieille dame et file droit sur toi. Elle crie, tout le monde regarde. Il va passer à ta portée dans deux secondes.",
		"choices": [
			{"label": "Lui barrer la route.", "fx": {"rep": 10, "health": -0.5, "money": 20}, "after": "Tu le bloques, il lâche le sac. La vieille dame te serre le bras et te glisse un billet. « Ceux comme vous, on n'en voit plus. »"},
			{"label": "Lui faire un croche-pied.", "fx": {"rep": 5, "heat": 15}, "after": "Il s'étale. Le sac rebondit. La foule applaudit. Un agent, plus loin, tourne la tête vers toi."},
			{"label": "Le laisser filer.", "fx": {"rep": -5, "ignore": true}, "after": "Le gamin disparaît. La vieille dame te dévisage un long moment, sans rien dire. Les autres aussi."}]},
	"controle": {"title": "Un barrage de police", "min_act": 1, "weight": 2,
		"text": "Deux agents contrôlent les passants à l'angle de la rue. L'un d'eux te désigne du menton : « Vous. Approchez. » Tes mains sont moites.",
		"choices": [
			{"label": "Montrer tes papiers, calmement.", "fx": {"control": true}, "after": ""},
			{"label": "Faire demi-tour.", "fx": {"rep": -2, "heat": 15}, "after": "Tu tournes les talons comme si de rien n'était. Ils t'ont vu faire. Ils ne bougent pas, mais ils notent."},
			{"label": "Courir.", "fx": {"rep": -5, "heat": 30, "health": -0.5}, "after": "Tu files entre deux immeubles, le cœur à tout rompre. Ils ne te poursuivent pas, mais ton visage est maintenant dans leur carnet."}]},
	"rencontre": {"title": "Un inconnu t'aborde", "min_act": 2, "weight": 2,
		"text": "Un homme sort d'un porche et te glisse, sans te regarder : « Cent euros pour porter ce sac jusqu'à la gare. Tu ne l'ouvres pas. Tu ne parles à personne. » Il sent la peur.",
		"choices": [
			{"label": "Accepter le sac.", "fx": {"money": 100, "heat": 15, "rep": -4}, "after": "Le sac est plus lourd qu'il n'y paraît. Tu le déposes à la gare, quelqu'un le prend sans un mot. Les billets sont dans ta poche. Ton ventre est noué."},
			{"label": "Refuser poliment.", "fx": {"rep": 2}, "after": "Il hausse les épaules et disparaît dans le porche. Tu ne sauras jamais ce qu'il y avait dans ce sac."},
			{"label": "Le menacer d'appeler la police.", "fx": {"rep": -3, "heat": -10}, "after": "Il pâlit et s'enfuit. Tu as peut-être évité un ennui, mais dans la rue on n'aime pas ceux qui menacent d'appeler les flics."}]},
	"renseignement": {"title": "Un conseil dans l'escalier", "min_act": 1, "weight": 1,
		"text": "Une voisine t'arrête, à voix basse : « Je ne sais pas ce que tu fais, mais les agents sont passés poser des questions sur toi. Ne dis pas que c'est moi. »",
		"choices": [
			{"label": "La remercier et rester discret.", "fx": {"rep": 3, "heat": -10}, "after": "Elle disparaît derrière sa porte. Tu fais attention aux fenêtres, aux voitures. Tu te sens un peu moins surveillé."},
			{"label": "Lui demander ce qu'ils ont dit.", "fx": {"rep": 1}, "after": "« Ils cherchaient quelqu'un de ta taille. Ils n'ont rien de plus. » Elle referme la porte avant que tu puisses poser une autre question."}]},
}


static func pick(act: int, heat: int, last: String, seed_val: int) -> String:
	# Un événement qui a lieu aujourd'hui : jamais deux fois de suite le même ; les contrôles reviennent plus souvent
	# quand le quartier est chaud.
	var pool: Array = []
	for id in EVENTS:
		var e: Dictionary = EVENTS[id]
		if id == last or act < int(e["min_act"]):
			continue
		var w := int(e["weight"]) + (2 if id == "controle" and heat >= 30 else 0)
		for i in w:
			pool.append(id)
	if pool.is_empty():
		return ""
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return str(pool[r.randi_range(0, pool.size() - 1)])
