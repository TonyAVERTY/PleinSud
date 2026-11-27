extends RefCounted
# Tous les montants, durées et seuils de la campagne : on règle l'équilibrage ici.

const START_MONEY := -50              # solde bancaire au réveil (en euros)
const OVERDRAFT_LIMIT_CENTS := -20000   # découvert maximal : -200,00 € inclus ; strictement dessous = fin de partie
const GOAL_MONEY := 1000000           # objectif final : partir dans le Sud
const RENT := 430                     # loyer mensuel
const RENT_FIRST_DAY := 5             # premier prélèvement : fin du jour 5
const RENT_PERIOD := 30               # puis tous les 30 jours
const LATE_FEE := 40                  # frais bancaires en cas de retard
const LATE_GRACE_DAYS := 3            # délai de rattrapage accordé
const YANIS_FRIENDSHIP_LOSS := 2      # coût relationnel si Yanis doit dépanner

const START_MINUTES := 7.0 * 60.0 + 30.0

# première récolte déjà prête dans le studio, puis cultures suivantes
const FIRST_HARVEST := 10             # unités
const REPLANT_COST := 20              # engrais / terreau
const GROW_MINUTES := 2.0 * 1440.0    # 2 jours de jeu
const HARVEST_YIELD := 8

# demandes quotidiennes de la rue : client -> quantité, prix unitaire
const CLIENTS := {
	"laverie": {"qty": 2, "unit": 30},
	"arret": {"qty": 2, "unit": 35},
}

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
	"nora": {"name": "Nora", "zone": "republique", "act": 3, "qty": 3, "unit": 45, "quality_min": 65, "patience": 60, "likes": ["comete"], "dislikes": [],
		"fan": true, "hater": false, "sat": 50, "trust": 45, "dep": 8},
	"theo": {"name": "Théo", "zone": "cdg", "act": 3, "qty": 4, "unit": 50, "quality_min": 70, "patience": 45, "likes": ["orage"], "dislikes": ["mouette"],
		"fan": false, "hater": true, "sat": 50, "trust": 45, "dep": 8},
}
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
