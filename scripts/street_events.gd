extends RefCounted
# Événements de rue : environ un par jour, quand le joueur est dehors et libre. Chaque événement est une scène à choix
# avec ses conséquences (argent, réputation du quartier, chaleur policière, santé). Passer son chemin est un choix
# comme un autre : il est mémorisé (« ignoré ») et pèse sur la réputation.
# Effets d'un choix : money, rep, heat, health, ignore (true : compte comme une aide refusée), control (contrôle de police).

const EVENTS := {
	"altercation": {"title": "Des cris dans la rue", "min_act": 1, "weight": 3,
		"text": "Des cris devant une vitrine : deux hommes en viennent aux mains. Une voix te vise : « Toi, là-bas. Tu as tout vu, hein ? Dis-lui qu'il a tort. » Autour de toi, personne ne bouge.",
		"choices": [
			{"label": "Intervenir et les séparer.", "fx": {"rep": 8, "heat": 10, "health": -1.0}, "after": "Tu prends un coup à l'épaule, mais ils reculent. Un murmure approbateur dans le petit attroupement. Un agent a dû entendre le bruit."},
			{"label": "Calmer les choses à la parole.", "fx": {"rep": 4}, "after": "Ta voix tient mieux que tes poings. Les deux hommes se séparent en grommelant. Tu as gagné un peu de respect."},
			{"label": "Passer ton chemin.", "fx": {"rep": -3, "ignore": true}, "after": "Tu changes de trottoir. Derrière toi, un cri, un bruit sourd. Des regards te suivent, et s'en souviendront."}]},
	"vol": {"title": "Au voleur !", "min_act": 1, "weight": 3,
		"text": "« Au voleur ! » Le sac d'une vieille dame vient d'être arraché, et le gamin file droit sur toi. Tout le monde regarde. Dans deux secondes, il passe à ta portée.",
		"choices": [
			{"label": "Lui barrer la route.", "fx": {"rep": 10, "health": -0.5, "money": 20}, "after": "Tu le bloques : le sac tombe. La vieille dame te serre le bras et te glisse un billet. « Ceux comme vous, on n'en voit plus. »"},
			{"label": "Lui faire un croche-pied.", "fx": {"rep": 5, "heat": 15}, "after": "Un croche-pied, et le gamin s'étale. Le sac rebondit, la foule applaudit. Plus loin, un agent a tourné la tête vers toi."},
			{"label": "Le laisser filer.", "fx": {"rep": -5, "ignore": true}, "after": "Le gamin disparaît. La vieille dame te dévisage un long moment, sans un mot. Les autres aussi."}]},
	"controle": {"title": "Un barrage de police", "min_act": 1, "weight": 2,
		"text": "Un barrage de police à l'angle de la rue. « Vous. Approchez. » Tes mains sont moites.",
		"choices": [
			{"label": "Montrer tes papiers, calmement.", "fx": {"control": true}, "after": ""},
			{"label": "Faire demi-tour.", "fx": {"rep": -2, "heat": 15}, "after": "Tu tournes les talons comme si de rien n'était. Le barrage a vu. Ton signalement est noté."},
			{"label": "Courir.", "fx": {"rep": -5, "heat": 30, "health": -0.5}, "after": "Tu files entre deux immeubles, le cœur à tout rompre. Personne ne te suit, mais ton visage est maintenant dans leur carnet."}]},
	"rencontre": {"title": "Un inconnu t'aborde", "min_act": 2, "weight": 2,
		"text": "Du fond d'un porche, une voix basse : « Cent euros pour porter ce sac jusqu'à la gare. Tu ne l'ouvres pas. Tu ne parles à personne. » La peur s'entend dans le ton.",
		"choices": [
			{"label": "Accepter le sac.", "fx": {"money": 100, "heat": 15, "rep": -4}, "after": "Le sac est plus lourd qu'il n'y paraît. Tu le déposes à la gare, quelqu'un le prend sans un mot. Les billets sont dans ta poche. Ton ventre est noué."},
			{"label": "Refuser poliment.", "fx": {"rep": 2}, "after": "Un haussement d'épaules, puis plus rien dans le porche. Tu ne sauras jamais ce qu'il y avait dans ce sac."},
			{"label": "Le menacer d'appeler la police.", "fx": {"rep": -3, "heat": -10}, "after": "Un souffle coupé, des pas qui s'éloignent en courant. Tu as peut-être évité un ennui, mais dans la rue on n'aime pas ceux qui menacent d'appeler les flics."}]},
	"renseignement": {"title": "Un conseil dans l'escalier", "min_act": 1, "weight": 1,
		"text": "Dans l'escalier, une voix te retient : « Je ne sais pas ce que tu fais, mais des agents sont passés poser des questions sur toi. Ne dis pas que c'est moi. »",
		"choices": [
			{"label": "La remercier et rester discret.", "fx": {"rep": 3, "heat": -10}, "after": "Une porte se referme. Tu fais attention aux fenêtres, aux voitures. Tu te sens un peu moins surveillé."},
			{"label": "Lui demander ce qu'ils ont dit.", "fx": {"rep": 1}, "after": "« Ils cherchaient quelqu'un de ta taille. Ils n'ont rien de plus. » Une porte se referme avant que tu puisses poser une autre question."}]},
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
