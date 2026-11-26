extends RefCounted
# Tous les montants, durées et seuils de la campagne : on règle l'équilibrage ici.

const START_MONEY := -50              # solde bancaire au réveil (en euros)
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
