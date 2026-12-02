extends RefCounted
# Conversations avec les PNJ : chacun a sa voix et 5 répliques, qui tournent quand on lui reparle.
# « voice » : entrée de tools/voices/voices.json (une voix ElevenLabs par personnage).
# Les répliques sont de la parole pure (pas de prénom du joueur, pas de chiffre : elles ont toutes leur voix).

const NPCS := {
	# clients
	"laverie": {"label": "Loïc", "voice": "loic", "lines": ["Ça va ? Je suis là si t'as quelque chose pour moi.", "Le bruit des machines, ça m'aide à réfléchir. Bizarre, hein ?", "J'ai perdu une chaussette dans la quatre. Encore.", "Si tu croises Maryse, dis-lui que je lui dois un café.", "T'as une tête fatiguée. Dors un peu, mon pote."]},
	"arret": {"label": "Inconnu", "voice": "pnj_arret", "lines": ["Pas ici. Pas maintenant.", "On ne se connaît pas. Retiens bien ça.", "Tu poses trop de questions.", "Le bus a du retard. Comme toujours.", "Plus tard. Par message."]},
	"malo": {"label": "Malo", "voice": "malo", "lines": ["Un instant, je note l'heure.", "Tu es en avance. C'est rare. Je le note.", "La ponctualité, c'est le respect.", "Mon carnet ne ment jamais. Les gens, si.", "On se reparle quand tu as quelque chose à me dire."]},
	"nora": {"label": "Nora", "voice": "pnj_nora", "lines": ["Je suis là, fais ton affaire.", "Les quais sont calmes ce soir. J'aime bien.", "T'as vu le coucher de soleil sur la Vilaine ? Magnifique.", "Je bosse demain tôt. Sois rapide la prochaine fois.", "Mes potes te passent le bonjour. Discrètement."]},
	"theo": {"label": "Théo", "voice": "pnj_theo", "lines": ["Vite, il y a du monde.", "L'esplanade, c'est mon bureau.", "J'ai un match de foot ce soir, je suis à la bourre.", "Tu stresses toujours comme ça ?", "Bon, on se capte plus tard."]},
	"lena": {"label": "Léna", "voice": "pnj_lena", "lines": ["Je t'attendais.", "Sainte-Anne, c'est le plus beau quartier de Rennes. Change pas d'avis.", "J'ai un partiel demain. Souhaite-moi bonne chance.", "Tu veux une galette ? Non ? Tant pis pour toi.", "À la prochaine, prends soin de toi."]},
	"yoann": {"label": "Yoann", "voice": "pnj_yoann", "lines": ["Salut, ça roule ?", "J'ai trouvé un vinyle de dingue aux puces.", "Ce soir, concert dans un bar. Tu viens ?", "T'as l'air d'un mec réglo, toi.", "Allez, file, je te retiens pas."]},
	"sam": {"label": "Sam", "voice": "pnj_sam", "lines": ["Pile à l'heure.", "J'ai repeint mon appart en vert. Mauvaise idée.", "Tu connais un bon kebab à République ?", "Mon chat a encore vomi sur le canapé.", "Bonne soirée, et sois prudent."]},
	"ruben": {"label": "Ruben", "voice": "pnj_ruben", "lines": ["Alors, c'est toi ?", "La gare, c'est mon terrain. Je vois tout passer.", "Les contrôleurs sont nerveux aujourd'hui. Fais gaffe.", "On m'a dit du bien de toi. Me déçois pas.", "Ciao. On reste en contact."]},
	# laverie
	"maryse": {"label": "Maryse", "voice": "maryse", "lines": ["Les machines du fond sont les plus rapides.", "Pense à vider les filtres du séchoir, tout le monde oublie.", "Loïc ? Il passe sa vie ici, il dit que le bruit l'aide à réfléchir.", "La sept fait un bruit bizarre. Je l'ai appelée Ginette.", "Si tu as besoin de monnaie, la centrale rend tout."]},
	# patrouille : un agent, une agente
	"police_1": {"label": "Policier", "voice": "pnj_police_1", "lines": ["Rien à signaler, circulez.", "Un peu de pluie, hein ? Bonne journée.", "On fait notre ronde autour de la gare.", "Restez sur le trottoir, s'il vous plaît.", "Tout va bien ? Parfait."]},
	"police_2": {"label": "Policière", "voice": "pnj_police_2", "lines": ["Bonne journée, et prudence.", "On garde un œil sur le quartier.", "Vous cherchez quelque chose ?", "Pas de souci, circulez.", "La gare est bondée aujourd'hui, faites attention à vos affaires."]},
	# passants de la rue de Gares
	"pieton_pressee": {"label": "Passante", "voice": "pnj_pressee", "lines": ["Pardon, pardon, mon métro est à quai !", "Je suis super en retard, désolée !", "Pas le temps, vraiment pas le temps !", "Laissez-moi passer, s'il vous plaît !", "Ah, il est parti… Génial."]},
	"pieton_habituee": {"label": "Passante", "voice": "pnj_habituee", "lines": ["La quatre essore mal, prenez la deux.", "Ici, je connais toutes les machines par cœur.", "Le dimanche, c'est la cohue.", "Maryse est une perle. Une vraie.", "Vous êtes nouveau dans le quartier ?"]},
	"pieton_client": {"label": "Passant", "voice": "pnj_client", "lines": ["Je fais vite, j'ai juste une machine.", "Vous savez si le séchoir marche ?", "J'ai oublié la lessive. Encore.", "Bonne journée à vous.", "Il pleut tous les jours ici, non ?"]},
	"pieton_claire": {"label": "Passante", "voice": "pnj_claire", "lines": ["Excusez-moi, on discute…", "Une seconde, je finis ma phrase.", "Vous voulez quelque chose ?", "On se connaît, non ? Ah, peut-être pas.", "Bonne journée !"]},
	"pieton_malik": {"label": "Passant", "voice": "pnj_malik", "lines": ["On se connaît ? Ah non. Bonne journée !", "Belle journée pour se promener, hein ?", "Vous auriez du feu ? Non ? Pas grave.", "Je vais au marché, il paraît qu'il y a des fraises.", "Salut, voisin !"]},
	"pieton_fleuriste": {"label": "Fleuriste", "voice": "pnj_fleuriste", "lines": ["Les tulipes sont arrivées ce matin.", "Un bouquet pour quelqu'un de spécial ?", "Les roses rouges, c'est pour les amoureux. Ou les excuses.", "Je fais aussi les plantes vertes. Pas de questions.", "Revenez quand vous voulez !"]},
	"pieton_hesitant": {"label": "Passant", "voice": "pnj_hesitant", "lines": ["Je cherche quelque chose pour ma mère… je ne sais jamais quoi prendre.", "Des fleurs, c'est trop banal, non ?", "Vous en pensez quoi, du jaune ?", "Bon, je vais encore prendre des chocolats.", "Merci, vous êtes gentil."]},
}

