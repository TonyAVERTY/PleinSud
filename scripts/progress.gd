extends RefCounted
# Progression qui ne passe pas par l'argent : compétences, statut dans le quartier, souvenirs à rassembler.

const THRESHOLDS := [4, 10, 20, 35, 55]       # points d'expérience pour les niveaux 1 à 5
const MAX_LEVEL := 5

const SKILLS := {
	"discretion": {"name": "Discrétion", "text": "La chaleur policière monte moins vite (−10 % par niveau)."},
	"persuasion": {"name": "Persuasion", "text": "Tu négocies les coups durs : −6 % sur ce que tu paies, par niveau."},
	"debrouille": {"name": "Débrouille", "text": "Tu gères mieux la vie courante : faim et fatigue baissent 5 % moins vite, par niveau."},
}

const COLLECTION := {
	"billet_vieille": {"name": "Le billet de la vieille dame", "text": "Un billet plié en quatre, donné pour avoir arrêté un voleur."},
	"mot_racket": {"name": "Le mot du racketteur", "text": "« La prochaine fois. » Écrit au marqueur, sur une feuille de cahier."},
	"recu_dylan": {"name": "Le reçu de Dylan", "text": "Rien n'est signé. Dylan t'a juste regardé compter tes billets."},
	"sachet_dylan": {"name": "Le sachet pesé", "text": "Dylan l'a pesé deux fois, sans rien dire. Tu t'en souviens."},
	"tesson": {"name": "Un éclat de ta vitre", "text": "Tu l'as ramassé par terre, dans le studio. Il est resté dans ta poche."},
	"sac_inconnu": {"name": "Le sac de l'inconnu", "text": "Tu ne l'as pas ouvert. Tu te demandes encore ce qu'il y avait dedans."},
	"carte_voisine": {"name": "Le mot de la voisine", "text": "Un bout de papier glissé sous ta porte : « Ne dis pas que c'est moi. »"},
	"roman_noir": {"name": "Un roman noir, page cornée", "text": "Un polar bon marché. La page cornée est celle où tout bascule."},
	"journal_quartier": {"name": "Le journal du quartier", "text": "Des rumeurs, des avis de décès, une petite annonce que tu n'as pas comprise."},
}


static func level(xp: int) -> int:
	var n := 0
	for t in THRESHOLDS:
		if xp >= int(t):
			n += 1
	return n


static func next_threshold(xp: int) -> int:
	for t in THRESHOLDS:
		if xp < int(t):
			return int(t)
	return -1


static func status(rep_sum: int) -> String:
	if rep_sum >= 160:
		return "Pilier du quartier"
	if rep_sum >= 60:
		return "Respecté"
	if rep_sum >= 20:
		return "Visage connu"
	if rep_sum <= -60:
		return "Indésirable"
	if rep_sum <= -20:
		return "Suspect"
	return "Nouveau venu"
