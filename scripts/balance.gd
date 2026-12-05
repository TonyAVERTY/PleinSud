extends RefCounted
# Tous les montants, durées et seuils de la campagne : on règle l'équilibrage ici.

const START_MONEY := -50              # solde bancaire au réveil (en euros)
const OVERDRAFT_LIMIT_CENTS := -20000   # découvert maximal : -200,00 € inclus ; strictement dessous = fin de partie
const GOAL_MONEY := 1000000           # le rêve affiché (jamais exigé pour partir)
const DEPARTURE_GOAL := 15000         # de quoi partir : Yanis propose une date dès que ce montant est réuni (acte 3, loyer à jour)
const RENT := 430                     # loyer mensuel
const RENT_FIRST_DAY := 5             # premier prélèvement : fin du jour 5
const RENT_PERIOD := 30               # puis tous les 30 jours
const LATE_FEE := 40                  # frais bancaires en cas de retard
const LATE_GRACE_DAYS := 3            # délai de rattrapage accordé
const YANIS_FRIENDSHIP_LOSS := 2      # coût relationnel si Yanis doit dépanner

const START_MINUTES := 7.0 * 60.0 + 30.0

# première récolte déjà prête dans le studio, puis cultures suivantes
const FIRST_HARVEST := 24             # unités (à 10 € l'unité, la première récolte pèse dans le loyer)
const REPLANT_COST := 0               # la graine est le seul coût d'une culture (plus de terreau)
const SEED_SHOP_ZONE := "republique"   # quartier de la boutique de graines (le message au pot en tient compte)
const START_CLASSIC_SEEDS := 2        # graines classiques en poche au départ (deux cultures)
const GROW_MINUTES := 2.0 * 1440.0    # 2 jours de jeu
const HARVEST_YIELD := 16             # rendement fixe d'un bac : la weed paie le quotidien, pas le départ

# demandes quotidiennes de la rue : client -> quantité, prix unitaire
const CLIENTS := {
	"laverie": {"qty": 2, "unit": 30},
	"arret": {"qty": 2, "unit": 35},
}

# ---------- vie courante et coups durs ----------
const LIVING_COST := 30               # courses, métro, charges : chaque semaine après le premier loyer (en euros)
const LIVING_PERIOD := 7
const LIVING_FLOOR := -150            # la vie courante ne fait jamais passer sous ce solde (le découvert reste à -200)
const IMPREVU_FIRST_DAY := 8          # un coup dur tous les 9 jours, à partir du jour 8
const IMPREVU_PERIOD := 9
const IMPREVUS := {
	"racket": {"from": "Dylan", "title": "Une protection qui coûte cher", "amount": 90, "refuse": "Je ne paie rien.",
		"text": "Des types passent dans la rue : « une protection », {amount} par mois, pour que rien n'arrive à ta vitrine. Dylan t'a vu discuter avec eux. Il te conseille de payer. Une fois."},
	"amende": {"from": "Préfecture", "title": "Une amende qui tombe mal", "amount": 60, "refuse": "Je la déchire.",
		"text": "Une amende au courrier : {amount}. Stationnement d'un véhicule que tu n'as jamais eu. Contester prendrait des semaines, et attirer l'attention n'est pas ce qu'il te faut."},
	"panne": {"from": "Propriétaire", "title": "Le chauffe-eau lâche", "amount": 80, "refuse": "Je me débrouille.",
		"text": "Le chauffe-eau du studio est mort. Le propriétaire veut bien envoyer quelqu'un : {amount}, et il verra tout ce qu'il y a dans l'appartement. Ou tu t'en passes."},
}
const DAILY_MAX_DELIVERIES := 3       # pistes de livraison du jour
const YANIS_CALL_EVERY := 3           # Yanis relance tous les 3 jours

# ---------- besoins : faim et fatigue ----------
const HUNGER_PER_MIN := 0.11          # 100 -> 0 en environ 15 h de jeu
const FATIGUE_PER_MIN := 0.085        # 100 -> 0 en environ 20 h de jeu
const NEED_LOW := 30.0                # en dessous : avertissement
const NEED_CRITICAL := 12.0           # en dessous : moins rapide
const STARVE_MINUTES := 60.0          # à jeun complet : une demi-vie perdue par heure (jamais sous 1 cœur)
const NIGHT_HUNGER := 25.0            # la nuit de sommeil creuse l'estomac
const REST_FATIGUE_PER_HOUR := 25.0   # s'allonger récupère un peu

