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
