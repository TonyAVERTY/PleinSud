extends RefCounted
# Missions de découverte des commerces visitables : une par commerce, proposées l'une après l'autre
# (la suivante arrive le lendemain du jour où la précédente est terminée). Chaque étape vise un lieu de la carte
# (« poi ») et se valide par une action à l'intérieur (« spot » : point d'interaction du commerce).

const ORDER := ["laverie", "graineterie", "vetements"]

const DEFS := {
	"laverie": {
		"title": "Première lessive", "from": "Maryse",
		"offer": "Salut, c'est Maryse, de la laverie Ker Écume, juste en face de ton studio. Pour les nouveaux du quartier, la première machine est remboursée : paie une machine à la centrale, je t'explique le reste.",
		"steps": [
			{"text": "Entre dans la laverie Ker Écume (Gares) et paie une machine à la centrale (3 €).", "poi": "laverie", "spot": "laverie_centrale"},
			{"text": "Parle à Maryse, la gérante, près de la centrale.", "poi": "laverie", "spot": "laverie_gerante"},
		],
	},
	"graineterie": {
		"title": "Un échantillon aux Quais", "from": "Maryse",
		"offer": "C'est Maryse. Le vendeur de la Graineterie des Quais, à République, donne un échantillon aux nouveaux clients. Métro ligne a depuis Gares, 2 € le ticket.",
		"steps": [
			{"text": "Va à la Graineterie des Quais (République) et demande l'échantillon au comptoir.", "poi": "graineterie", "spot": "graineterie"},
			{"text": "Rentre au studio et ouvre le bac de culture : c'est là que tu choisis ta variété.", "poi": "studio", "spot": "pot"},
		],
	},
	"vetements": {
		"title": "Un essayage à Sainte-Anne", "from": "Fil & Aiguille",
		"offer": "Fil & Aiguille, place Sainte-Anne : essayez ce que vous voulez en cabine, puis montrez-vous à la vendeuse. Un T-shirt est offert aux nouveaux clients.",
		"steps": [
			{"text": "Va chez Fil & Aiguille (Sainte-Anne) et essaie un vêtement en cabine.", "poi": "vetements", "spot": "cabine"},
			{"text": "Montre-toi à la vendeuse, au comptoir.", "poi": "vetements", "spot": "vetements"},
		],
	},
}


static func steps_of(id: String) -> Array:
	return DEFS[id]["steps"] if DEFS.has(id) else []


static func title_of(id: String) -> String:
	return str(DEFS[id]["title"]) if DEFS.has(id) else id