# ---------- acte 2 : habitués, amis, nourrices ----------
const ACT2_DAY := 6                   # l'acte 2 s'ouvre après le premier loyer
const DEPENDENCE_PER_DELIVERY := 6
const DEPENDENCE_DECAY_AFTER := 3     # jours sans livraison avant que la dépendance baisse
const LEFT_ALONE_DEP := 55            # seuil de dépendance pour la demande « laisse-moi tranquille »
const LEFT_ALONE_SAT := 45            # et satisfaction sous ce seuil
const FAVOUR_DELAY := 8               # jours avant que l'habitué se souvienne d'avoir été respecté

# habitués : demande quotidienne (qty, prix unitaire) et goûts
const CUSTOMERS := {
	"laverie": {"name": "Loïc", "qty": 2, "unit": 30, "quality_min": 50, "patience": 90, "likes": ["mouette"], "dislikes": [], "fan": true, "hater": false,
		"sat": 50, "trust": 50, "dep": 10},
	"arret": {"name": "Numéro inconnu", "qty": 2, "unit": 35, "quality_min": 75, "patience": 30, "likes": ["phare"], "dislikes": ["orage"], "fan": false, "hater": true,
		"sat": 50, "trust": 40, "dep": 10},
	"malo": {"name": "Malo", "qty": 2, "unit": 25, "quality_min": 55, "patience": 5, "likes": ["phare"], "dislikes": ["comete"], "fan": false, "hater": true,
		"sat": 55, "trust": 50, "dep": 8},
	"nora": {"name": "Nora", "zone": "republique", "act": 1, "qty": 3, "unit": 45, "quality_min": 65, "patience": 60, "likes": ["comete"], "dislikes": [],
		"fan": true, "hater": false, "sat": 50, "trust": 45, "dep": 8},
	"theo": {"name": "Théo", "zone": "cdg", "act": 1, "qty": 4, "unit": 50, "quality_min": 70, "patience": 45, "likes": ["orage"], "dislikes": ["mouette"],
		"fan": false, "hater": true, "sat": 50, "trust": 45, "dep": 8},
	# --- clients recommandés (bouche-à-oreille) : absents au départ, ils arrivent par recommandation d'un client servi
	"lena": {"name": "Léna", "zone": "sainte_anne", "act": 1, "qty": 2, "unit": 30, "quality_min": 55, "patience": 60, "likes": ["mouette"], "dislikes": [],
		"fan": true, "hater": false, "sat": 50, "trust": 40, "dep": 6,
		"referral": {"from": ["nora", "laverie"], "after": 2, "min_day": 3}},
	"yoann": {"name": "Yoann", "zone": "cdg", "act": 1, "qty": 3, "unit": 30, "quality_min": 60, "patience": 50, "likes": ["orage"], "dislikes": [],
		"fan": false, "hater": false, "sat": 50, "trust": 40, "dep": 6,
		"referral": {"from": ["theo", "arret"], "after": 2, "min_day": 4}},
	"sam": {"name": "Sam", "zone": "republique", "act": 1, "qty": 3, "unit": 30, "quality_min": 60, "patience": 50, "likes": ["comete"], "dislikes": [],
		"fan": true, "hater": false, "sat": 50, "trust": 40, "dep": 6,
		"referral": {"from": ["laverie", "malo", "nora"], "after": 3, "min_day": 5}},
	"ruben": {"name": "Ruben", "zone": "gares", "act": 1, "qty": 4, "unit": 30, "quality_min": 65, "patience": 40, "likes": ["phare"], "dislikes": [],
		"fan": false, "hater": false, "sat": 50, "trust": 40, "dep": 6,
		"referral": {"from": ["lena", "yoann", "sam"], "after": 2, "min_day": 7}},
}
const REFERRAL_MAX_PER_DAY := 1       # arrivées échelonnées : au plus un nouveau client recommandé par jour
const MALO_FIRST_DAY := 2
const MALO_PERIOD := 2                # il commande un jour sur deux
const MALO_AFFAIR_DAY := 14           # jour où il passe une grosse commande (acte 2)
const MALO_ORDER_QTY := 4
const MALO_ORDER_UNIT := 25
const MALO_MIN_QUALITY := 70
const MALO_REPAIR_QUALITY := 80
const MALO_REPAIR_DAYS := 3
const MALO_DEADLINE_HOUR := 20
const MALO_CONFLICT_GRAVE := 60
const MALO_CONFLICT_RESOLVED := 20

