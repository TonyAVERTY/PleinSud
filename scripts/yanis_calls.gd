extends RefCounted
# Les appels avec Yanis, le meilleur ami d'enfance du joueur. Ils servent à s'attacher à lui :
# souvenirs communs, vie dans le Sud, balcon aux deux chaises, et ce qu'il attend du joueur.
# Chaque étape : ce que dit Yanis, puis des réponses du joueur ({label, reply, f = effet sur l'amitié}).

const B := preload("res://scripts/balance.gd")


static func scene(index: int, money: int, friendship: int, memories: Array) -> Dictionary:
	match index:
		0:
			return {"memory": "la cour de l'école de la rue des Goélands, quand vous aviez huit ans", "steps": [
				{"y": "Eh, {prenom}, tu m'entends ? Allô ? C'est toi, {mon vieux|ma vieille} ! Attends, je baisse la musique. Trois semaines sans nouvelles : depuis la maternelle, c'est un record. Tu galères encore avec ton loyer, hein ?",
					"choices": [
						{"label": "Ça va, je gère.", "f": 0, "reply": "{Menteur|Menteuse}. Je te connais depuis la maternelle, tu fais la même voix que le jour où tu as caché ton bulletin sous mon lit."},
						{"label": "Honnêtement, c'est dur.", "f": 1, "reply": "Merci de me le dire. C'est comme ça qu'on fait depuis qu'on a six ans : on se dit les choses, même quand ça fait mal."}]},
				{"y": "Tu te souviens de la cour de la rue des Goélands ? On s'était juré que, plus tard, on aurait un appart avec vue sur la mer. Tous les deux. Moi j'ai fait la moitié du chemin, je suis installé à Montpellier.",
					"choices": [
						{"label": "Je viendrai, je te le jure.", "f": 1, "reply": "Je te crois. T'as jamais tenu parole… sauf les fois où ça comptait vraiment. Et celle-là compte."},
						{"label": "Tu es {sûr|sûre} de vouloir de moi comme coloc ?", "f": 1, "reply": "Tu es {mon meilleur ami|ma meilleure amie} depuis qu'on a huit ans, andouille. Il n'y a personne d'autre sur la liste."}]},
				{"y": "Bon, j'ai un client qui m'attend. Appelle-moi demain, et mange un vrai repas, pas des pâtes à la lueur de ton frigo.",
					"choices": [
						{"label": "Promis. Et toi, ne perds pas ta chaise.", "f": 0, "reply": "Ma chaise ? Je ne l'ai même pas encore sortie sur le balcon. À demain, {vieux|ma vieille}."},
						{"label": "Merci d'avoir appelé.", "f": 1, "reply": "Merci à toi d'avoir décroché. À demain."}]}]}
		1:
			return {"memory": "le meuble monté à deux sans notice, un dimanche de pluie", "steps": [
				{"y": "Je viens de rentrer. Si tu voyais le soleil ici, à sept heures du soir, on dirait que la ville a été repeinte en orange. Je bosse dans un atelier de réparation de vélos, je sens la graisse, mais je suis heureux. Et toi ?",
					"choices": [
						{"label": "Je survis. Je rêve d'un jour comme ça.", "f": 1, "reply": "Ce jour-là va arriver. J'ai accroché ta photo de classe sur mon frigo, avec un aimant en forme de crabe. Tu es à côté du directeur, tu fais une tête affreuse."},
						{"label": "Je travaille. Je te raconterai.", "f": 0, "reply": "Raconte-moi quand tu pourras. Je ne te force pas. Mais je suis là, d'accord ?"}]},
				{"y": "Tu te souviens du meuble qu'on avait monté à deux sans notice, chez ta tante ? Il y avait trois vis en trop. Il tient toujours, d'ailleurs. C'est nous, ce meuble : bancals, mais debout.",
					"choices": [
						{"label": "Il nous représente bien.", "f": 1, "reply": "N'est-ce pas ? Je lui dirai bonjour de ta part."},
						{"label": "Il tient grâce aux trois vis en trop.", "f": 1, "reply": "Alors tu es la vis en trop. Et je t'adore."}]},
				{"y": "Dis, c'est quoi, ton objectif, là-bas ? Je veux dire : le vrai.",
					"choices": [
						{"label": "De quoi te rejoindre, et c'est tout.", "f": 2, "reply": "Rien que ça ? … J'adore. Mais promets-moi un truc : ne perds pas la tête en chemin. Je préfère t'avoir sans un sou que riche et en morceaux."},
						{"label": "Payer mon loyer, pour commencer.", "f": 1, "reply": "C'est déjà énorme. Un pas à la fois, comme quand on a appris à faire du vélo. Je te tenais la selle, tu te rappelles ? Je ne l'ai jamais lâchée avant que tu me dises de le faire."}]}]}
		2:
			return {"memory": "la nuit où il a dormi sur ton canapé quand ton père était à l'hôpital", "steps": [
				{"y": "Je pensais à toi en rentrant. Tu sais, la nuit où ton père était à l'hôpital, tu m'as dit que tu n'avais pas besoin de moi. J'ai dormi sur ton canapé quand même.",
					"choices": [
						{"label": "Je m'en souviens. Tu m'as sauvé.", "f": 2, "reply": "Tu m'aurais fait pareil. C'est ça, être amis depuis toujours : on ne demande pas la permission pour être là."},
						{"label": "Je disais ça pour avoir l'air fort.", "f": 1, "reply": "Je sais. Je te connais mieux que tu ne te connais. Garde ça en tête : tu n'as pas à faire le fort avec moi."}]},
				{"y": "Ici, tout le monde me demande qui est le fameux ami dont je parle tout le temps. Mon voisin a même acheté une troisième chaise, au cas où. Je lui ai dit que deux suffiraient. Une pour moi, une pour toi.",
					"choices": [
						{"label": "Garde-moi la meilleure vue.", "f": 1, "reply": "Évidemment. Celle qui donne sur la mer. Celle où on n'entend pas le voisin chanter."},
						{"label": "Je serai là. Quoi qu'il arrive.", "f": 2, "reply": "Alors je n'ai pas à m'inquiéter. Mais promets-moi quand même de m'appeler si ça tourne mal."}]},
				{"y": "Rappelle-moi dans trois jours, hein ? Promis ? Même si tu n'as rien à raconter. Surtout si tu n'as rien à raconter.",
					"choices": [
						{"label": "Promis, dans trois jours.", "f": 1, "reply": "Parfait. Je mets un rappel sur mon téléphone, avec un cœur. Ne te moque pas."},
						{"label": "Je ferai de mon mieux.", "f": 0, "reply": "Ça veut dire « oui » dans ta langue, je sais. Je compte sur toi."}]}]}
		3:
			return {"memory": "le premier soir où vous avez parlé de partir dans le Sud", "steps": [
				{"y": "Je ne voulais pas t'embêter, mais j'ai lu un article sur Rennes, des histoires de quartiers, de police… Tu me dirais si tu avais un souci, n'est-ce pas ?",
					"choices": [
						{"label": "Tout va bien, ne t'inquiète pas.", "f": 0, "reply": "Si tu le dis… Je te crois. À moitié. Je te connais, tu mens mal quand tu es fatigué."},
						{"label": "Il y a des gens à qui je dois faire attention.", "f": 2, "reply": "Merci de ne pas me cacher ça. Écoute : ne fais rien {tout seul|toute seule}. Et si quelqu'un te menace, tu me le dis avant de prendre le train, d'accord ?"}]},
				{"y": "Tu te rappelles la nuit où on a parlé du Sud pour la première fois ? On avait quinze ans, sur le muret du port. Tu avais dit : « Un jour, on y vivra, et personne ne nous demandera rien. »",
					"choices": [
						{"label": "Je n'ai jamais oublié cette phrase.", "f": 2, "reply": "Moi non plus. C'est pour ça que je suis parti avant toi : pour te préparer la place."},
						{"label": "On était naïfs.", "f": 0, "reply": "On était libres. Ce n'est pas pareil. Je veux que tu le sois de nouveau."}]},
				{"y": "L'argent, c'est un chiffre, pour moi. Ce que je veux, moi, c'est que tu arrives vivant. Tu entends ? Vivant, et avec le sourire. Le reste, on s'en fiche.",
					"choices": [
						{"label": "Vivant, et avec le sourire. Promis.", "f": 2, "reply": "Tu viens de me faire pleurer dans un atelier de vélos. Merci. Je raccroche avant de dire une bêtise."},
						{"label": "Il me faut quand même de quoi tenir.", "f": 1, "reply": "Alors fais-le, ce petit tas. Mais fais-le en un seul morceau."}]}]}
	return _generic(index, money, friendship, memories)


