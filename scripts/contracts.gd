extends RefCounted
# Contrats de quartier : la vraie source d'argent pour partir. Plus c'est dangereux, plus ça paie.
# Chaque contrat arrive par message (accepter / refuser) ; un seul en cours à la fois.
# Une étape vise une cible : « store:<types> » (une devanture du quartier, tirée à l'acceptation de l'offre)
# ou « spot:<id> » (un point d'interaction existant). « rob » : braquage (maintien sur place, alarme, fuite).
# « hot_from » : à partir de cette étape, ce que tu portes attire la police (contrôle, arrestation).

const DANGER_LABELS := ["Sans risque", "Risqué : contrôles de police", "Dangereux : alarme et poursuite", "Très dangereux : police armée"]
const OFFER_DAYS := 2          # une offre non acceptée disparaît après ce délai
const MAX_OFFERS := 2          # offres en attente au plus
const ROB_FINE := 300          # amende en cas d'arrestation pendant un braquage (en plus de la garde à vue)

const ORDER := ["courses", "ordonnance", "colis", "recrue", "appart", "braquage_epicerie", "braquage_pharmacie"]

const DEFS := {
	"courses": {
		"title": "Les courses de Maryse", "from": "Maryse", "danger": 0, "act": 1, "min_day": 2, "pay": [20, 30],
		"offer": "Mon dos m'a lâchée ce matin. Tu peux aller chercher ma commande à {s0} ({z0}) et me la rapporter à la laverie ? Je te donne {pay} pour ta peine.",
		"steps": [
			{"target": "store:epicerie,boulangerie", "text": "Récupère la commande de Maryse à {s0} ({z0}).", "done": "Commerçant : « C'est pour Maryse ? Dites-lui bonjour. »\nCommande récupérée.", "verb": "Récupérer la commande de Maryse"},
			{"target": "spot:laverie_gerante", "text": "Rapporte les courses à Maryse, à la laverie Ker Écume.", "done": "Maryse : « T'es un ange. Tiens, pour ta peine. »", "verb": "Donner les courses à Maryse"},
		],
	},
	"ordonnance": {
		"title": "L'ordonnance de M. Kerbrat", "from": "M. Kerbrat", "danger": 0, "act": 1, "min_day": 3, "pay": [15, 25],
		"offer": "Bonjour, c'est M. Kerbrat, le voisin du troisième. Mon ordonnance est prête à {s0} ({z0}), mais avec ma jambe… Vous pourriez me la déposer à {s1} ({z1}) ? Je vous y attends. {pay}, ce n'est pas grand-chose, mais c'est de bon cœur.",
		"steps": [
			{"target": "store:pharmacie", "text": "Récupère l'ordonnance de M. Kerbrat à {s0} ({z0}).", "done": "Pharmacienne : « Pour M. Kerbrat. Qu'il ne force pas sur sa jambe. »\nOrdonnance récupérée.", "verb": "Récupérer l'ordonnance"},
			{"target": "store:cafe", "text": "Dépose l'ordonnance à M. Kerbrat, à {s1} ({z1}).", "done": "M. Kerbrat : « Les jeunes du quartier, on dit tant de mal d'eux… Merci. »", "verb": "Donner l'ordonnance à M. Kerbrat"},
		],
	},
	"colis": {
		"title": "Un colis sans questions", "from": "Numéro masqué", "danger": 1, "act": 1, "min_day": 4, "pay": [90, 140], "hot_from": 1,
		"offer": "Un colis à prendre à {s0} ({z0}), à déposer à {s1} ({z1}). Tu ne l'ouvres pas, tu ne traînes pas devant les flics. {pay} à la livraison. Si tu te fais contrôler avec, on ne se connaît pas.",
		"steps": [
			{"target": "store:cafe,librairie", "text": "Prends le colis à {s0} ({z0}).", "done": "Colis récupéré, plus lourd qu'il ne devrait. Évite les patrouilles.", "verb": "Prendre le colis"},
			{"target": "store:epicerie,boulangerie,librairie", "text": "Dépose le colis à {s1} ({z1}). Évite les patrouilles.", "done": "Inconnu : « C'est bon. Disparais. »\nColis livré.", "verb": "Déposer le colis"},
		],
	},
	"recrue": {
		"title": "Kev cherche du boulot", "from": "Dylan", "danger": 1, "act": 2, "min_day": 8, "pay": [40, 60], "hot_from": 1, "once": true,
		"offer": "Kev, un petit du quartier, veut bosser : retrouve-le à {s0} ({z0}). Passe le prendre, et livre avec lui un premier colis à {s1} ({z1}) pour voir s'il tient la route. S'il assure, il livre pour toi : 25 % par vente.",
		"steps": [
			{"target": "store:cafe,librairie", "text": "Retrouve Kev à {s0} ({z0}).", "done": "Kev : « C'est toi ? Dylan m'a parlé de toi. On y va. »", "verb": "Retrouver Kev"},
			{"target": "store:epicerie,boulangerie", "text": "Livre le colis à {s1} ({z1}) avec Kev. Évite les patrouilles.", "done": "Kev : « Facile. Je livre pour toi quand tu veux. »\nKev livrera désormais tes commandes (25 % par vente).", "verb": "Livrer le colis"},
		],
	},
	"appart": {
		"title": "L'appart de République", "from": "Dylan", "danger": 2, "act": 2, "min_day": 10, "pay": [50, 80], "hot_from": 1, "once": true,
		"offer": "Un pote part six mois. Son appart à République, quatre lampes déjà installées : il te le laisse pour 250 € la semaine si tu me rends un service. Un sac à prendre à {s0} ({z0}), à déposer à {s1} ({z1}). Ce qu'il y a dedans, tu ne veux pas le savoir.",
		"steps": [
			{"target": "store:cafe,librairie", "text": "Prends le sac de Dylan à {s0} ({z0}).", "done": "Sac récupéré. Évite les patrouilles.", "verb": "Prendre le sac"},
			{"target": "store:epicerie,pharmacie,boulangerie", "text": "Dépose le sac à {s1} ({z1}).", "done": "Dylan : « Parfait. Les clés de l'appart t'attendent. »", "verb": "Déposer le sac"},
		],
	},
	"braquage_epicerie": {
		"title": "La caisse de l'épicerie", "from": "Dylan", "danger": 2, "act": 2, "min_day": 6, "pay": [300, 450],
		"rob": {"seconds": 6.0, "escape_m": 60.0, "armed": false},
		"offer": "{s0}, à {z0} : la caisse est pleine le soir et le gérant ne joue jamais les héros. Tu vides la caisse, tu sors, tu disparais. L'alarme partira, les flics aussi. Entre {pmin} et {pmax} si tu t'en sors.",
		"steps": [
			{"target": "store:epicerie", "text": "Braque {s0} ({z0}) : vide la caisse, puis éloigne-toi sans te faire prendre.", "done": "", "verb": "Braquer l'épicerie"},
		],
	},
	"braquage_pharmacie": {
		"title": "Le coffre de la pharmacie", "from": "Dylan", "danger": 3, "act": 3, "min_day": 20, "pay": [900, 1300],
		"rob": {"seconds": 10.0, "escape_m": 80.0, "armed": true},
		"offer": "Le coffre de {s0} ({z0}). Plus gros, plus risqué : l'alarme est reliée au commissariat et les flics arriveront armés. Dix secondes pour ouvrir, ensuite tu cours. Entre {pmin} et {pmax}. Si tu prends une balle, je ne te connais pas.",
		"steps": [
			{"target": "store:pharmacie", "text": "Braque {s0} ({z0}) : ouvre le coffre, puis échappe à la police armée.", "done": "", "verb": "Braquer la pharmacie"},
		],
	},
}