# Passants de la foule : une voix par passant (réserve de 5 voix d'homme, 5 de femme) et 5 répliques tirées de ce répertoire.
const CROWD_M := ["Bonjour.", "Belle journée, hein ?", "Excusez-moi, je suis pressé.", "Vous savez où est le métro ?", "Il fait frais ce matin.", "Pas aujourd'hui, merci.", "Je vous connais, non ?", "Bonne soirée !", "Quelle pluie, hein…", "Vous avez l'heure ?"]
const CROWD_F := ["Bonjour !", "Il fait beau, enfin.", "Pardon, je passe.", "Vous cherchez quelque chose ?", "Je suis en retard, désolée.", "Bonne journée à vous.", "On s'est déjà croisés, non ?", "Ce quartier est trop mignon.", "Il va encore pleuvoir…", "Excusez-moi !"]


static func crowd_index(id: String) -> int:
	return int(id.trim_prefix("foule_")) if id.begins_with("foule_") else -1


static func entry(id: String) -> Dictionary:
	# {label, voice, lines} pour un PNJ ; les passants de la foule sont construits à partir de leur numéro.
	if NPCS.has(id):
		return NPCS[id]
	var n := crowd_index(id)
	if n < 0:
		return {}
	var woman := n % 2 == 1                     # les modèles crowd_N impairs sont des femmes
	var pool: Array = CROWD_F if woman else CROWD_M
	var start := (n * 3) % pool.size()
	var lines: Array = []
	for i in range(5):
		lines.append(pool[(start + i) % pool.size()])
	return {"label": "Passante" if woman else "Passant", "voice": "foule_%s%d" % ["f" if woman else "m", (n / 2) % 5], "lines": lines}