# nourrices : lieux de stockage gérés par un personnage
const NOURRICES := {
	"republique": {"name": "Café des Quais", "keeper": "Roxane", "capacity": 30, "weekly": 60, "setup": 100, "trust": 40,
		"note": "Grande capacité, passage important, loyer élevé."},
	"sainte_anne": {"name": "Le Fumoir", "keeper": "Gaspard", "capacity": 15, "weekly": 35, "setup": 50, "trust": 55,
		"note": "Petite capacité, discret, loyer léger."},
}
const NOURRICE_DAYS := 7
const NOURRICE_LOW_TRUST := 30        # en dessous, des unités « disparaissent » chaque semaine
const NOURRICE_LOSS := 2

# objectif de ventes du jour, selon l'acte (1 à 4)
const DAILY_GOAL := [100, 130, 250, 400]
const ERRAND_ZONES := ["cdg", "republique", "sainte_anne", "gares"]

# ---------- acte 3 : « Ça commence à faire du bruit » ----------
const ACT3_DAY := 20
const ACT_PRICE_MULT := [1.0, 1.0, 1.5, 2.2]     # selon l'acte (1 à 4)
const ACT_QTY_MULT := [1.0, 1.0, 1.5, 2.0]
const CAR_PRICE := 3500
const CAR_FUEL := 3                    # essence par trajet
const CAR_MINUTES := 2                 # durée d'un trajet en voiture
const PHONE_PRICE := 600               # téléphone chiffré
const POLICE1_DAY := 22                # premier incident public (si l'acte 3 est ouvert)
const POLICE2_DELAY := 4               # jours avant le témoin interrogé
const POLICE3_DELAY := 6               # jours avant la convocation
const CONTROL_FINE := 60
const CONTROL_SEIZE := 4               # unités saisies si on en porte au moins CONTROL_CARRY
const CONTROL_CARRY := 6
const CONTROL_MINUTES := 45
const SUMMON_FINE := 150
const SUMMON_MINUTES := 180
const SUMMON_HOUR := 14
const SUMMON_LAWYER := 120
const MALO_RETURN_DAY := 26
const MALO_RETURN_PAY_MIN := 300
const MALO_RETURN_PAY_PCT := 0.15

# ---------- acte 4 : « Le départ » ----------
const DEPARTURE_DELAY := 3             # jours entre l'acceptation et la date proposée par Yanis
const REOFFER_DAYS := 5                # si tu refuses, nouvelle proposition après ce délai
const CONFIDE_FRIENDSHIP := 4          # amitié minimale pour oser se confier à Yanis
const LAST_EVENING_HOUR := 18          # la dernière soirée commence à cette heure la veille du départ
const EPILOGUE_MINUTES := 14 * 60      # heure fixe de l'épilogue à Montpellier

# ---------- rythme des journées (lot 5) ----------
const ACT2_DELIVERIES := 3             # acte 2 : premier loyer payé et trois clients servis
const PAGE_FROM_H := 10.0              # la page du carnet de Malo : fenêtre élargie (10 h à 14 h)
const PAGE_TO_H := 14.0
const CONCERT_FROM_H := 19.5           # le concert de Charles-de-Gaulle : 19 h 30 à 22 h
const CONCERT_TO_H := 22.0