static func reaction(ctx: Dictionary, used: Dictionary) -> Dictionary:
	# Yanis sent que quelque chose a changé : une seule réaction par appel, chacune une seule fois par partie.
	var all := [
		["refuse", str(ctx.get("dette", "")) == "refuse",
			{"y": "Tu as une drôle de voix. Quelqu'un te fait des misères, n'est-ce pas ? Ne me raconte pas que tout va bien.",
			"choices": [
				{"label": "Un type m'a menacé. Je gère.", "f": 2, "reply": "Tu ne gères rien du tout, tu survis. Promets-moi de ne pas jouer au héros."},
				{"label": "Ce n'est rien.", "f": 0, "reply": "Tu mens très mal, tu sais. Je garde ton silence pour moi, mais je ne l'oublie pas."}]}],
		["heat", int(ctx.get("heat", 0)) >= 40,
			{"y": "J'ai lu que Rennes est sous surveillance, des contrôles partout. Tu te caches de quelque chose ?",
			"choices": [
				{"label": "Je fais attention.", "f": 1, "reply": "Fais plus qu'attention. Un seul mauvais soir suffit."},
				{"label": "Tu t'inquiètes trop.", "f": 0, "reply": "Quelqu'un doit bien le faire. Tu n'as personne d'autre."}]}],
		["pay", str(ctx.get("dette", "")) == "pay",
			{"y": "Tu m'as l'air tendu. Si quelqu'un te réclame de l'argent, dis-le-moi : je préfère t'en envoyer que de te savoir en danger.",
			"choices": [
				{"label": "Je me suis arrangé.", "f": 1, "reply": "Arrangé avec qui ? Non, ne réponds pas. Appelle-moi si ça recommence."},
				{"label": "Je n'ai besoin de rien.", "f": 0, "reply": "D'accord. Ma porte reste ouverte, même à huit cents kilomètres."}]}],
		["debt", int(ctx.get("money", 0)) < 0,
			{"y": "Tu es à découvert, j'en mettrais ma main au feu. Je peux t'avancer un peu, je ne dirai rien à personne.",
			"choices": [
				{"label": "Garde ton argent, j'y arriverai.", "f": 1, "reply": "Têtu. C'est pour ça que je t'aime bien."},
				{"label": "Merci, mais non.", "f": 0, "reply": "Mon offre ne périme pas. Rappelle-toi-le."}]}]]
	for r in all:
		if bool(r[1]) and not used.has("yr_%s" % str(r[0])):
			return {"key": r[0], "step": r[2]}
	return {}


