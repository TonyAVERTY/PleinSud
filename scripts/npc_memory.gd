extends RefCounted
# Mémoire des PNJ : des répliques qui dépendent de ce que le joueur a fait (dette de Dylan, chaleur policière,
# fiabilité envers un client, vitre brisée, Malo, l'heure). Elles passent avant les cinq répliques de base, une seule
# fois par personnage et par partie : le personnage évoque ce qui s'est passé, puis retombe dans sa routine.
# Les textes n'ont ni chiffre ni montant : leur voix peut être générée une fois pour toutes (tools/voices/manifest.json).
# id « * » : les passants de la foule. « when » : voir cond().

const LINES := [
	{"id": "laverie", "when": "dette_refuse", "text": "Dylan est passé devant la laverie hier soir. Il te cherchait. Il souriait, et ça ne m'a pas plu du tout."},
	{"id": "laverie", "when": "dette_pay", "text": "Il paraît que tu as réglé avec Dylan. Ça t'évitera des ennuis. Pour un temps, seulement."},
	{"id": "laverie", "when": "dette_weed", "text": "Dylan se vante d'avoir de la bonne marchandise, et il dit de qui elle vient. Parle moins fort avec lui."},
	{"id": "laverie", "when": "trust_low", "text": "Tu es toujours en retard avec moi. Je commence à regarder ailleurs, tu sais."},
	{"id": "laverie", "when": "heat_high", "text": "Il y a trop de bleus dans le quartier. Je préfère qu'on ne se voie pas devant tout le monde."},
	{"id": "laverie", "when": "sat_high", "text": "Ta marchandise, c'est la meilleure que j'aie eue. Garde-moi la prochaine, je te le demande."},
	{"id": "laverie", "when": "night", "text": "Tu rôdes bien tard. Les gens qui rôdent tard, on finit toujours par les remarquer."},
	{"id": "laverie", "when": "ignored", "text": "On dit que tu détournes les yeux quand quelqu'un a besoin d'aide. Dans ce quartier, ça se sait vite."},
	{"id": "maryse", "when": "ignored", "text": "J'ai su pour la rue, l'autre jour. Tu aurais pu t'arrêter, tu sais. Moi, je m'en souviens."},
	{"id": "arret", "when": "heat_high", "text": "Pars d'ici. La police traîne dans le coin. Je ne t'ai jamais parlé."},
	{"id": "arret", "when": "dette_refuse", "text": "On m'a dit que tu ne paies pas tes dettes. Je ne travaille pas avec ces gens-là."},
	{"id": "malo", "when": "malo_grave", "text": "Mon carnet est plein à ton sujet. Une page après l'autre, et je suis très patient."},
	{"id": "malo", "when": "windows", "text": "On t'a brisé une vitre, paraît-il. Je l'ai noté. À quelle heure, déjà ?"},
	{"id": "malo", "when": "act3", "text": "Tout ce que tu fais dans ce quartier, je le sais. Tu devrais y penser avant de dormir."},
	{"id": "maryse", "when": "windows", "text": "Ta vitre, je l'ai vue exploser depuis ma fenêtre. J'ai vu l'homme. Je n'ai rien dit, pour l'instant."},
	{"id": "maryse", "when": "heat_high", "text": "Les agents sont venus me demander qui étaient mes clients. J'ai dit : des gens qui lavent leur linge."},
	{"id": "maryse", "when": "night", "text": "Tu devrais dormir. Le quartier est calme le jour, mais la nuit, tout ressort."},
	{"id": "nora", "when": "sat_low", "text": "La dernière fois, ça ne valait pas le prix. Fais mieux, ou je trouve un autre fournisseur."},
	{"id": "nora", "when": "heat_high", "text": "Les quais sont pleins de uniformes ce soir. Ce n'est pas le moment de traîner."},
	{"id": "theo", "when": "heat_high", "text": "Les flics, ici, c'est devenu le décor. Je n'aime pas ça du tout."},
	{"id": "theo", "when": "trust_low", "text": "Tu as raté deux fois de suite. Une troisième, et je ne t'attends plus."},
	{"id": "lena", "when": "heat_high", "text": "Il y a eu une descente près de chez moi. Je n'ai rien dit, mais j'ai eu peur."},
	{"id": "sam", "when": "dette_refuse", "text": "Tu connais Dylan ? Tout le monde en parle. Ne lui dois jamais rien."},
	{"id": "ruben", "when": "heat_high", "text": "La gare est surveillée. Les contrôleurs ont des consignes. Je te conseille de te faire discret."},
	{"id": "police_1", "when": "heat_high", "text": "On vous a déjà vu dans le secteur, pas vrai ? Gardez les mains où je peux les voir."},
	{"id": "police_2", "when": "windows", "text": "Une vitre brisée dans cette rue. Vous n'auriez rien vu, par hasard ?"},
	{"id": "*", "when": "dette_refuse", "text": "On dit qu'un type du quartier se fait menacer. Moi, je rentre tôt."},
	{"id": "*", "when": "heat_high", "text": "Il y a des flics partout, en ce moment. Je ne sais pas ce qui se passe."},
	{"id": "*", "when": "night", "text": "À cette heure-ci, on ferait mieux de ne pas traîner dehors."},
]


static func cond(k: String, ctx: Dictionary, id: String) -> bool:
	var cu: Dictionary = (ctx.get("customers", {}) as Dictionary).get(id, {})
	match k:
		"dette_refuse":
			return str(ctx.get("dette", "")) == "refuse"
		"dette_pay":
			return str(ctx.get("dette", "")) == "pay"
		"dette_weed":
			return str(ctx.get("dette", "")) == "weed"
		"heat_high":
			return int(ctx.get("heat", 0)) >= 40
		"night":
			var h := float(ctx.get("hour", 12.0))
			return h >= 22.0 or h < 5.0
		"trust_low":
			return not cu.is_empty() and float(cu.get("trust", 50.0)) < 35.0
		"sat_low":
			return not cu.is_empty() and float(cu.get("sat", 50.0)) < 35.0
		"sat_high":
			return not cu.is_empty() and float(cu.get("sat", 50.0)) >= 75.0
		"malo_grave":
			return bool(ctx.get("malo_grave", false))
		"windows":
			return int(ctx.get("windows", 0)) > 0
		"act3":
			return int(ctx.get("act", 1)) >= 3
		"ignored":
			return int(ctx.get("ignored", 0)) >= 2
	return false


static func pick(id: String, ctx: Dictionary, said: Dictionary) -> String:
	# La première réplique de mémoire qui s'applique et que ce personnage n'a pas encore dite ; « » sinon.
	var gid := "*" if id.begins_with("foule_") else id
	for e in LINES:
		if str(e["id"]) != gid:
			continue
		var k := "%s|%s" % [id, str(e["text"])]
		if said.has(k) or not cond(str(e["when"]), ctx, id):
			continue
		said[k] = true
		return str(e["text"])
	return ""