# ---------- montée en production (lot 4) ----------
# matériel : prix, effet ; le local de République se débloque par un contrat
const SHOP := {
	"bac": {"name": "Bac supplémentaire (tente + pot)", "price": 140, "max": 2, "note": "Un plant de plus dans le studio (visible de la fenêtre)."},
	"lampe": {"name": "Lampe de croissance LED", "price": 260, "max": 1, "note": "+6 unités par plant au studio. Consomme de l'électricité."},
	"engrais": {"name": "Engrais bio", "price": 150, "max": 1, "note": "Meilleure qualité de toutes les récoltes."},
	"arrosage": {"name": "Arrosage automatique", "price": 220, "max": 1, "note": "Les plants supplémentaires se soignent seuls (qualité comme bien arrosés)."},
	"serrure": {"name": "Serrure renforcée", "price": 180, "max": 1, "note": "Les perquisitions te trouvent moins facilement (seuil de chaleur relevé de 15)."},
	"rideaux_epais": {"name": "Rideaux occultants", "price": 90, "max": 1, "note": "Personne ne voit l'intérieur : la chaleur redescend plus vite chaque nuit."},
	"literie": {"name": "Vraie literie", "price": 120, "max": 1, "note": "Tu dors mieux : l'estomac se vide moins la nuit, et s'allonger repose davantage."},
	"cuisine": {"name": "Coin cuisine équipé", "price": 150, "max": 1, "note": "Tu manges chez toi : la faim baisse 20 % moins vite."},
	"placard": {"name": "Placard de culture ventilé", "price": 650, "max": 1, "note": "2 plants invisibles de la rue, rendement plus haut. Électricité."},
}
const GROW_BASE := {"studio": 16, "placard": 20, "appart": 22}
const LAMP_BONUS := 6
const QUALITY_BASE := 60
const QUALITY_ENGRAIS := 15
const QUALITY_ARROSAGE := 10
const APPART_SLOTS := 4
const PLACARD_SLOTS := 2
const APPART_RENT := 250                # loyer de l'appartement de République, chaque semaine
const POWER_PERIOD := 7                 # facture d'électricité chaque semaine
const POWER_LAMP := 25
const POWER_PLACARD := 35
const POWER_APPART := 70
const RAID_HEAT := 60                   # au-delà, une perquisition est possible là où ça pousse
const RAID_FINE := 300
const THEFT_MIN_SLOTS := 5              # un rival ne s'intéresse à toi qu'au-delà de 5 plants
const THEFT_CHANCE := 0.08
# livreurs : commission prise sur chaque vente, fiabilité (risque d'arrestation par livraison)
const COURIERS := {
	"ines": {"name": "Inès", "rate": 0.15, "risk": 0.02, "per_day": 2},
	"nino": {"name": "Nino", "rate": 0.20, "risk": 0.05, "per_day": 3},
	"kev": {"name": "Kev", "rate": 0.25, "risk": 0.08, "per_day": 4},
}
const COURIER_AWAY_DAYS := 3

# ---------- chaleur policière par quartier (lot 3) ----------
const HEAT_DECAY := 15                # la chaleur d'un quartier baisse chaque nuit
const HEAT_SEEN_WEED := 15            # une patrouille t'a vu avec de la weed en main
const HEAT_KO := 25                   # un passant mis KO sous les yeux d'un agent
const HEAT_CARRY := 25                # vu en train de porter quelqu'un
const HEAT_HIT_COP := 30              # un agent frappé
const HEAT_ROB := 35                  # un braquage
const SEARCH_CHANCE_MIN := 0.10       # fouille quand on parle à un agent avec de la weed : quartier calme…
const SEARCH_CHANCE_MAX := 0.60       # …quartier brûlant

# ---------- poursuite policière (perception réelle, distincte de la pression policière de l'histoire) ----------
const COP_VIEW_DIST := 22.0           # portée de vue d'un policier (joueur debout)
const COP_VIEW_DIST_CROUCH := 12.0    # accroupi : bien moins visible
const COP_VIEW_COS := 0.3             # demi-champ de vision (~72°)
const COP_LOSE_SIGHT_S := 2.0         # sans vue sur le joueur : « Poursuivi » devient « Recherché » après ce délai
const COP_SEARCH_SECONDS := 10.0      # durée de la recherche avant « Vous les avez semés » (réglable)