static func _generic(index: int, money: int, friendship: int, memories: Array) -> Dictionary:
	var mem := "le premier soir où vous avez parlé de partir dans le Sud"
	if not memories.is_empty():
		mem = str(memories[index % memories.size()])
	var tier := "Tu as commencé, c'est déjà beaucoup. Chaque euro, c'est une marche vers la mer."
	if money >= B.DEPARTURE_GOAL:
		tier = "Tu as de quoi venir. Moi, je préfère t'avoir maintenant que plus tard."
	elif money >= B.DEPARTURE_GOAL / 2:
		tier = "La moitié du chemin. J'ai regardé les trains : il y en a un tous les matins à 7 h 12."
	elif money >= 3000:
		tier = "Trois mille, déjà. Tu te rappelles quand on comptait nos pièces dans la boîte de gâteaux ?"
	elif money >= 1000:
		tier = "Mille euros ! Au collège, on aurait cru à une fortune. Garde ça, ne le claque pas."
	var intros := [
		"Alors, raconte-moi ta journée. Je veux tout : le temps, ce que tu as mangé, qui t'a énervé.",
		"Il y a un chat roux qui s'est installé sur mon balcon. Je l'ai appelé Capitaine. Il pense que la deuxième chaise est pour lui.",
		"Mon patron m'a offert un casque de vélo pour mon anniversaire. Je ne roule même pas à vélo. Mais je le porte au petit-déjeuner.",
		"Tu sais ce que j'ai fait ce midi ? Je suis allé voir la mer, juste pour penser à toi. Elle est toujours là, tu vois.",
	]
	var intro: String = intros[index % intros.size()]
	return {"memory": "", "steps": [
		{"y": intro,
			"choices": [
				{"label": "Ça me fait du bien de t'entendre.", "f": 1, "reply": "À moi aussi. Tu sais, quand tu raccroches, la maison me paraît trop grande."},
				{"label": "Raconte encore, j'écoute.", "f": 1, "reply": "Alors je continue. Le Sud, c'est comme une grande salle d'attente avant que tu arrives."}]},
		{"y": "Tu te souviens de %s ? J'y repense souvent. C'est ce qui me tient quand j'ai le cafard." % mem,
			"choices": [
				{"label": "Moi aussi, tout le temps.", "f": 1, "reply": "On avait quoi, dix ans de moins ? Il n'y a que toi qui sais d'où je viens."},
				{"label": "On en fera d'autres, des souvenirs.", "f": 1, "reply": "C'est le plan, exactement. Une nouvelle pile de souvenirs, ici, sous le soleil."}]},
		{"y": tier,
			"choices": [
				{"label": "Je continue. Je viens te chercher.", "f": 1, "reply": "Je ne bouge pas. Ma chaise t'attend, avec le chat dessus. À bientôt, {mon vieux|ma vieille}."},
				{"label": "Ne t'inquiète pas pour moi.", "f": 0, "reply": "Trop tard : c'est mon métier d'être inquiet. Prends soin de toi."}]},
	]}