static func danger_of(id: String) -> int:
	return int(DEFS[id]["danger"]) if DEFS.has(id) else 0


static func danger_text(id: String) -> String:
	var d := danger_of(id)
	return "Danger %s · %s" % ["●".repeat(d) + "○".repeat(3 - d), DANGER_LABELS[d]]


static func steps_of(id: String) -> Array:
	return DEFS[id]["steps"] if DEFS.has(id) else []


static func title_of(id: String) -> String:
	return str(DEFS[id]["title"]) if DEFS.has(id) else id


static func roll_pay(id: String, seed_val: int) -> int:
	# Paie tirée dans la fourchette du contrat, arrondie à 5 € (même tirage pour un même jour et un même contrat).
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	var p: Array = DEFS[id]["pay"]
	return int(round(r.randi_range(int(p[0]), int(p[1])) / 5.0)) * 5


static func fill(text: String, names: Array, zones: Array, pay: int, id: String) -> String:
	# Remplace {s0} {z0} {s1} {z1} {pay} {pmin} {pmax} dans un texte de contrat.
	var out := text
	for i in range(names.size()):
		out = out.replace("{s%d}" % i, str(names[i])).replace("{z%d}" % i, str(zones[i]))
	var p: Array = DEFS[id]["pay"] if DEFS.has(id) else [pay, pay]
	return out.replace("{pay}", "%d €" % pay).replace("{pmin}", "%d €" % int(p[0])).replace("{pmax}", "%d €" % int(p[1]))
