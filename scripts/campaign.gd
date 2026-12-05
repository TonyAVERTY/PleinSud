extends RefCounted
# État et règles de la campagne « Plein Sud » : argent, loyer, culture, lots, habitués, affaire Malo,
# amis, promesses, nourrices, notifications. Aucune dépendance à la scène : testable seul.

const B := preload("res://scripts/balance.gd")
const V := preload("res://scripts/variants.gd")
const W := preload("res://scripts/wardrobe.gd")
const Transit := preload("res://scripts/transit.gd")
const M := preload("res://scripts/missions.gd")
const P := preload("res://scripts/progress.gd")
const K := preload("res://scripts/contracts.gd")

var wardrobe_owned: Array = W.default_owned()   # vêtements possédés (par emplacement de sauvegarde)
var wardrobe_worn: Dictionary = W.DEFAULT_WORN.duplicate()   # tenue portée : emplacement -> article
var contacts: Dictionary = {}                  # clients recommandés déjà connus : clé -> {"from": parrain, "day": jour}
var classic_seeds := B.START_CLASSIC_SEEDS    # graines de Weed classique (les variétés sont dans `ingredients`)
var money_c := B.START_MONEY * 100     # solde en centimes : seule représentation exacte pour comparer le seuil
var overdraft_breached := false        # vrai dès que le solde passe strictement sous le découvert maximal
var debt_end := {}                     # bilan de la fin « abandon » ({"day", "balance_c"}), vide tant que la partie continue
# `money` reste le solde en euros entiers (arrondi vers le bas) pour tout le code existant ; l'écriture conserve les centimes.
var money: int:
	get:
		return floori(float(money_c) / 100.0)
	set(v):
		money_c = v * 100 + posmod(money_c, 100)
		_check_overdraft()


func set_cents(c: int) -> void:
	money_c = c
	_check_overdraft()


func add_cents(delta: int) -> void:
	money_c += delta
	_check_overdraft()


func _check_overdraft() -> void:
	# Règle unique pour tous les débits (achats, métro, frais, loyer, amendes…) : -200,00 € continue, en dessous c'est fini.
	if money_c < B.OVERDRAFT_LIMIT_CENTS and debt_end.is_empty():
		overdraft_breached = true


func owns_clothing(id: String) -> bool:
	return wardrobe_owned.has(id)


func buy_clothing(id: String) -> bool:
	# Achat d'un vêtement : refusé s'il est inconnu ou déjà possédé (pas de double débit). Le prix passe par la règle du découvert.
	if not W.ITEMS.has(id) or owns_clothing(id) or not can_pay(W.price_of(id)):
		return false
	money -= W.price_of(id)
	wardrobe_owned.append(id)
	return true


func wear_clothing(id: String) -> bool:
	if not W.ITEMS.has(id) or not owns_clothing(id):
		return false
	wardrobe_worn[W.ITEMS[id]["slot"]] = id
	return true


func would_breach(cost_euros: int) -> bool:
	return money_c - cost_euros * 100 < B.OVERDRAFT_LIMIT_CENTS


func can_pay(cost_euros: int) -> bool:
	# Un achat n'est jamais refusé à cause d'un solde négatif : le découvert permet d'aller jusqu'à -200 € ;
	# au-delà, l'achat est possible mais met fin à la partie (l'écran de confirmation le dit avant).
	return cost_euros >= 0


static func fmt_cents(c: int) -> String:
	var neg := c < 0
	var a := absi(c)
	var s := fmt(a / 100).trim_suffix(" €")      # fmt ajoute déjà « € » : on le remet une seule fois à la fin
	var cents := a % 100
	return "%s%s%s €" % ["−" if neg else "", s, (",%02d" % cents) if cents != 0 else ""]
var act := 1
var rent_status := "pending"          # pending | late
var rent_due_day := B.RENT_FIRST_DAY
var rent_amount := B.RENT
var rent_paid_count := 0
var shutters_open := false
var curtains_closed := false
var windows_broken: Array = []     # abscisses (x) des fenêtres du studio brisées par des tirs
var pot := {}
var demands := {}                     # client -> {qty, unit, state, accepted_at, special, deadline, min_quality}
var notifs: Array = []                # {id, from, title, text, read, choices, answered}
var yanis_debt := 0
var yanis_friendship := 3
var yanis_called_day := 0
var late_count := 0
var police_seen := 0
var lots: Array = []                  # {id, ings, quality, qty, day}
var stash_lots: Array = []            # lots de weed rangés dans l'armoire du studio (mêmes champs) : ni portés ni saisissables
var next_lot := 1
var selected_lot := 0
var ingredients := {}
var customers := {}
var malo := {}
var promises: Array = []
var friends := {}
var nourrices := {}
var decisions: Array = []
var fx := {}
var memories: Array = []
var yanis_calls := 0
var yanis_chair := {"state": "none", "day": 0, "outcome": "", "kind": "", "mtp": false}    # l'appel la veille du loyer, la deuxième chaise
var home := "studio"                 # où l'on dort : « studio » (Gares) ou « appart » (République)
var owns_car := false
var car_zone := "gares"
var has_crypto := false
var police := {}
var departure := {}
var door := {"open": false, "locked": false}
var daily := {"day": 0, "tasks": []}      # objectifs du jour : {id, text, target}
var earned_today := 0
var visited_today: Array = []
var map_discovered: Array = ["gares"]   # quartiers révélés sur la carte (Gares au départ)
var contracts: Dictionary = _contract_defaults()   # contrats de quartier : offres, contrat en cours, bilan
var missions: Dictionary = {}          # missions de découverte : id -> {"state": "active" | "done", "step", "day", "done_day"}
var map_target := ""                   # repère suivi sur la carte (identifiant de lieu), "" = aucun
var daily_flags := {}
var grow: Dictionary = _grow_defaults()   # production : bacs, placard, appartement, matériel, livreurs
var day_stats := {"start_money": B.START_MONEY, "sales": 0}   # bilan du soir : argent au réveil, ventes du jour
var announced := {}                    # moments forts déjà annoncés la veille : id -> jour
var heat := {}                         # chaleur policière par quartier (0 à 100) : ce que la police a vu ici récemment
var opening := {"loic": false, "outside": false, "dette": ""}
var rep := {"gares": 0, "cdg": 0, "republique": 0, "sainte_anne": 0}   # réputation par quartier (-100 méfiance, +100 confiance)
var street := {"day": 0, "last": "", "ignored": 0, "seq": 0}           # événements de rue : dernier jour, dernier événement, aides refusées
var skills := {"discretion": 0, "persuasion": 0, "debrouille": 0}      # points d'expérience par compétence
var collection: Array = []                                             # souvenirs rassemblés
var needs := {"faim": 100.0, "fatigue": 100.0}   # besoins de base (100 = rassasié, reposé)   # début de partie : Loïc a écrit (volets ouverts), première sortie du studio


func has_gear(id: String) -> bool:
	return grow["gear"].has(id) and bool(grow["gear"][id])


func skill_level(id: String) -> int:
	return P.level(int(skills.get(id, 0)))


func skill_xp(id: String, n: int = 1) -> bool:
	# Vrai si ce point fait monter d'un niveau.
	if not skills.has(id):
		return false
	var before := P.level(int(skills[id]))
	skills[id] = int(skills[id]) + n
	return P.level(int(skills[id])) > before


func unlock(id: String) -> bool:
	if not P.COLLECTION.has(id) or collection.has(id):
		return false
	collection.append(id)
	return true


func rep_sum() -> int:
	var s := 0
	for z in rep:
		s += int(rep[z])
	return s


func _tag_extra(tag: String) -> int:
	# Articles portés qui disent quelque chose, la tenue de départ ne comptant pas.
	var n := 0
	for s in wardrobe_worn:
		var id := str(wardrobe_worn[s])
		if (W.TAGS[tag] as Array).has(id) and id != str(W.DEFAULT_WORN.get(s, "")):
			n += 1
	return n


func heat_scale() -> float:
	return (1.0 - 0.10 * float(skill_level("discretion"))) * (1.0 - 0.05 * float(mini(4, _tag_extra("discret")))) * (1.0 + 0.08 * float(mini(3, _tag_extra("suspect"))))


func add_rep(zone: String, n: int) -> void:
	if rep.has(zone):
		if n > 0:
			n = int(round(float(n) * (1.0 + 0.12 * float(mini(4, _tag_extra("respect"))))))      # bien habillé, on t'accorde plus
		rep[zone] = clampi(int(rep[zone]) + n, -100, 100)


func rep_of(zone: String) -> int:
	return int(rep.get(zone, 0))


static func rep_label(v: int) -> String:
	if v >= 30:
		return "on t'apprécie ici"
	if v >= 10:
		return "on commence à te connaître"
	if v <= -30:
		return "on se méfie de toi ici"
	if v <= -10:
		return "regards en coin"
	return "personne ne te connaît"


func price_with_rep(zone: String, base: int) -> int:
	# Un quartier qui t'apprécie fait un geste ; un quartier qui se méfie majore ses prix.
	var v := rep_of(zone)
	if v >= 30:
		return maxi(1, int(round(float(base) * 0.85)))
	if v <= -30:
		return int(round(float(base) * 1.25))
	return base


func needs_tick(m: float) -> void:
	# m minutes de jeu écoulées éveillé.
	var k := 1.0 - 0.05 * float(skill_level("debrouille"))
	needs["faim"] = maxf(0.0, float(needs["faim"]) - B.HUNGER_PER_MIN * m * k * (0.8 if has_gear("cuisine") else 1.0))
	needs["fatigue"] = maxf(0.0, float(needs["fatigue"]) - B.FATIGUE_PER_MIN * m * k)


func eat(amount: float) -> void:
	needs["faim"] = minf(100.0, float(needs["faim"]) + amount)


func rest_up(amount: float) -> void:
	needs["fatigue"] = minf(100.0, float(needs["fatigue"]) + amount)


func after_sleep() -> void:
	needs["fatigue"] = 100.0
	needs["faim"] = maxf(0.0, float(needs["faim"]) - (B.NIGHT_HUNGER * 0.5 if has_gear("literie") else B.NIGHT_HUNGER))


func _init() -> void:
	notifs = []
	add_notif("banque_debut", "Banque", "Solde disponible",
		"Solde disponible : −50,00 €. Prochain prélèvement : loyer, 430 €, dans 5 jours.")
	add_notif("yanis_balcon", "Yanis", "Yanis",
		"J'ai enfin trouvé un appart avec un balcon. Bon, si je sors une chaise, je peux plus ouvrir la porte. Mais y a la place pour toi.")
	pot = {"state": "ready", "yield": B.FIRST_HARVEST, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	for k in B.CUSTOMERS:
		var c: Dictionary = B.CUSTOMERS[k]
		customers[k] = {"sat": c["sat"], "trust": c["trust"], "dep": c["dep"], "deliveries": 0, "last_day": 0,
			"left": "none", "reviews": [], "favour_day": 0, "grudge_day": 0}
	malo = {"conflict": 0, "stage": 0, "resolved": false, "history": [], "paid": 0, "repair_due": 0,
		"meet_pending": false, "order_made": false, "order_day": 0, "met": false, "met_day": 0,
		"page": {"state": "none", "day": 0, "outcome": "", "recalled": false}}     # la page du carnet emportée par le vent
	friends = {"ines": {"trust": 0, "helps": 0, "met": false, "cafe": false, "locked_until": 0},
		"nino": {"helps": 0, "met": false, "scene": false, "met_day": 0,
			"concert": {"state": "none", "day": 0, "outcome": "", "seen": false, "recalled": false, "nino": false}}}     # le concert de Charles-de-Gaulle
	for s in B.NOURRICES:
		nourrices[s] = {"hired": false, "stock": [], "trust": int(B.NOURRICES[s]["trust"]), "next_pay": 0, "suspended": false, "missed": 0}
	police = _police_defaults()
	departure = _departure_defaults()
	_make_demands(1)
	demands = {}                      # jour 1 : personne ne commande avant que Loïc écrive (volets ouverts)
	build_daily(1)


static func _departure_defaults() -> Dictionary:
	return {"state": "none", "day": 0, "offer_day": 0, "declined": 0, "told": false, "evening_toast": false, "train_taken": false, "ending": 0}


static func _police_defaults() -> Dictionary:
	return {"level": 0, "ev1_day": 0, "ev2_day": 0, "control_pending": false, "control_done": false,
		"summon_day": 0, "summon_status": "none", "interrupted": 0, "witness": "", "log": [],
		"suspicion": 0, "searches": 0, "arrests": 0, "assaults": 0, "spy_warned_day": 0}


static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	out = s + out
	return ("−" if n < 0 else "") + out + " €"


static func abs_time(day: int, minutes: float) -> float:
	return float(day - 1) * 1440.0 + minutes


# ---------- notifications, décisions, promesses ----------

func add_notif(id: String, from: String, title: String, text: String, choices: Array = []) -> void:
	for n in notifs:
		if n["id"] == id:
			return
	notifs.append({"id": id, "from": from, "title": title, "text": text, "read": false, "choices": choices, "answered": false})


func unread() -> int:
	var c := 0
	for n in notifs:
		if not n["read"]:
			c += 1
	return c


func pending_choices() -> int:
	var c := 0
	for n in notifs:
		# une offre de contrat est facultative : elle n'attend pas de réponse, elle expire
		if not n.get("answered", true) and not n.get("choices", []).is_empty() and not str(n["id"]).begins_with("contrat_") and not str(n["id"]).begins_with("livreur_"):
			c += 1
	return c


func read_notif(id: String) -> void:
	for n in notifs:
		if n["id"] == id:
			n["read"] = true


func notif(id: String) -> Dictionary:
	for n in notifs:
		if n["id"] == id:
			return n
	return {}


func answer_notif(id: String) -> void:
	for n in notifs:
		if n["id"] == id:
			n["answered"] = true
			n["read"] = true


func decide(id: String, day: int, text: String) -> void:
	decisions.append({"id": id, "day": day, "text": text})


func has_decision(id: String) -> bool:
	for d in decisions:
		if d["id"] == id:
			return true
	return false


func add_promise(id: String, who: String, due_day: int, text: String) -> void:
	for p in promises:
		if p["id"] == id and p["status"] == "open":
			return
	promises.append({"id": id, "who": who, "due_day": due_day, "text": text, "status": "open"})


func keep_promise(id: String) -> bool:
	for p in promises:
		if p["id"] == id and p["status"] == "open":
			p["status"] = "kept"
			return true
	return false


func promise_open(id: String) -> bool:
	for p in promises:
		if p["id"] == id and p["status"] == "open":
			return true
	return false


# ---------- loyer ----------

func rent_total() -> int:
	return rent_amount + (B.LATE_FEE if rent_status == "late" else 0)


func goal_remaining() -> int:
	return maxi(0, rent_total() - money)


func days_left(day: int) -> int:
	return maxi(0, rent_due_day - day)


func settle(day: int) -> Array:
	# Applique les échéances dépassées. Idempotent : chaque prélèvement n'est fait qu'une fois.
	var events: Array = []
	var guard := 0
	while day > rent_due_day and guard < 20:
		guard += 1
		if money >= rent_total():
			var late := rent_status == "late"
			var amount := rent_total()
			money -= amount
			rent_paid_count += 1
			events.append("Prélèvement du loyer : −%s." % fmt(amount))
			add_notif("loyer_%d" % rent_paid_count, "Banque", "Loyer prélevé",
				"Loyer de %s prélevé%s. Solde : %s." % [fmt(amount), " (frais de retard compris)" if late else "", fmt(money)])
			rent_due_day += B.RENT_PERIOD - (B.LATE_GRACE_DAYS if late else 0)
			rent_status = "pending"
		elif rent_status == "pending":
			rent_status = "late"
			late_count += 1
			rent_due_day += B.LATE_GRACE_DAYS
			events.append("Loyer impayé : %s de frais, nouveau délai de %d jours." % [fmt(B.LATE_FEE), B.LATE_GRACE_DAYS])
			add_notif("retard_%d" % late_count, "Propriétaire", "Retard de loyer",
				"Bonjour, le loyer de %s n'a pas pu être prélevé. Des frais de %s s'ajoutent. Je vous laisse %d jours pour régulariser." % [fmt(rent_amount), fmt(B.LATE_FEE), B.LATE_GRACE_DAYS])
		else:
			var amount2 := rent_total()
			money -= amount2
			var gap := 0
			if money < 0:
				gap = -money
				money = 0
			yanis_debt += gap
			yanis_friendship = maxi(0, yanis_friendship - B.YANIS_FRIENDSHIP_LOSS)
			rent_paid_count += 1
			events.append("Yanis a avancé %s pour ton loyer." % fmt(gap))
			add_notif("yanis_depannage_%d" % late_count, "Yanis", "Yanis",
				"J'ai vu que ton loyer coinçait. Je t'ai avancé %s, ne dis rien. Tu me rends quand tu peux. Mais fais gaffe à toi, d'accord ?" % fmt(gap))
			rent_due_day += B.RENT_PERIOD - B.LATE_GRACE_DAYS
			rent_status = "pending"
	return events


# ---------- lots (identité conservée jusqu'au client) ----------

func add_lot(ings: Array, quality: int, qty: int, day: int) -> int:
	if qty <= 0:
		return 0
	var id := next_lot
	next_lot += 1
	lots.append({"id": id, "ings": ings.duplicate(), "quality": quality, "qty": qty, "day": day})
	return id


func total_qty() -> int:
	var n := 0
	for l in lots:
		n += int(l["qty"])
	return n


func lot_name(l: Dictionary) -> String:
	return V.name_of(l["ings"])


func reconcile(count: int, day: int) -> void:
	# L'inventaire fait foi pour la quantité : les lots s'y ajustent.
	var diff := count - total_qty()
	if diff > 0:
		add_lot([], V.BASE_QUALITY, diff, day)
	elif diff < 0:
		take(-diff, -1)


func take(qty: int, prefer_id: int) -> Array:
	# Retire qty unités (le lot préféré d'abord, puis par ancienneté). Retourne [{lot..., qty}].
	var out: Array = []
	var need := qty
	var order: Array = []
	for l in lots:
		if int(l["id"]) == prefer_id:
			order.append(l)
	for l in lots:
		if int(l["id"]) != prefer_id:
			order.append(l)
	for l in order:
		if need <= 0:
			break
		var n := mini(need, int(l["qty"]))
		out.append({"id": l["id"], "ings": l["ings"].duplicate(), "quality": l["quality"], "qty": n, "day": l["day"]})
		l["qty"] = int(l["qty"]) - n
		need -= n
	lots = lots.filter(func(l): return int(l["qty"]) > 0)
	return out


func stash_put(parts: Array) -> void:
	# Range des parts de lots dans l'armoire (fusion par variété et qualité).
	for p in parts:
		var merged := false
		for l in stash_lots:
			if l["ings"] == p["ings"] and int(l["quality"]) == int(p["quality"]):
				l["qty"] = int(l["qty"]) + int(p["qty"])
				merged = true
				break
		if not merged:
			stash_lots.append({"id": int(p["id"]), "ings": Array(p["ings"]).duplicate(), "quality": int(p["quality"]), "qty": int(p["qty"]), "day": int(p["day"])})


func stash_take(qty: int) -> Array:
	# Reprend qty unités de l'armoire, les plus anciennes d'abord. Retourne les parts reprises.
	var out: Array = []
	var need := qty
	for l in stash_lots:
		if need <= 0:
			break
		var n := mini(need, int(l["qty"]))
		out.append({"id": l["id"], "ings": l["ings"].duplicate(), "quality": l["quality"], "qty": n, "day": l["day"]})
		l["qty"] = int(l["qty"]) - n
		need -= n
	stash_lots = stash_lots.filter(func(l): return int(l["qty"]) > 0)
	return out


func stash_qty() -> int:
	var n := 0
	for l in stash_lots:
		n += int(l["qty"])
	return n


func give_back(parts: Array, day: int) -> void:
	for p in parts:
		var merged := false
		for l in lots:
			if l["ings"] == p["ings"] and int(l["quality"]) == int(p["quality"]):
				l["qty"] = int(l["qty"]) + int(p["qty"])
				merged = true
				break
		if not merged:
			add_lot(p["ings"], int(p["quality"]), int(p["qty"]), day)


# ---------- demandes et habitués ----------

func is_referral(k: String) -> bool:
	return B.CUSTOMERS[k].has("referral")


func is_known(k: String) -> bool:
	# client de départ, ou client recommandé dont le contact a été reçu
	return not is_referral(k) or contacts.has(k)


func known_customers() -> Array:
	var out: Array = []
	for k in B.CUSTOMERS:
		if is_known(k):
			out.append(k)
	return out


func known_state() -> Dictionary:
	var out := {}
	for k in known_customers():
		out[k] = customers[k]
	return out


func _referral_ready(k: String, day: int) -> String:
	# Renvoie le parrain (premier client servi assez souvent), ou "" : plusieurs chemins possibles.
	var r: Dictionary = B.CUSTOMERS[k]["referral"]
	if day < int(r["min_day"]):
		return ""
	for f in r["from"]:
		if is_known(f) and customers.has(f) and int(customers[f]["deliveries"]) >= int(r["after"]) and customers[f]["left"] != "respected":
			return str(f)
	return ""


func _referrals_day(day: int, ev: Array) -> void:
	var added := 0
	for k in B.CUSTOMERS:
		if added >= B.REFERRAL_MAX_PER_DAY:
			break
		if not is_referral(k) or contacts.has(k):
			continue
		var f := _referral_ready(k, day)
		if f == "":
			continue
		contacts[k] = {"from": f, "day": day}
		added += 1
		var cfg: Dictionary = B.CUSTOMERS[k]
		var from_name: String = B.CUSTOMERS[f]["name"]
		add_notif("reco_%s" % k, cfg["name"], cfg["name"],
			"Salut, c'est %s. %s m'a donné ton numéro. Il paraît que ta weed vaut le détour. Je suis %s, je passe commande quand tu veux." % [cfg["name"], from_name, _place_of(k)])
		ev.append("%s t'a recommandé : %s a ton numéro." % [from_name, cfg["name"]])


func _place_of(k: String) -> String:
	return {"sainte_anne": "place Sainte-Anne", "cdg": "esplanade Charles-de-Gaulle", "republique": "sur les quais de République", "gares": "près de la gare"}.get(str(B.CUSTOMERS[k].get("zone", "")), "dans le coin")


func loic_writes(day: int) -> void:
	# Volets ouverts le premier matin : Loïc, de la laverie, écrit. Sa commande est la seule du jour.
	if bool(opening["loic"]):
		return
	opening["loic"] = true
	add_notif("loic_premier", "Loïc", "Loïc",
		"Salut, c'est Loïc, de la laverie en face. On m'a dit que tu pouvais dépanner… Juste deux sachets, rien de plus. Je suis à la laverie ce matin. Discret, hein.")
	_make_demands(day)
	for k in demands.keys():
		if k != "laverie":
			demands.erase(k)
	build_daily(day)                  # la commande de Loïc entre dans les objectifs du jour


func skip_opening(day: int) -> void:
	# Début de partie considéré comme joué (Loïc a écrit, studio déjà quitté) : commandes du jour comme d'habitude.
	opening = {"loic": true, "outside": true, "dette": "skip"}
	if demands.is_empty():
		_make_demands(day)
		build_daily(day)


# ---------- montée en production (lot 4) ----------

static func _grow_defaults() -> Dictionary:
	return {"bacs": 1, "placard": false, "appart": false, "gear": {"lampe": false, "engrais": false, "arrosage": false},
		"slots": {"studio": [], "placard": [], "appart": []}, "power_day": 0, "power_cut": false, "rent_day": 0,
		"couriers": {}, "log": []}


func slot_count(loc: String) -> int:
	match loc:
		"studio":
			return int(grow["bacs"]) - 1          # le bac principal reste `pot`
		"placard":
			return B.PLACARD_SLOTS if bool(grow["placard"]) else 0
		"appart":
			return B.APPART_SLOTS if bool(grow["appart"]) else 0
	return 0


func slots(loc: String) -> Array:
	var a: Array = grow["slots"][loc]
	while a.size() < slot_count(loc):
		a.append({"state": "empty", "ready_at": 0.0, "yield": 0, "quality": 0})
	while a.size() > slot_count(loc):
		a.pop_back()
	return a


func slot_yield(loc: String) -> int:
	var y: int = int(B.GROW_BASE[loc])
	if loc in ["studio", "placard"] and bool(grow["gear"]["lampe"]):
		y += B.LAMP_BONUS
	return y


func slot_quality() -> int:
	var q: int = B.QUALITY_BASE
	if bool(grow["gear"]["engrais"]):
		q += B.QUALITY_ENGRAIS
	if bool(grow["gear"]["arrosage"]):
		q += B.QUALITY_ARROSAGE
	return mini(q, 100)


func plant_all(loc: String, now: float) -> int:
	# Plante une graine classique dans chaque emplacement vide (une graine par plant).
	var n := 0
	for s in slots(loc):
		if s["state"] == "empty" and classic_seeds > 0:
			classic_seeds -= 1
			s["state"] = "growing"
			s["ready_at"] = now + B.GROW_MINUTES
			s["yield"] = slot_yield(loc)
			s["quality"] = slot_quality()
			n += 1
	return n


func ready_count(loc: String, now: float) -> int:
	return slots(loc).filter(func(s): return s["state"] == "growing" and now >= float(s["ready_at"])).size()


func growing_count(loc: String) -> int:
	var n := slots(loc).filter(func(s): return s["state"] == "growing").size()
	if loc == "studio" and pot["state"] != "empty":
		n += 1
	return n


func harvest_all(loc: String, now: float, day: int, room := 1 << 30) -> int:
	# Récolte ce qui est prêt et tient dans le sac (room) : un lot par plant ; le reste attend sur pied.
	var total := 0
	for s in slots(loc):
		if s["state"] == "growing" and now >= float(s["ready_at"]) and total + int(s["yield"]) <= room:
			add_lot([], int(s["quality"]), int(s["yield"]), day)
			total += int(s["yield"])
			s["state"] = "empty"
	return total


func total_slots() -> int:
	return 1 + slot_count("studio") + slot_count("placard") + slot_count("appart")


func shop_can_buy(item: String) -> String:
	# « » si l'achat est possible, sinon la raison.
	if not B.SHOP.has(item):
		return "Article inconnu."
	var have := int(grow["bacs"]) - 1 if item == "bac" else (1 if (item == "placard" and bool(grow["placard"])) or (grow["gear"].has(item) and bool(grow["gear"][item])) else 0)
	if have >= int(B.SHOP[item]["max"]):
		return "Déjà équipé."
	if not can_pay(int(B.SHOP[item]["price"])):
		return "Pas assez d'argent."
	return ""


func shop_buy(item: String) -> bool:
	if shop_can_buy(item) != "":
		return false
	money -= int(B.SHOP[item]["price"])
	match item:
		"bac":
			grow["bacs"] = int(grow["bacs"]) + 1
		"placard":
			grow["placard"] = true
		_:
			grow["gear"][item] = true
	if int(grow["power_day"]) == 0 and power_cost() > 0:
		grow["power_day"] = 1                 # la facture arrive à la fin de la semaine en cours
	return true


func unlock_appart(day: int) -> void:
	grow["appart"] = true
	grow["rent_day"] = day + B.POWER_PERIOD
	add_notif("appart_%d" % day, "Dylan", "Appartement de République",
		"Les clés sont sous le paillasson, rue Saint-Malo, à République. Quatre plants, lampes comprises. Le loyer, c'est %d € par semaine, et je passe le prendre moi-même." % B.APPART_RENT)


func power_cost() -> int:
	var c := 0
	if bool(grow["gear"]["lampe"]):
		c += B.POWER_LAMP
	if bool(grow["placard"]):
		c += B.POWER_PLACARD
	if bool(grow["appart"]):
		c += B.POWER_APPART
	return c


func hire_courier(id: String, day: int) -> bool:
	if not B.COURIERS.has(id) or grow["couriers"].has(id):
		return false
	grow["couriers"][id] = {"since": day, "away_until": 0, "sales": 0}
	return true


func _production_day(day: int, ev: Array) -> void:
	# Chaque nuit : électricité, loyer de l'appartement, croissance en panne, perquisitions, vols, puis les livreurs.
	var r := RandomNumberGenerator.new()
	r.seed = day * 7919 + int(money_c % 1000)
	# électricité : facture chaque semaine ; impayée, le courant est coupé (placard et appartement ne poussent plus)
	var pc := power_cost()
	if pc > 0 and int(grow["power_day"]) > 0 and day % B.POWER_PERIOD == 0:
		if money_c - pc * 100 >= B.OVERDRAFT_LIMIT_CENTS:
			money -= pc
			grow["power_cut"] = false
			ev.append("Électricité : %s prélevés." % fmt(pc))
		else:
			grow["power_cut"] = true
			ev.append("Facture d'électricité impayée : courant coupé au placard et à l'appartement.")
			add_notif("courant_%d" % day, "Fournisseur d'énergie", "Coupure", "Facture impayée (%s). Le courant est coupé jusqu'au prochain paiement." % fmt(pc))
	if bool(grow["power_cut"]):
		for loc in ["placard", "appart"]:
			for s in slots(loc):
				if s["state"] == "growing":
					s["ready_at"] = float(s["ready_at"]) + 1440.0          # sans lumière, ça ne pousse plus
	# loyer de l'appartement
	if bool(grow["appart"]) and day >= int(grow["rent_day"]):
		if money_c - B.APPART_RENT * 100 >= B.OVERDRAFT_LIMIT_CENTS:
			money -= B.APPART_RENT
			grow["rent_day"] = day + B.POWER_PERIOD
			ev.append("Appartement de République : %s de loyer." % fmt(B.APPART_RENT))
		else:
			grow["appart"] = false
			grow["slots"]["appart"] = []
			ev.append("Loyer de l'appartement impayé : Dylan a récupéré les clés (et les plants).")
	# perquisitions : là où ça pousse et où le quartier est chaud
	for spot in [["studio", "gares"], ["appart", "republique"]]:
		var h := heat_of(spot[1])
		if h >= B.RAID_HEAT + (15 if has_gear("serrure") else 0) and growing_count(spot[0]) > 0 and r.randf() < float(h - 50) / 100.0:
			_raid(spot[0], spot[1], day, ev)
	# vol par un rival quand tu deviens trop gros
	if total_slots() >= B.THEFT_MIN_SLOTS and total_qty() > 0 and r.randf() < B.THEFT_CHANCE:
		var stolen := int(total_qty() / 2)
		take(stolen, -1)
		ev.append("Cambriolage : %d unité(s) volée(s) dans ta réserve." % stolen)
		add_notif("vol_%d" % day, "Numéro masqué", "Numéro masqué", "Belle récolte. Elle est à nous, maintenant. Tu grossis trop vite.")
		decide("vol_%d" % day, day, "Un rival t'a volé %d unités." % stolen)


func _raid(loc: String, zone: String, day: int, ev: Array) -> void:
	for s in slots(loc):
		s["state"] = "empty"
	if loc == "studio":
		pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
		grow["gear"]["lampe"] = false            # saisie
	money -= B.RAID_FINE
	heat[zone] = maxi(0, int(heat.get(zone, 0)) - 30)
	police["arrests"] = int(police["arrests"]) + 1
	var where := "ton studio" if loc == "studio" else "l'appartement de République"
	ev.append("Perquisition à %s : plants saisis, amende de %s." % [where, fmt(B.RAID_FINE)])
	add_notif("perquisition_%s_%d" % [loc, day], "Commissariat", "Perquisition", "Une perquisition a eu lieu à %s ce matin. Plants et matériel saisis. Amende : %s." % [where, fmt(B.RAID_FINE)])
	decide("perquisition_%s_%d" % [loc, day], day, "Perquisition à %s." % where)


func couriers_deliver(day: int, now: float, ev: Array) -> void:
	# Les livreurs servent les commandes du jour avec ton stock, et gardent leur commission.
	var r := RandomNumberGenerator.new()
	r.seed = day * 104729
	for id in grow["couriers"]:
		var c: Dictionary = grow["couriers"][id]
		var cfg: Dictionary = B.COURIERS[id]
		if day < int(c["away_until"]):
			continue
		var done := 0
		for k in demands.keys():
			if done >= int(cfg["per_day"]):
				break
			var dm: Dictionary = demands[k]
			if dm["state"] != "new" or str(dm.get("special", "")) != "" or int(dm["unit"]) <= 0 or total_qty() < int(dm["qty"]):
				continue
			if r.randf() < float(cfg["risk"]):
				take(int(dm["qty"]), -1)
				dm["state"] = "done"
				c["away_until"] = day + B.COURIER_AWAY_DAYS
				add_heat("gares", 10)
				ev.append("%s s'est fait arrêter en livrant : %d unité(s) saisie(s), absent %d jours." % [cfg["name"], int(dm["qty"]), B.COURIER_AWAY_DAYS])
				break
			accept(k, now)
			var res := complete(k, now + 30.0, day)
			if res.is_empty():
				continue
			var fee := int(round(float(res["gain"]) * float(cfg["rate"])))
			money -= fee
			c["sales"] = int(c["sales"]) + 1
			done += 1
			ev.append("%s a livré %s : +%s (−%s de commission)." % [cfg["name"], B.CUSTOMERS[k]["name"], fmt(int(res["gain"])), fmt(fee)])


# ---------- rythme des journées (lot 5) ----------

func deliveries_total() -> int:
	var n := 0
	for k in customers:
		n += int(customers[k]["deliveries"])
	return n


func act2_ready() -> bool:
	# Acte 2 : le premier loyer payé et trois clients servis (à ton rythme, pas à une date).
	return rent_paid_count >= 1 and deliveries_total() >= B.ACT2_DELIVERIES


func act3_ready() -> bool:
	# Acte 3 : tu produis plus (4 plants ou un placard) et la police te connaît (vu, fouillé ou quartier chaud).
	var bigger := total_slots() >= 4 or bool(grow["placard"])
	var known := int(police["suspicion"]) >= 1 or int(police["searches"]) >= 1 or int(police["arrests"]) >= 1
	for z in heat:
		known = known or int(heat[z]) >= 20
	return bigger and known


func start_day_stats() -> void:
	day_stats = {"start_money": money, "sales": 0}


func upcoming_events(day: int) -> Array:
	# Moments forts à venir : [{id, day_from, day_to, from_h, to_h, zone, where, title, who, msg}] (un seul passage chacun).
	var out: Array = []
	var pg: Dictionary = malo["page"]
	if str(pg["state"]) == "none" and bool(malo["met"]):
		out.append({"id": "malo_page", "day_from": maxi(day, int(malo.get("met_day", 0)) + 1), "day_to": 9999, "from_h": B.PAGE_FROM_H, "to_h": B.PAGE_TO_H,
			"zone": "gares", "where": "le parvis de la gare", "title": "La tournée de Malo", "who": "Malo",
			"msg": "Demain je fais ma tournée de fin de matinée sur le parvis de la gare. Si tu passes, on se parle."})
	var cc: Dictionary = friends["nino"]["concert"]
	if str(cc["state"]) == "none" and bool(friends["nino"]["met"]):
		out.append({"id": "concert", "day_from": maxi(day, int(friends["nino"].get("met_day", 0)) + 1), "day_to": 9999, "from_h": B.CONCERT_FROM_H, "to_h": B.CONCERT_TO_H,
			"zone": "cdg", "where": "l'esplanade Charles-de-Gaulle", "title": "Concert à Charles-de-Gaulle", "who": "Nino",
			"msg": "Demain soir, concert sur l'esplanade Charles-de-Gaulle, à partir de dix-neuf heures trente. Viens, ça va être fou !"})
	if str(yanis_chair["state"]) == "none" and rent_due_day >= day:
		out.append({"id": "chaise", "day_from": maxi(day, rent_due_day - 1), "day_to": rent_due_day, "from_h": 20.0, "to_h": 24.0,
			"zone": "", "where": "au téléphone", "title": "Appel de Yanis", "who": "Yanis",
			"msg": "Demain soir je t'appelle, j'ai un truc à te montrer. Décroche, hein."})
	return out


func events_on(day: int) -> Array:
	return upcoming_events(day).filter(func(e): return day >= int(e["day_from"]) and day <= int(e["day_to"]))


func announce_tomorrow(day: int) -> Array:
	# La veille au soir : le personnage prévient (une fois par moment fort). Retourne les événements de demain.
	var tomorrow: Array = upcoming_events(day + 1).filter(func(e): return int(e["day_from"]) == day + 1)
	for e in tomorrow:
		if not announced.has(e["id"]):
			announced[e["id"]] = day
			add_notif("annonce_%s" % e["id"], str(e["who"]), str(e["who"]), str(e["msg"]))
	return tomorrow


func add_heat(zone: String, n: int) -> int:
	# La police a vu quelque chose dans ce quartier : la chaleur monte (elle redescend chaque nuit).
	if n > 0:
		n = int(round(float(n) * heat_scale()))      # discrétion, tenue : la chaleur monte moins (ou plus) vite
	heat[zone] = clampi(int(heat.get(zone, 0)) + n, 0, 100)
	return int(heat[zone])


func heat_of(zone: String) -> int:
	return int(heat.get(zone, 0))


static func heat_label(h: int) -> String:
	return "calme" if h < 20 else ("surveillé" if h < 50 else ("chaud" if h < 80 else "brûlant"))


func first_sale_done() -> bool:
	for k in customers:
		if int(customers[k]["deliveries"]) > 0:
			return true
	return false


func _make_demands(day: int) -> void:
	demands = {}
	for k in B.CUSTOMERS:
		if not is_known(k):
			continue
		var st: Dictionary = customers[k]
		if st["left"] == "respected":
			continue
		if k == "malo":
			continue
		var c: Dictionary = B.CUSTOMERS[k]
		if int(c.get("act", 1)) > act:
			continue
		var extra := int(float(st["dep"]) / 60.0)
		# À 10 € l'unité, la progression passe par les volumes : les anciens multiplicateurs de prix par acte deviennent des quantités.
		var qm: float = float(B.ACT_QTY_MULT[clampi(act - 1, 0, 3)]) * float(B.ACT_PRICE_MULT[clampi(act - 1, 0, 3)])
		demands[k] = {"qty": int(round(float(int(c["qty"]) + extra) * qm)), "unit": V.PRICE_CLASSIC, "state": "new", "accepted_at": 0.0,
			"special": "", "deadline": 0.0, "min_quality": 0}
	_malo_demand(day)


func _malo_demand(day: int) -> void:
	var m: Dictionary = customers["malo"]
	if m["left"] == "respected":
		return
	if bool(malo["meet_pending"]) or (int(malo["stage"]) >= 1 and not bool(malo["resolved"])):
		# réparation : lot de qualité demandée, sans paiement
		if int(malo["stage"]) >= 1 and day <= int(malo["repair_due"]) and has_decision_any(["malo_promise", "malo_meet_apology", "malo_meet_explain"]):
			demands["malo"] = {"qty": B.MALO_ORDER_QTY, "unit": 0, "state": "new", "accepted_at": 0.0, "special": "malo_repair",
				"deadline": abs_time(int(malo["repair_due"]), 1439.0), "min_quality": B.MALO_REPAIR_QUALITY}
		return
	if act >= 2 and day >= B.MALO_AFFAIR_DAY and not bool(malo["order_made"]):
		malo["order_made"] = true
		malo["order_day"] = day
		demands["malo"] = {"qty": B.MALO_ORDER_QTY, "unit": V.PRICE_CLASSIC, "state": "new", "accepted_at": 0.0, "special": "malo_order",
			"deadline": abs_time(day, B.MALO_DEADLINE_HOUR * 60.0), "min_quality": B.MALO_MIN_QUALITY}
		add_notif("malo_commande_%d" % day, "Malo", "Malo",
			"Grosse commande de weed aujourd'hui : %d unités, qualité %d ou plus, livrées avant %d h. Je note l'heure." % [B.MALO_ORDER_QTY, B.MALO_MIN_QUALITY, B.MALO_DEADLINE_HOUR])
		_friend_requests(day)
		return
	var regular: bool = day >= B.MALO_FIRST_DAY and (day - B.MALO_FIRST_DAY) % B.MALO_PERIOD == 0
	if regular and (not bool(malo["order_made"]) or bool(malo["resolved"])):
		var c: Dictionary = B.CUSTOMERS["malo"]
		demands["malo"] = {"qty": int(c["qty"]), "unit": V.PRICE_CLASSIC, "state": "new", "accepted_at": 0.0, "special": "",
			"deadline": 0.0, "min_quality": 0}
		if int(m["deliveries"]) == 0:
			add_notif("malo_premier", "Malo", "Malo",
				"Bonjour. On m'a donné ton numéro. Parvis de la gare, %d unités de weed, au prix habituel. Je note tout, ne le prends pas mal." % [c["qty"]])


func has_decision_any(ids: Array) -> bool:
	for i in ids:
		if has_decision(i):
			return true
	return false


func _friend_requests(day: int) -> void:
	# le jour de la grosse commande, Inès et Nino sollicitent aussi le joueur (engagements multiples)
	add_notif("ines_rdv_%d" % day, "Inès", "Inès",
		"Tu peux passer me voir à République avant 18 h ? C'est important pour moi. Je compte sur toi.",
		[{"label": "Je passe", "do": "ines_rdv_yes"}, {"label": "Pas aujourd'hui", "do": "ines_rdv_no"}])
	add_notif("nino_rdv_%d" % day, "Nino", "Nino",
		"Frère, viens à Sainte-Anne ce soir, j'ai un plan. Tu viens ? Dis oui, on verra après !",
		[{"label": "Oui, j'arrive", "do": "nino_rdv_yes"}, {"label": "Non", "do": "nino_rdv_no"}])


func accept(k: String, now: float = 0.0) -> bool:
	if not demands.has(k) or demands[k]["state"] != "new":
		return false
	demands[k]["state"] = "accepted"
	demands[k]["accepted_at"] = now
	return true


func cancel(k: String) -> bool:
	# Annule une demande acceptée (on peut en accepter une autre ou la reprendre).
	if not demands.has(k) or demands[k]["state"] != "accepted":
		return false
	demands[k]["state"] = "new"
	demands[k]["accepted_at"] = 0.0
	return true


func accepted_key() -> String:
	for k in demands:
		if demands[k]["state"] == "accepted":
			return k
	return ""


func demand_total(k: String) -> int:
	return int(demands[k]["qty"]) * int(demands[k]["unit"])


static func _stars_word(n: int) -> String:
	return ["", "Une étoile.", "Deux étoiles.", "Trois étoiles.", "Quatre étoiles.", "Cinq étoiles."][clampi(n, 1, 5)]


func _review(id: String, ev: Array, stars: int, wait: int, q: int, ings: Array) -> String:
	var parts: Array = []
	var vn := V.name_of(ings)
	match id:
		"malo":
			parts.append(_stars_word(stars))
			parts.append("Le produit, rien à dire." if not ev.has("bad_lot") else "Le produit est en dessous de ce qui était annoncé (qualité %d)." % q)
			if ev.has("wait"):
				parts.append("Par contre j'ai attendu %d minutes sous la flotte." % wait)
			if ev.has("liked"):
				parts.append("La variante est notée en bien.")
			if ev.has("absurd_bad") or ev.has("disliked"):
				parts.append("Effet absurde. Hors barème.")
			if ev.has("promise"):
				parts.append("Promesse tenue. C'est noté.")
		"laverie":
			parts.append("Merci {frérot|ma belle}, belle weed !" if stars >= 3 else "Bof, ta beuh aujourd'hui.")
			if ev.has("bad_lot"):
				parts.append("Un peu faible, non ?")
			if ev.has("wait"):
				parts.append("J'ai poireauté devant la laverie.")
			if ev.has("liked"):
				parts.append("%s : celle-là, j'adore." % vn)
			elif ev.has("absurd"):
				parts.append("Ton truc absurde me fait rire.")
		_:
			parts.append("…")
			if ev.has("bad_lot"):
				parts.append("Insuffisant.")
			if ev.has("wait"):
				parts.append("Trop long.")
			if ev.has("disliked") or ev.has("absurd_bad"):
				parts.append("Pas ça. Je n'aime pas les effets.")
			if ev.has("liked"):
				parts.append("Celle-ci, oui.")
			if stars >= 4:
				parts.append("Correct.")
	return " ".join(parts)


func lot_for_quote() -> Dictionary:
	# Le lot qui partirait en premier : le lot prioritaire, sinon le plus ancien.
	for l in lots:
		if int(l["id"]) == selected_lot:
			return l
	return lots[0] if not lots.is_empty() else {}


func quote_unit() -> int:
	var l := lot_for_quote()
	return V.unit_price(l["ings"]) if not l.is_empty() else V.PRICE_CLASSIC


func refresh_quotes() -> void:
	# Le prix annoncé d'une commande est celui du lot qui partirait : il est donc toujours le prix réellement encaissé.
	var q := quote_unit()
	for k in demands:
		if int(demands[k]["unit"]) > 0:
			demands[k]["unit"] = q


func complete(k: String, now: float, day: int, prefer_lot := -1) -> Dictionary:
	# Livraison. Retourne {} si la demande n'est pas acceptée (verrou anti-doublon), sinon le détail.
	if not demands.has(k) or demands[k]["state"] != "accepted":
		return {}
	var dm: Dictionary = demands[k]
	var parts := take(int(dm["qty"]), prefer_lot if prefer_lot >= 0 else selected_lot)
	if parts.is_empty():
		return {}
	dm["state"] = "done"
	var cfg: Dictionary = B.CUSTOMERS[k]
	var st: Dictionary = customers[k]
	var primary: Dictionary = parts[0]
	var ings: Array = primary["ings"]
	var q: int = int(primary["quality"])
	var wait := int(round(now - float(dm["accepted_at"])))
	var ev: Array = []
	var d := (float(q) - float(cfg["quality_min"])) / 3.0
	if q < int(cfg["quality_min"]):
		ev.append("bad_lot")
	var liked := false
	var disliked := false
	for i in ings:
		if cfg["likes"].has(i):
			liked = true
		if cfg["dislikes"].has(i):
			disliked = true
	if liked:
		d += 12.0
		ev.append("liked")
	if disliked:
		d -= 15.0
		ev.append("disliked")
	if not ings.is_empty():
		if cfg["fan"]:
			d += 6.0
			ev.append("absurd")
		elif cfg["hater"] and not liked:
			d -= 8.0
			ev.append("absurd_bad")
	var over := wait - int(cfg["patience"])
	if over > 0:
		d -= minf(25.0, float(over) / 3.0)
		ev.append("wait")
	elif wait <= int(cfg["patience"]) / 2:
		d += 3.0
		ev.append("fast")
	var kept := false
	if k == "malo" and dm["special"] == "malo_repair" and keep_promise("malo_repair"):
		kept = true
	if kept:
		d += 10.0
		ev.append("promise")
	st["sat"] = clampf(float(st["sat"]) + d, 0.0, 100.0)
	var dt := 3.0
	if ev.has("bad_lot") or ev.has("wait"):
		dt = -4.0
	if kept:
		dt += 8.0
	st["trust"] = clampf(float(st["trust"]) + dt, 0.0, 100.0)
	st["dep"] = clampf(float(st["dep"]) + float(B.DEPENDENCE_PER_DELIVERY) + (4.0 if ev.has("absurd") or liked else 0.0), 0.0, 100.0)
	st["deliveries"] = int(st["deliveries"]) + 1
	st["last_day"] = day
	var stars := clampi(int(round((60.0 + d * 2.0 + (float(st["sat"]) - 50.0) * 0.6) / 20.0)), 1, 5)
	var text := _review(k, ev, stars, wait, q, ings)
	st["reviews"].append({"stars": stars, "text": text, "day": day})
	if st["reviews"].size() > 5:
		st["reviews"].pop_front()
	var gain := 0
	if int(dm["unit"]) > 0:          # unit == 0 : réparation de Malo, aucun paiement
		for p in parts:
			gain += V.unit_price(p["ings"], int(p["quality"])) * int(p["qty"])
	money += gain
	earned_today += gain
	if gain > 0:
		day_stats["sales"] = int(day_stats.get("sales", 0)) + 1
	var res := {"ok": true, "gain": gain, "stars": stars, "review": text, "events": ev, "quality": q, "ings": ings,
		"lot_name": V.name_of(ings), "wait": wait, "malo": "", "ask": false}
	if k == "malo":
		res["malo"] = _malo_delivery(dm, parts, gain, now, day, q, wait)
	# habitué qui demande qu'on le laisse tranquille : revient souvent mais insatisfait
	if st["left"] == "none" and float(st["dep"]) >= float(B.LEFT_ALONE_DEP) and float(st["sat"]) < float(B.LEFT_ALONE_SAT) and k != "malo":
		st["left"] = "asked"
		res["ask"] = true
		var who: String = cfg["name"]
		add_notif("alone_%s" % k, who, who,
			"Écoute… je reviens souvent, je sais. Mais ça ne me fait plus du bien, et franchement ton produit me déçoit. Laisse-moi tranquille, s'il te plaît.",
			[{"label": "Je respecte ça", "do": "alone_respect:" + k}, {"label": "Je continue quand même", "do": "alone_ignore:" + k}])
	return res


func malo_meet(day: int) -> void:
	# première rencontre avec Malo : on note le jour (la page du carnet s'envole un des jours suivants)
	if not bool(malo["met"]) or int(malo.get("met_day", 0)) == 0:
		malo["met_day"] = day
	malo["met"] = true


func _malo_delivery(dm: Dictionary, parts: Array, gain: int, now: float, day: int, q: int, wait: int) -> String:
	malo_meet(day)
	if dm["special"] == "malo_order":
		malo["paid"] = gain
		var late := now > float(dm["deadline"])
		var weak := q < B.MALO_MIN_QUALITY
		if late or weak:
			var why := "livrée avec %d minutes de retard" % int(now - float(dm["deadline"])) if late else "de qualité %d sur 100" % q
			if late and weak:
				why += ", et de qualité %d sur 100" % q
			_malo_disappointed(day, "Commande de %d unités %s." % [B.MALO_ORDER_QTY, why], 45)
			return "disappointed"
		malo["order_made"] = true
		malo["resolved"] = true
		decide("malo_order_ok", day, "Commande de Malo livrée à l'heure, au niveau demandé.")
		return "ok"
	if dm["special"] == "malo_repair":
		if q >= B.MALO_REPAIR_QUALITY:
			_malo_resolve(day, "Réparation faite : lot de qualité %d remis à Malo." % q)
			return "repaired"
		malo["conflict"] = mini(100, int(malo["conflict"]) + 15)
		malo["history"].append({"day": day, "text": "Le lot de remplacement était encore trop faible (%d)." % q})
		return "again"
	return ""


func _malo_disappointed(day: int, what: String, add: int) -> void:
	malo["stage"] = 1
	malo["conflict"] = mini(100, int(malo["conflict"]) + add)
	malo["repair_due"] = day + B.MALO_REPAIR_DAYS
	malo["resolved"] = false
	malo["history"].append({"day": day, "text": what})
	decide("malo_disappointed", day, what)
	add_notif("malo_plainte_%d" % day, "Malo", "Malo",
		"J'ai tout noté. %s Je demande une réparation précise : %d unités de qualité %d ou plus, remises avant la fin du jour %d. Sinon, remboursement." % [what, B.MALO_ORDER_QTY, B.MALO_REPAIR_QUALITY, int(malo["repair_due"])],
		[{"label": "Te rembourser", "do": "malo_refund"}, {"label": "Passer te voir", "do": "malo_meet"},
			{"label": "Je te le ramène", "do": "malo_promise"}, {"label": "Laisse tomber", "do": "malo_ignore"}])


func _malo_resolve(day: int, text: String) -> void:
	malo["history"].append({"day": day, "text": text})
	malo["conflict"] = maxi(0, int(malo["conflict"]) - 35)
	malo["meet_pending"] = false
	for p in promises:
		if p["id"] == "malo_repair" and p["status"] == "open":
			p["status"] = "cancelled"
	if int(malo["conflict"]) <= B.MALO_CONFLICT_RESOLVED:
		malo["resolved"] = true
		malo["stage"] = 0
		decide("malo_resolved", day, "Le conflit avec Malo est réglé.")


func malo_choice(action: String, day: int) -> Dictionary:
	# Réponse à la plainte de Malo. Retourne {ok, text}.
	match action:
		"malo_refund":
			var amount := int(malo["paid"])
			var factor := 1.5 if int(malo["stage"]) >= 2 else 1.0
			amount = int(round(float(amount) * factor))
			if money < amount:
				return {"ok": false, "text": "Il te faut %s pour le rembourser." % fmt(amount)}
			money -= amount
			decide("malo_refund", day, "Remboursement de %s à Malo." % fmt(amount))
			_malo_resolve(day, "Tu l'as remboursé de %s." % fmt(amount))
			malo["conflict"] = maxi(0, int(malo["conflict"]) - 10)
			return {"ok": true, "text": "Tu rembourses %s à Malo. « Noté. »" % fmt(amount)}
		"malo_meet":
			malo["meet_pending"] = true
			decide("malo_meet_planned", day, "Tu as proposé à Malo de le revoir.")
			add_notif("malo_rdv_%d" % day, "Malo", "Malo", "Parvis de la gare. Je serai là. Apporte ton carnet de comptes, moi j'apporte le mien.")
			return {"ok": true, "text": "Tu proposes de passer le voir au parvis de la gare."}
		"malo_promise":
			add_promise("malo_repair", "malo", int(malo["repair_due"]), "Rapporter 4 unités de qualité 80 à Malo")
			malo["conflict"] = maxi(0, int(malo["conflict"]) - 10)
			decide("malo_promise", day, "Promesse faite à Malo : un lot de qualité %d avant le jour %d." % [B.MALO_REPAIR_QUALITY, int(malo["repair_due"])])
			return {"ok": true, "text": "Tu promets à Malo un lot de qualité %d avant le jour %d." % [B.MALO_REPAIR_QUALITY, int(malo["repair_due"])]}
		"malo_ignore":
			malo["conflict"] = mini(100, int(malo["conflict"]) + 10)
			decide("malo_ignored", day, "Tu as laissé tomber la plainte de Malo.")
			return {"ok": true, "text": "Tu laisses tomber."}
	return {"ok": false, "text": ""}


func malo_meeting(option: String, day: int) -> Dictionary:
	# Rencontre au parvis : excuses, explication, ou moquerie devant les passants.
	malo["meet_pending"] = false
	match option:
		"apology":
			malo["conflict"] = maxi(0, int(malo["conflict"]) - 25)
			decide("malo_meet_apology", day, "Tu t'es excusé auprès de Malo en face.")
			malo["history"].append({"day": day, "text": "Tu t'es excusé en face, au parvis de la gare."})
			customers["malo"]["trust"] = minf(100.0, float(customers["malo"]["trust"]) + 12.0)
			if int(malo["conflict"]) <= B.MALO_CONFLICT_RESOLVED:
				malo["resolved"] = true
				malo["stage"] = 0
				decide("malo_resolved", day, "Le conflit avec Malo est réglé.")
			return {"ok": true, "text": "« D'accord. Je note ça. »"}
		"explain":
			malo["conflict"] = maxi(0, int(malo["conflict"]) - 10)
			decide("malo_meet_explain", day, "Tu as expliqué ta journée chargée à Malo.")
			malo["history"].append({"day": day, "text": "Tu lui as expliqué que tu étais {débordé|débordée}."})
			return {"ok": true, "text": "« Débordé n'est pas une excuse, mais je comprends. »"}
		"mock":
			malo["conflict"] = mini(100, int(malo["conflict"]) + 35)
			customers["malo"]["trust"] = maxf(0.0, float(customers["malo"]["trust"]) - 30.0)
			decide("malo_mock", day, "Tu t'es moqué de Malo et de son carnet devant tout le monde.")
			malo["history"].append({"day": day, "text": "Tu t'es moqué de lui devant les passants. Il a rangé son carnet sans un mot."})
			malo["stage"] = maxi(int(malo["stage"]), 1)
			malo["resolved"] = false
			return {"ok": true, "text": "« … »"}
	return {"ok": false, "text": ""}


func malo_grave() -> bool:
	return int(malo["conflict"]) >= B.MALO_CONFLICT_GRAVE and not bool(malo["resolved"])


func malo_story() -> String:
	var out: Array = []
	for h in malo["history"]:
		out.append("Jour %d : %s" % [h["day"], h["text"]])
	return "\n".join(out)


func _malo_tick(day: int) -> void:
	# L'affaire revient : la plainte non réglée monte d'un cran.
	var st: int = int(malo["stage"])
	if st < 1 or bool(malo["resolved"]):
		return
	if st == 1 and day > int(malo["repair_due"]):
		var promised := promise_open("malo_repair")
		if promised:
			for p in promises:
				if p["id"] == "malo_repair" and p["status"] == "open":
					p["status"] = "broken"
			decide("malo_promise_broken", day, "Tu as promis un lot à Malo et tu as oublié.")
		malo["stage"] = 2
		malo["conflict"] = mini(100, int(malo["conflict"]) + (25 if promised else 20))
		malo["repair_due"] = day + B.MALO_REPAIR_DAYS
		malo["history"].append({"day": day, "text": "Plus de nouvelles : sa deuxième relance est un ultimatum."})
		add_notif("malo_ultimatum_%d" % day, "Malo", "Malo",
			"Deuxième relance, je note la date : jour %d. Réparation ou remboursement majoré de moitié. Je ne le répéterai pas." % day,
			[{"label": "Te rembourser (+50 %)", "do": "malo_refund"}, {"label": "Passer te voir", "do": "malo_meet"},
				{"label": "Je te le ramène", "do": "malo_promise"}, {"label": "Laisse tomber", "do": "malo_ignore"}])
	elif st == 2 and day > int(malo["repair_due"]):
		malo["stage"] = 3
		malo["conflict"] = mini(100, int(malo["conflict"]) + 15)
		malo["history"].append({"day": day, "text": "Il ne note plus : il menace."})
		add_notif("malo_menace_%d" % day, "Malo", "Malo", "Je sais où tu habites. Je sais quand tu sors. On se reparle.")


# ---------- jours ----------

func new_day(day: int) -> Array:
	var ev := settle(day)
	opening["loic"] = true            # volets jamais ouverts le jour 1 : les commandes reprennent normalement
	_production_day(day, ev)
	for fid in ["ines", "nino"]:
		if act >= 2 and bool(friends[fid]["met"]) and not grow["couriers"].has(fid) and notif("livreur_%s" % fid).is_empty():
			var nm: String = B.COURIERS[fid]["name"]
			add_notif("livreur_%s" % fid, nm, nm, ("Je peux livrer tes commandes, si tu veux. Je prends %d %%, et je ne fais pas de bêtises." if fid == "ines" else "Yo ! Je livre pour toi ? Je prends %d %%, je suis rapide. Enfin… presque toujours.") % int(round(float(B.COURIERS[fid]["rate"]) * 100.0)),
				[{"label": "D'accord, livre pour moi", "do": "hire:%s" % fid}, {"label": "Pas maintenant", "do": "close"}])
	for z in heat.keys():
		heat[z] = maxi(0, int(heat[z]) - B.HEAT_DECAY - (5 if has_gear("rideaux_epais") else 0))
		if int(heat[z]) == 0:
			heat.erase(z)
	if heat.is_empty():
		skill_xp("discretion")                    # une nuit sans que la police te regarde : tu apprends à te faire oublier
	if act < 2 and act2_ready():
		act = 2
		ev.append("Acte 2 : « Tout le monde se connaît ».")
		add_notif("acte2_ines", "Inès", "Inès", "Salut, c'est Inès. On m'a dit que tu faisais le tour de République. Passe me dire bonjour sur les quais.")
		add_notif("acte2_nino", "Nino", "Nino", "Yo ! Nino, Sainte-Anne. Je connais tout le monde ici. Viens boire un truc, je gère !")
	if act == 2 and act3_ready():
		act = 3
		ev.append("Acte 3 : « Ça commence à faire du bruit ».")
		add_notif("acte3_loic", "Loïc", "Loïc", "Dis donc, on parle beaucoup de toi dans le quartier. Fais attention. Si tu as du budget, une voiture et un téléphone plus discret, ça aide.")
	_police_day(day, ev)
	_departure_day(day, ev)
	_living_day(day, ev)
	_dylan_day(day, ev)
	# dépendance qui retombe sans livraison, rancune, faveurs
	for k in customers:
		var st: Dictionary = customers[k]
		if int(st["deliveries"]) > 0 and day - int(st["last_day"]) > B.DEPENDENCE_DECAY_AFTER:
			st["dep"] = maxf(0.0, float(st["dep"]) - 2.0)
		if st["left"] == "respected" and int(st["favour_day"]) > 0 and day >= int(st["favour_day"]):
			st["favour_day"] = 0
			var nm: String = B.CUSTOMERS[k]["name"]
			add_notif("faveur_%s" % k, nm, nm, "Hé. Je n'ai pas oublié que tu as respecté ma demande. Merci. Je t'ai laissé de quoi cultiver (un sachet de graines de Blue Dream devant ta porte).")
			ingredients["mouette"] = int(ingredients.get("mouette", 0)) + 1
			ev.append("%s te remercie d'avoir respecté sa demande." % nm)
		if st["left"] == "ignored" and int(st["grudge_day"]) > 0 and day >= int(st["grudge_day"]):
			st["grudge_day"] = 0
			st["trust"] = maxf(0.0, float(st["trust"]) - 10.0)
			var nm2: String = B.CUSTOMERS[k]["name"]
			add_notif("rancune_%s" % k, nm2, nm2, "J'ai dit non et tu as continué. Je m'en souviendrai.")
	_malo_tick(day)
	_referrals_day(day, ev)
	_expire_promises(day, ev)
	_nourrices_day(day, ev)
	_make_demands(day)
	earned_today = 0
	start_day_stats()
	visited_today = []
	build_daily(day)
	missions_new_day(day)
	return ev


# ---------- Dylan, l'antagoniste du quartier ----------

func _dylan_day(day: int, ev: Array) -> void:
	# Le jour 3, Dylan donne suite à la dette du premier soir. Ce que tu as répondu ne s'efface pas.
	if day != 3:
		return
	match str(opening.get("dette", "")):
		"pay":
			add_notif("dylan_suite", "Dylan", "Dylan", "On est quittes pour la dette. Pas pour le reste : j'aurai bientôt du travail pour quelqu'un qui sait se taire. Reste joignable.")
		"weed":
			add_notif("dylan_suite", "Dylan", "Dylan", "Ta marchandise a plu. J'en veux régulièrement, et je passerai la chercher. Ne vends pas à n'importe qui : je n'aime pas la concurrence.")
		"refuse":
			add_notif("dylan_suite", "Dylan", "Dylan", "La vitre, c'était gratuit. Maintenant c'est 150 €, avec les intérêts. Je serai devant ta porte demain, à la même heure qu'hier.",
				[{"label": "Je paie 150 €", "do": "impr:pay:dette:150"}, {"label": "Toujours non", "do": "impr:refuse:racket:150"}])
		_:
			return
	ev.append("Un message de Dylan t'attend.")


# ---------- vie courante et coups durs (après le premier loyer) ----------

func living_cost(day: int) -> int:
	# Courses, métro, charges : une fois par semaine, un peu plus à mesure que la vie s'installe. Jamais assez pour
	# faire passer sous le découvert à elle seule : ce qui ne peut pas être payé est reporté, sans fin de partie.
	var mult: float = [1.0, 1.0, 1.5, 2.2][clampi(act - 1, 0, 3)]
	return int(round(float(B.LIVING_COST) * mult / 5.0)) * 5


func _living_day(day: int, ev: Array) -> void:
	if day <= B.RENT_FIRST_DAY:
		return
	if (day - B.RENT_FIRST_DAY) % B.LIVING_PERIOD == 0:
		var cost := mini(living_cost(day), maxi(0, int(floor(float(money_c) / 100.0)) - int(B.LIVING_FLOOR)))
		if cost > 0:
			money -= cost
			ev.append("Vie courante : −%s (courses, métro, charges)." % fmt(cost))
	if day >= B.IMPREVU_FIRST_DAY and (day - B.IMPREVU_FIRST_DAY) % B.IMPREVU_PERIOD == 0:
		var keys: Array = B.IMPREVUS.keys()
		var key: String = keys[((day - B.IMPREVU_FIRST_DAY) / B.IMPREVU_PERIOD) % keys.size()]
		var d: Dictionary = B.IMPREVUS[key]
		var mult: float = [1.0, 1.0, 1.5, 2.2][clampi(act - 1, 0, 3)]
		var amount := int(round(float(d["amount"]) * mult / 5.0)) * 5
		add_notif("imprevu_%d" % day, str(d["from"]), str(d["title"]), str(d["text"]).replace("{amount}", fmt(amount)),
			[{"label": "Payer %s" % fmt(amount), "do": "impr:pay:%s:%d" % [key, amount]}, {"label": str(d["refuse"]), "do": "impr:refuse:%s:%d" % [key, amount]}])
		ev.append("%s : %s" % [str(d["title"]), str(d["from"])])


# ---------- missions de découverte ----------

func mission_offer(id: String, day: int) -> bool:
	if missions.has(id) or not M.DEFS.has(id):
		return false
	missions[id] = {"state": "active", "step": 0, "day": day, "done_day": 0}
	add_notif("mission_" + id, M.DEFS[id]["from"], M.title_of(id), M.DEFS[id]["offer"])
	return true


func missions_new_day(day: int) -> String:
	# Propose la mission suivante quand la précédente est terminée depuis au moins un jour. Une seule par jour.
	for i in range(1, M.ORDER.size()):
		var id: String = M.ORDER[i]
		if missions.has(id):
			continue
		var prev: Dictionary = missions.get(M.ORDER[i - 1], {})
		if not prev.is_empty() and prev["state"] == "done" and day > int(prev["done_day"]):
			mission_offer(id, day)
			return id
		return ""
	return ""


func mission_active() -> String:
	for id in M.ORDER:
		if missions.has(id) and missions[id]["state"] == "active":
			return id
	return ""


func mission_step(id: String) -> Dictionary:
	if not missions.has(id) or missions[id]["state"] != "active":
		return {}
	var steps := M.steps_of(id)
	var i := int(missions[id]["step"])
	return steps[i] if i < steps.size() else {}


func mission_at(spot: String) -> String:
	# mission dont l'étape en cours se valide à ce point d'interaction
	var id := mission_active()
	if id != "" and str(mission_step(id).get("spot", "")) == spot:
		return id
	return ""


func mission_advance(id: String, day: int) -> bool:
	# Passe à l'étape suivante ; retourne true si la mission vient d'être terminée. Jamais deux fois la même étape.
	if not missions.has(id) or missions[id]["state"] != "active":
		return false
	missions[id]["step"] = int(missions[id]["step"]) + 1
	if int(missions[id]["step"]) >= M.steps_of(id).size():
		missions[id]["state"] = "done"
		missions[id]["done_day"] = day
		return true
	return false


# ---------- contrats de quartier : plus c'est dangereux, plus ça paie ----------

static func _contract_defaults() -> Dictionary:
	return {"offers": [], "active": {}, "done": 0, "failed": 0, "seq": 0, "earned": 0, "last": {}}


func contract_pick(day: int) -> String:
	# Retire les offres expirées, puis choisit le contrat à proposer ce jour (« » si rien) :
	# aucun si un contrat est en cours ou si assez d'offres attendent ; le moins récemment proposé d'abord,
	# à égalité le plus dangereux (le quartier ouvre ses portes à mesure que l'histoire avance).
	var keep: Array = []
	for o in contracts["offers"]:
		if day - int(o["day"]) < K.OFFER_DAYS:
			keep.append(o)
		else:
			answer_notif(str(o["nid"]))
	contracts["offers"] = keep
	if not contracts["active"].is_empty() or keep.size() >= K.MAX_OFFERS:
		return ""
	var best := ""
	var best_last := 0
	var action: Array = []
	for id in K.ORDER:
		var d: Dictionary = K.DEFS[id]
		if act < int(d["act"]) or day < int(d["min_day"]) or _contract_offered(id):
			continue
		if bool(d.get("once", false)) and contracts["last"].has(id) and (id != "appart" or bool(grow["appart"])) and (id != "recrue" or grow["couriers"].has("kev")):
			continue                                 # contrat unique, déjà obtenu
		var last := int(contracts["last"].get(id, -100))
		if day - last < 3:
			continue
		if best == "" or last < best_last or (last == best_last and K.danger_of(id) > K.danger_of(best)):
			best = id
			best_last = last
		if K.danger_of(id) >= 1:
			action.append(id)
	# un contrat d'action (risque, poursuite, mission compliquée) revient au moins tous les 2 à 3 jours
	if day - int(contracts.get("last_action", 0)) >= 2 and not action.is_empty() and K.danger_of(best) < 1:
		best = action[0]
		for id in action:
			if int(contracts["last"].get(id, -100)) < int(contracts["last"].get(best, -100)):
				best = id
	if best != "" and K.danger_of(best) >= 1:
		contracts["last_action"] = day
	return best


func _contract_offered(id: String) -> bool:
	for o in contracts["offers"]:
		if o["id"] == id:
			return true
	return false


func contract_offer(id: String, day: int, targets: Array, names: Array, zones: Array) -> String:
	contracts["seq"] = int(contracts["seq"]) + 1
	var oid := int(contracts["seq"])
	var pay := K.roll_pay(id, day * 97 + oid)
	var nid := "contrat_%d" % oid
	contracts["offers"].append({"oid": oid, "id": id, "day": day, "pay": pay, "targets": targets.duplicate(), "names": names.duplicate(), "zones": zones.duplicate(), "nid": nid})
	contracts["last"][id] = day
	var d: Dictionary = K.DEFS[id]
	add_notif(nid, str(d["from"]), K.title_of(id), K.fill(str(d["offer"]), names, zones, pay, id) + "\n" + K.danger_text(id),
		[{"label": "J'accepte", "do": "contract:accept:%d" % oid}, {"label": "Pas pour moi", "do": "contract:decline:%d" % oid}])
	return nid


func contract_accept(oid: int, day: int) -> bool:
	if not contracts["active"].is_empty():
		return false
	for o in contracts["offers"]:
		if int(o["oid"]) == oid:
			var a: Dictionary = o.duplicate(true)
			a["step"] = 0
			a["phase"] = "go"
			a["accepted_day"] = day
			contracts["active"] = a
			contracts["offers"].erase(o)
			return true
	return false


func contract_decline(oid: int) -> void:
	for o in contracts["offers"]:
		if int(o["oid"]) == oid:
			contracts["offers"].erase(o)
			return


func contract_id() -> String:
	return str(contracts["active"].get("id", ""))


func contract_step() -> Dictionary:
	# Étape en cours du contrat actif, avec sa cible tirée à l'offre et son texte rempli.
	var a: Dictionary = contracts["active"]
	if a.is_empty():
		return {}
	var steps := K.steps_of(str(a["id"]))
	var i := int(a["step"])
	if i >= steps.size():
		return {}
	var st: Dictionary = steps[i].duplicate()
	st["target"] = str(a["targets"][i]) if i < a["targets"].size() else ""
	st["text"] = K.fill(str(st["text"]), a["names"], a["zones"], int(a["pay"]), str(a["id"]))
	return st


func contract_hot() -> bool:
	# Ce que tu portes (colis, butin) ou ce que tu viens de faire attire la police.
	var a: Dictionary = contracts["active"]
	if a.is_empty():
		return false
	if str(a["phase"]) in ["hold", "escape"]:
		return true
	var d: Dictionary = K.DEFS.get(str(a["id"]), {})
	return d.has("hot_from") and int(a["step"]) >= int(d["hot_from"])


func contract_advance() -> int:
	# Étape validée. Retourne la paie si le contrat vient d'être terminé, sinon -1.
	var a: Dictionary = contracts["active"]
	if a.is_empty():
		return -1
	a["step"] = int(a["step"]) + 1
	if int(a["step"]) < K.steps_of(str(a["id"])).size():
		return -1
	return contract_complete()


func contract_complete() -> int:
	var a: Dictionary = contracts["active"]
	var pay := int(a["pay"])
	money += pay
	match str(a["id"]):
		"appart":
			unlock_appart(int(a.get("accepted_day", 1)))
		"recrue":
			hire_courier("kev", int(a.get("accepted_day", 1)))
	contracts["done"] = int(contracts["done"]) + 1
	contracts["earned"] = int(contracts["earned"]) + pay
	contracts["active"] = {}
	return pay


func contract_fail() -> void:
	if contracts["active"].is_empty():
		return
	contracts["failed"] = int(contracts["failed"]) + 1
	contracts["active"] = {}


func _expire_promises(day: int, ev: Array) -> void:
	for p in promises:
		if p["status"] == "open" and day > int(p["due_day"]) and p["id"] != "malo_repair":
			p["status"] = "broken"
			if p["who"] == "ines":
				friends["ines"]["trust"] = maxi(0, int(friends["ines"]["trust"]) - 2)
				friends["ines"]["locked_until"] = day + 3
				ev.append("Tu as oublié ta promesse envers Inès.")
				add_notif("ines_deception_%d" % day, "Inès", "Inès", "Je t'ai attendu. C'est pas grave… mais je ne peux pas t'aider cette semaine.")
				decide("ines_promise_broken", day, "Promesse oubliée envers Inès.")
			elif p["who"] == "yanis":
				yanis_friendship = maxi(0, yanis_friendship - 2)
				ev.append("Tu n'as pas rappelé Yanis comme promis.")
				add_notif("yanis_promesse_%d" % day, "Yanis", "Yanis", "Tu devais m'appeler. T'inquiète, je me débrouille. Mais ça m'a manqué.")
				decide("yanis_promise_broken", day, "Appel à Yanis oublié.")


func left_alone_choice(k: String, respect: bool, day: int) -> void:
	var st: Dictionary = customers[k]
	var nm: String = B.CUSTOMERS[k]["name"]
	if respect:
		st["left"] = "respected"
		st["trust"] = minf(100.0, float(st["trust"]) + 15.0)
		st["favour_day"] = day + B.FAVOUR_DELAY
		decide("alone_respected_" + k, day, "Tu as respecté la demande de %s de le laisser tranquille." % nm)
		demands.erase(k)
	else:
		st["left"] = "ignored"
		st["trust"] = maxf(0.0, float(st["trust"]) - 20.0)
		st["sat"] = maxf(0.0, float(st["sat"]) - 10.0)
		st["dep"] = minf(100.0, float(st["dep"]) + 5.0)
		st["grudge_day"] = day + 6
		decide("alone_ignored_" + k, day, "Tu as ignoré la demande de %s de le laisser tranquille." % nm)


# ---------- culture ----------

func pot_ready(now: float) -> bool:
	if pot["state"] == "ready":
		return true
	return pot["state"] == "growing" and now >= float(pot["ready_at"])


func harvest(now: float) -> Dictionary:
	if not pot_ready(now):
		return {}
	var out := {"qty": int(pot["yield"]), "ings": pot["ingredients"].duplicate(), "quality": V.quality(pot["ingredients"], int(pot["care"])), "care": int(pot["care"])}
	pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	return out


func plant_cost(ings: Array) -> int:
	var c: int = B.REPLANT_COST
	return c


func seed_count(id: String) -> int:
	return classic_seeds if id == V.CLASSIC_ID else int(ingredients.get(id, 0))


func has_any_seed() -> bool:
	if classic_seeds > 0:
		return true
	for i in ingredients:
		if int(ingredients[i]) > 0:
			return true
	return false


func buy_seed(id: String) -> bool:
	# Achat d'une graine : le prix d'achat (V.seed_price) n'a rien à voir avec le prix de vente de la récolte.
	var cost := V.seed_price(id)
	if cost <= 0 or not can_pay(cost):
		return false
	money -= cost
	if id == V.CLASSIC_ID:
		classic_seeds += 1
	else:
		ingredients[id] = int(ingredients.get(id, 0)) + 1
	return true


func plant(now: float, ings: Array = []) -> bool:
	# Une seule graine par variété plantée (deux pour un croisement), consommée seulement si la plantation réussit.
	if pot["state"] != "empty":
		return false
	if ings.is_empty():
		if classic_seeds < 1:
			return false
	else:
		var need := {}
		for i in ings:
			need[i] = int(need.get(i, 0)) + 1
		for i in need:
			if int(ingredients.get(i, 0)) < int(need[i]):
				return false
	if not can_pay(B.REPLANT_COST):
		return false
	money -= B.REPLANT_COST
	if ings.is_empty():
		classic_seeds -= 1
	for i in ings:
		ingredients[i] = int(ingredients[i]) - 1
	pot = {"state": "growing", "yield": B.HARVEST_YIELD, "ready_at": now + B.GROW_MINUTES, "ingredients": ings.duplicate(), "care": 0, "care_day": 0}
	return true


func water(day: int) -> bool:
	if pot["state"] != "growing" or int(pot["care_day"]) == day or int(pot["care"]) >= V.MAX_CARE:
		return false
	pot["care"] = int(pot["care"]) + 1
	pot["care_day"] = day
	return true


func buy_ingredient(id: String) -> bool:
	if not V.INGREDIENTS.has(id):
		return false
	var cost: int = V.INGREDIENTS[id]["cost"]
	if not can_pay(cost):
		return false
	money -= cost
	ingredients[id] = int(ingredients.get(id, 0)) + 1
	return true


func add_fx(ing: String, until: float) -> void:
	fx[ing] = until


func fx_active(ing: String, now: float) -> bool:
	return fx.has(ing) and now < float(fx[ing])


# ---------- nourrices ----------

func nourrice_stock(site: String) -> int:
	var n := 0
	for l in nourrices[site]["stock"]:
		n += int(l["qty"])
	return n


func nourrice_available() -> bool:
	return act >= 2


func nourrice_hire(site: String, day: int) -> bool:
	var n: Dictionary = nourrices[site]
	var cfg: Dictionary = B.NOURRICES[site]
	if not nourrice_available() or n["hired"] or not can_pay(int(cfg["setup"])):
		return false
	money -= int(cfg["setup"])
	n["hired"] = true
	n["next_pay"] = day + B.NOURRICE_DAYS
	n["suspended"] = false
	decide("nourrice_" + site, day, "Tu as engagé %s (%s) comme nourrice." % [cfg["keeper"], cfg["name"]])
	return true


func nourrice_deposit(site: String, qty: int, day: int) -> int:
	var n: Dictionary = nourrices[site]
	if not n["hired"] or n["suspended"]:
		return 0
	var room: int = int(B.NOURRICES[site]["capacity"]) - nourrice_stock(site)
	var q := mini(mini(qty, room), total_qty())
	if q <= 0:
		return 0
	var parts := take(q, selected_lot)
	for p in parts:
		var merged := false
		for l in n["stock"]:
			if l["ings"] == p["ings"] and int(l["quality"]) == int(p["quality"]):
				l["qty"] = int(l["qty"]) + int(p["qty"])
				merged = true
				break
		if not merged:
			n["stock"].append(p)
	return q


func nourrice_withdraw(site: String, qty: int, day: int) -> int:
	var n: Dictionary = nourrices[site]
	if not n["hired"]:
		return 0
	var out: Array = []
	var need := qty
	for l in n["stock"]:
		if need <= 0:
			break
		var t := mini(need, int(l["qty"]))
		out.append({"id": l["id"], "ings": l["ings"].duplicate(), "quality": l["quality"], "qty": t, "day": l["day"]})
		l["qty"] = int(l["qty"]) - t
		need -= t
	n["stock"] = n["stock"].filter(func(l): return int(l["qty"]) > 0)
	var got := qty - need
	give_back(out, day)
	return got


func _nourrices_day(day: int, ev: Array) -> void:
	for site in nourrices:
		var n: Dictionary = nourrices[site]
		if not n["hired"] or day < int(n["next_pay"]):
			continue
		var cfg: Dictionary = B.NOURRICES[site]
		var weekly: int = cfg["weekly"]
		if money >= weekly:
			money -= weekly
			n["suspended"] = false
			n["trust"] = mini(100, int(n["trust"]) + 2)
			n["next_pay"] = int(n["next_pay"]) + B.NOURRICE_DAYS
			ev.append("%s : %s prélevés pour la semaine." % [cfg["keeper"], fmt(weekly)])
			if int(n["trust"]) < B.NOURRICE_LOW_TRUST and nourrice_stock(site) > 0:
				var lost := mini(B.NOURRICE_LOSS, nourrice_stock(site))
				_remove_stock(site, lost)
				ev.append("%s : %d unités ont disparu du stock (confiance trop faible)." % [cfg["name"], lost])
		else:
			n["suspended"] = true
			n["missed"] = int(n["missed"]) + 1
			n["trust"] = maxi(0, int(n["trust"]) - 15)
			ev.append("%s : tu n'as pas payé, le service est suspendu." % cfg["keeper"])


func _remove_stock(site: String, qty: int) -> void:
	var need := qty
	for l in nourrices[site]["stock"]:
		if need <= 0:
			break
		var t := mini(need, int(l["qty"]))
		l["qty"] = int(l["qty"]) - t
		need -= t
	nourrices[site]["stock"] = nourrices[site]["stock"].filter(func(l): return int(l["qty"]) > 0)


# ---------- achats : voiture et téléphone chiffré ----------

func can_buy(id: String) -> bool:
	if act < 3:
		return false
	if id == "car":
		return not owns_car and can_pay(B.CAR_PRICE)
	if id == "phone":
		return not has_crypto and can_pay(B.PHONE_PRICE)
	return false


func buy(id: String, zone: String) -> bool:
	if not can_buy(id):
		return false
	if id == "car":
		money -= B.CAR_PRICE
		owns_car = true
		car_zone = zone
		decide("buy_car", 0, "Tu as acheté une voiture.")
	else:
		money -= B.PHONE_PRICE
		has_crypto = true
		decide("buy_phone", 0, "Tu as acheté un téléphone chiffré.")
	return true


# ---------- police : une pression qui monte par événements ----------

func police_event1_pending(day: int) -> bool:
	return act >= 3 and int(police["level"]) == 0 and day >= B.POLICE1_DAY


func police_cue(day: int) -> String:
	# Quartier où l'on voit et entend la police avant l'événement.
	if police_event1_pending(day):
		return "gares"
	if int(police["level"]) == 2 and police["control_pending"] and not police["control_done"]:
		return "republique"
	if int(police["level"]) == 3 and police["summon_status"] == "pending" and day >= int(police["summon_day"]) - 1 and day <= int(police["summon_day"]):
		return "gares"
	return ""


func police_incident(day: int, k: String) -> void:
	# Palier 1 : incident public pendant une mission, la vente est interrompue.
	police["level"] = 1
	police["ev1_day"] = day
	police["interrupted"] = int(police["interrupted"]) + 1
	if demands.has(k):
		demands[k]["state"] = "interrupted"
	police["log"].append({"day": day, "text": "Incident public pendant une vente : une patrouille t'a repéré."})
	decide("police_incident", day, "Une patrouille a interrompu une vente en public.")


func _police_day(day: int, ev: Array) -> void:
	# Palier 2 : un témoin est interrogé quelques jours plus tard.
	if int(police["level"]) == 1 and day >= int(police["ev1_day"]) + B.POLICE2_DELAY:
		police["level"] = 2
		police["ev2_day"] = day
		police["control_pending"] = true
		var said: String = "Je n'ai rien dit, rassure-toi." if float(customers["laverie"]["trust"]) >= 50.0 else "J'ai dit que tu venais souvent, désolé, ils insistaient."
		police["witness"] = "silent" if float(customers["laverie"]["trust"]) >= 50.0 else "talked"
		add_notif("temoin_%d" % day, "Loïc", "Loïc", "Des policiers sont passés à la laverie. Ils m'ont posé des questions sur toi, sur ce que je savais. %s" % said,
			[{"label": "Merci, je te revaudrai ça", "do": "police_witness:thanks"}, {"label": "Tu aurais dû te taire", "do": "police_witness:blame"}])
		ev.append("Des policiers ont interrogé Loïc sur toi.")
		police["log"].append({"day": day, "text": "Un témoin a été interrogé."})
		decide("police_witness", day, "La police a interrogé Loïc à ton sujet (%s)." % police["witness"])
	# Palier 3 : convocation quand le contrôle a eu lieu
	if int(police["level"]) == 2 and police["control_done"] and day >= int(police["ev2_day"]) + B.POLICE3_DELAY:
		police["level"] = 3
		police["summon_day"] = day + 1
		police["summon_status"] = "pending"
		add_notif("convocation_%d" % day, "Commissariat", "Convocation",
			"Vous êtes {convoqué|convoquée} au commissariat de quartier (Gares) le jour %d à partir de %d h, pour être entendu(e) dans le cadre d'une enquête." % [day + 1, B.SUMMON_HOUR])
		ev.append("Tu es {convoqué|convoquée} au commissariat demain à partir de %d h." % B.SUMMON_HOUR)
		police["log"].append({"day": day, "text": "Convocation pour le jour %d." % (day + 1)})
	if int(police["level"]) == 3 and police["summon_status"] == "pending" and day > int(police["summon_day"]):
		police["summon_status"] = "missed"
		var fine := int(B.SUMMON_FINE) * 2
		money -= fine
		ev.append("Tu as manqué la convocation : amende de %s." % fmt(fine))
		add_notif("convocation_manquee_%d" % day, "Commissariat", "Absence", "Absence à la convocation constatée. Une amende de %s vous est infligée." % fmt(fine))
		decide("police_summon_missed", day, "Tu as manqué la convocation de la police.")


func police_control(carry: int, day: int) -> Dictionary:
	# Contrôle scénarisé : amende, temps perdu, unités saisies si on en porte beaucoup.
	police["control_pending"] = false
	police["control_done"] = true
	var seized := B.CONTROL_SEIZE if carry >= B.CONTROL_CARRY else 0
	money -= B.CONTROL_FINE
	police["log"].append({"day": day, "text": "Contrôle : amende de %s%s." % [fmt(B.CONTROL_FINE), (", %d unités saisies" % seized) if seized > 0 else ""]})
	decide("police_control", day, "Contrôle de police (%d unités saisies)." % seized)
	return {"fine": B.CONTROL_FINE, "seized": seized, "minutes": B.CONTROL_MINUTES}


func police_summon_lines() -> Array:
	# Ce que l'enquête sait : des conséquences précédentes refont surface (moins avec le téléphone chiffré).
	var out: Array = []
	if malo_grave() or int(malo["conflict"]) >= 40:
		out.append("Un certain Malo, qui tient un carnet très précis, a déposé un signalement : un lot décevant et des menaces.")
	if has_decision("malo_mock"):
		out.append("Des passants disent que vous vous seriez moqué de lui en public.")
	for site in nourrices:
		if nourrices[site]["hired"]:
			out.append("Le lieu « %s » a été signalé pour un va-et-vient suspect." % B.NOURRICES[site]["name"])
	if has_decision("police_incident"):
		out.append("Une patrouille vous a vu lors d'une vente en public, au jour %d." % int(police["ev1_day"]))
	if str(police["witness"]) == "talked":
		out.append("Votre client de la laverie a confirmé vous voir souvent.")
	if not has_crypto and (int(customers["laverie"]["deliveries"]) > 0):
		out.append("Des messages sur votre téléphone ont été retrouvés par un témoin.")
	return out


func police_summon_resolve(option: String, day: int) -> Dictionary:
	var lines := police_summon_lines()
	var fine := 0
	var minutes := B.SUMMON_MINUTES
	var text := ""
	match option:
		"deny":
			fine = B.SUMMON_FINE if lines.size() < 3 else int(B.SUMMON_FINE * 1.5)
			text = "Tu nies tout. L'enquêteur note, sceptique."
		"cooperate":
			fine = int(B.SUMMON_FINE * 0.5)
			text = "Tu réponds partiellement. L'enquêteur apprécie, mais en sait plus."
			decide("police_cooperate", day, "Tu as coopéré avec l'enquête.")
		"lawyer":
			fine = B.SUMMON_LAWYER
			minutes = B.SUMMON_MINUTES - 60
			text = "Tu demandes un avocat commis d'office. Ça coûte, mais ça coupe court."
			decide("police_lawyer", day, "Tu as demandé un avocat.")
	if has_crypto:
		fine = int(fine * 0.5)
		text += " Ton téléphone chiffré a limité ce qu'ils avaient."
	money -= fine
	police["summon_status"] = "attended"
	police["log"].append({"day": day, "text": "Audition : amende de %s." % fmt(fine)})
	decide("police_summon", day, "Audition au commissariat.")
	return {"fine": fine, "minutes": minutes, "text": text}


# ---------- Malo revient quand le joueur a le plus à perdre ----------

func malo_return_pending(day: int) -> bool:
	return act >= 3 and day >= B.MALO_RETURN_DAY and not bool(malo.get("returned", false)) and int(malo["conflict"]) > 0 and not bool(malo["resolved"])


func malo_return_cost() -> int:
	return maxi(B.MALO_RETURN_PAY_MIN, int(round(float(maxi(money, 0)) * B.MALO_RETURN_PAY_PCT)))


func malo_return_choice(option: String, day: int) -> Dictionary:
	malo["returned"] = true
	match option:
		"pay":
			var cost := malo_return_cost()
			if money < cost:
				malo["returned"] = false
				return {"ok": false, "text": "Il te faut %s." % fmt(cost)}
			money -= cost
			malo["conflict"] = maxi(0, int(malo["conflict"]) - 40)
			decide("malo_late_pay", day, "Tu as payé Malo %s pour clore l'affaire." % fmt(cost))
			malo["history"].append({"day": day, "text": "Tu l'as payé %s devant chez toi." % fmt(cost)})
		"sorry":
			malo["conflict"] = maxi(0, int(malo["conflict"]) - 20)
			decide("malo_late_sorry", day, "Tu t'es excusé à nouveau devant Malo, devant chez toi.")
			malo["history"].append({"day": day, "text": "Tu t'es excusé une dernière fois, devant chez toi."})
		"defy":
			malo["conflict"] = mini(100, int(malo["conflict"]) + 30)
			malo["stage"] = 3
			decide("malo_defy", day, "Tu as défié Malo.")
			malo["history"].append({"day": day, "text": "Tu lui as dit qu'il ne te faisait pas peur."})
		_:
			malo["conflict"] = mini(100, int(malo["conflict"]) + 10)
			decide("malo_walkaway", day, "Tu as tourné le dos à Malo.")
			malo["history"].append({"day": day, "text": "Tu n'as pas pris le temps de l'écouter."})
	if int(malo["conflict"]) <= B.MALO_CONFLICT_RESOLVED:
		malo["resolved"] = true
		malo["stage"] = 0
		decide("malo_resolved", day, "Le conflit avec Malo est réglé.")
	return {"ok": true, "text": ""}


# ---------- acte 4 : le départ et les fins ----------

func housing_ok() -> bool:
	# logement à jour : aucun loyer en retard ni impayé
	return rent_status == "pending" and rent_paid_count >= 1


func departure_ready(day: int) -> bool:
	if act < 3 or money < B.DEPARTURE_GOAL or not housing_ok():
		return false
	var st: String = departure["state"]
	if st == "none":
		return true
	return st == "declined" and day >= int(departure["offer_day"]) + B.REOFFER_DAYS


func offer_departure(day: int) -> void:
	act = 4
	departure["state"] = "offered"
	departure["offer_day"] = day
	var lead := "Tu as %s de côté et ton loyer est à jour. Tu m'as dit que ce serait le signal. Moi, c'est maintenant que je te veux ici." % fmt(money)
	if int(departure["declined"]) > 0:
		lead = "Je te repose la question, parce que je tiens à toi. Tu as %s. Chaque jour de plus là-haut, c'est un jour de risque en plus." % fmt(money)
	add_notif("yanis_depart_%d_%d" % [day, int(departure["declined"])], "Yanis", "Yanis",
		"%s Je te propose de venir dans %d jours : jour %d. Je te retrouve à la gare, on mange en terrasse, on va voir la mer. Tu viens ?" % [lead, B.DEPARTURE_DELAY, day + B.DEPARTURE_DELAY],
		[{"label": "Je viens, c'est décidé", "do": "depart_yes"}, {"label": "Pas encore. Un dernier coup, et j'arrive", "do": "depart_no"}])


func accept_departure(day: int) -> void:
	departure["state"] = "accepted"
	departure["day"] = day + B.DEPARTURE_DELAY
	decide("depart_accepted", day, "Tu as accepté la date de départ proposée par Yanis (jour %d)." % int(departure["day"]))
	add_promise("yanis_depart", "yanis", int(departure["day"]), "Prendre le train pour Montpellier")
	build_daily(day)


func decline_departure(day: int) -> void:
	departure["state"] = "declined"
	departure["declined"] = int(departure["declined"]) + 1
	departure["offer_day"] = day
	decide("depart_declined", day, "Tu as préféré rester à Rennes pour continuer à t'enrichir.")


func _departure_day(day: int, ev: Array) -> void:
	if departure_ready(day):
		offer_departure(day)
		ev.append("Message de Yanis : une date pour venir dans le Sud.")


func last_evening(day: int, minutes: float) -> bool:
	# La dernière soirée libre : la veille du départ à partir de 18 h, puis jusqu'au départ.
	if departure["state"] != "accepted" or bool(departure["train_taken"]):
		return false
	var d: int = int(departure["day"])
	return day >= d or (day == d - 1 and minutes >= float(B.LAST_EVENING_HOUR) * 60.0)


func can_confide() -> bool:
	return yanis_friendship >= B.CONFIDE_FRIENDSHIP and (int(malo["stage"]) >= 2 or malo_grave())


func confide(day: int) -> void:
	departure["told"] = true
	decide("told_yanis", day, "Tu as parlé des menaces de Malo à Yanis et tu lui as montré le dernier message.")


func ending_id() -> int:
	# 1 : conflit grave et tu n'as rien dit. 2 : conflit grave mais Yanis sait. 3 : conflit réglé ou jamais devenu grave.
	if not malo_grave():
		return 3
	if bool(departure["told"]) and bool(malo["met"]):
		return 2
	return 1


func tone() -> String:
	if yanis_friendship >= 7:
		return "high"
	if yanis_friendship >= 4:
		return "mid"
	return "low"


# ---------- objectifs du jour ----------

func build_daily(day: int) -> void:
	# Liste des choses à faire aujourd'hui, selon l'état réel de la partie.
	var t: Array = []
	if unread() > 0:
		t.append({"id": "read", "text": "Lire tes nouveaux messages"})
	if pending_choices() > 0:
		t.append({"id": "answer", "text": "Répondre aux messages qui attendent une réponse"})
	var end_of_day := abs_time(day, 1439.0)
	if pot["state"] == "ready" or (pot["state"] == "growing" and float(pot["ready_at"]) <= end_of_day):
		t.append({"id": "harvest", "text": "Récolter le bac du studio"})
	if pot["state"] == "empty" or pot["state"] == "ready" or (pot["state"] == "growing" and float(pot["ready_at"]) <= end_of_day):
		t.append({"id": "plant", "text": "Replanter le bac du studio" if has_any_seed() else "Acheter des graines à la Graineterie des Quais (République), puis replanter le bac du studio"})
	elif pot["state"] == "growing" and int(pot["care"]) < V.MAX_CARE and int(pot["care_day"]) != day:
		t.append({"id": "water", "text": "Arroser la plante du studio"})
	# Pistes du jour : peu de choses, qui racontent quelque chose. Les trois plus grosses commandes seulement ;
	# les autres restent dans le téléphone, sans compter dans la journée.
	var asked: Array = []
	for k in demands:
		if demands[k]["state"] == "new" or demands[k]["state"] == "accepted":
			asked.append(k)
	asked.sort_custom(func(a, b): return demand_total(a) > demand_total(b))
	for k in asked.slice(0, B.DAILY_MAX_DELIVERIES):
		t.append({"id": "deliver:" + k, "text": "%s attend %d unités" % [B.CUSTOMERS[k]["name"], int(demands[k]["qty"])], "piste": true})
	if not contracts["offers"].is_empty() and contracts["active"].is_empty():
		t.append({"id": "offre", "text": "Une proposition t'attend dans tes messages : à toi de décider", "piste": true})
	if day % B.YANIS_CALL_EVERY == 0:
		t.append({"id": "call_yanis", "text": "Yanis a essayé de t'appeler : le rappeler", "piste": true})
	if departure["state"] == "accepted" and not bool(departure["train_taken"]):
		t.append({"id": "depart", "text": "Dernière soirée à Rennes : promesses, amis, Malo… ou prendre directement le train (quais de la gare)"})
	if act >= 2:
		var who := "ines" if day % 2 == 0 else "nino"
		var nm := "Inès (République)" if who == "ines" else "Nino (Sainte-Anne)"
		t.append({"id": "visit:" + who, "text": "Passer voir %s" % nm})
	for site in nourrices:
		var n: Dictionary = nourrices[site]
		if n["hired"] and day >= int(n["next_pay"]) - 1:
			t.append({"id": "nourrice:" + site, "text": "Passer chez %s (%s) : paiement de la semaine" % [B.NOURRICES[site]["keeper"], B.NOURRICES[site]["name"]]})
	if bool(malo["meet_pending"]):
		t.append({"id": "malo_meet", "text": "Retrouver Malo au parvis de la gare"})
	if police["summon_status"] == "pending" and day == int(police["summon_day"]):
		t.append({"id": "summon", "text": "Te rendre au commissariat de Gares (à partir de %d h)" % B.SUMMON_HOUR})
	if act >= 2 and ingredients.is_empty() and day % 3 == 0:
		t.append({"id": "seeds", "text": "Acheter des graines d'une autre variété à la Graineterie des Quais (République)"})
	daily = {"day": day, "tasks": t}


func ensure_daily(day: int) -> void:
	if int(daily["day"]) != day:
		earned_today = 0
		visited_today = []
		build_daily(day)


func task_done(task: Dictionary, day: int) -> bool:
	var id: String = task["id"]
	var parts := id.split(":")
	match parts[0]:
		"read":
			return unread() == 0
		"answer":
			return pending_choices() == 0
		"harvest":
			return not (pot["state"] == "ready" or (pot["state"] == "growing" and float(pot["ready_at"]) <= abs_time(day, 1439.0)))
		"plant":
			if false:
				return true
			return pot["state"] == "growing" and float(pot["ready_at"]) > abs_time(day, 1439.0)
		"water":
			return int(pot["care_day"]) == day or int(pot["care"]) >= V.MAX_CARE or pot["state"] != "growing"
		"deliver":
			if not _can_supply(day):
				return true
			return not demands.has(parts[1]) or demands[parts[1]]["state"] == "done" or demands[parts[1]]["state"] == "interrupted"
		"earn":
			return earned_today >= int(task.get("target", 0)) or not _can_supply(day)
		"offre":
			return contracts["offers"].is_empty() or not contracts["active"].is_empty()
		"call_yanis":
			return yanis_called_day == day
		"depart":
			return bool(departure["train_taken"])
		"visit":
			return int(friends[parts[1]].get("visit_day", 0)) == day
		"nourrice":
			return int(nourrices[parts[1]].get("visit_day", 0)) == day
		"malo_meet":
			return not bool(malo["meet_pending"])
		"summon":
			return police["summon_status"] != "pending"
		"errand":
			return visited_today.has(parts[1])
		"seeds":
			return int(daily_flags.get("seeds", 0)) == day or money < 12
	return true


func _can_supply(day: int) -> bool:
	# Peut-on encore livrer aujourd'hui ? (du stock, ou un bac prêt à récolter)
	return total_qty() > 0 or stash_qty() > 0 or pot["state"] == "ready" or (pot["state"] == "growing" and float(pot["ready_at"]) <= abs_time(day, 1439.0))


func daily_progress(day: int) -> Array:
	var done := 0
	for t in daily["tasks"]:
		if task_done(t, day):
			done += 1
	return [done, daily["tasks"].size()]


func daily_next(day: int) -> Dictionary:
	for t in daily["tasks"]:
		if not task_done(t, day):
			return t
	return {}


func daily_all_done(day: int) -> bool:
	return daily_next(day).is_empty()


# ---------- sauvegarde ----------

func to_dict() -> Dictionary:
	return {
		"money": money, "money_c": money_c, "classic_seeds": classic_seeds, "contacts": contacts.duplicate(true), "wardrobe": {"owned": wardrobe_owned.duplicate(), "worn": wardrobe_worn.duplicate()}, "debt_end": debt_end.duplicate(), "act": act, "rent_status": rent_status, "rent_due_day": rent_due_day, "rent_paid_count": rent_paid_count,
		"shutters_open": shutters_open, "opening": opening.duplicate(), "needs": needs.duplicate(), "skills": skills.duplicate(), "collection": collection.duplicate(), "rep": rep.duplicate(), "street": street.duplicate(), "heat": heat.duplicate(), "day_stats": day_stats.duplicate(), "announced": announced.duplicate(), "grow": grow.duplicate(true), "curtains_closed": curtains_closed, "windows_broken": windows_broken.duplicate(), "pot": pot.duplicate(true), "demands": demands.duplicate(true),
		"notifs": notifs.duplicate(true), "yanis_debt": yanis_debt, "yanis_friendship": yanis_friendship,
		"yanis_called_day": yanis_called_day, "late_count": late_count, "police_seen": police_seen,
		"lots": lots.duplicate(true), "stash_lots": stash_lots.duplicate(true), "next_lot": next_lot, "selected_lot": selected_lot, "ingredients": ingredients.duplicate(),
		"customers": customers.duplicate(true), "malo": malo.duplicate(true), "promises": promises.duplicate(true),
		"friends": friends.duplicate(true), "nourrices": nourrices.duplicate(true), "decisions": decisions.duplicate(true),
		"fx": fx.duplicate(), "memories": memories.duplicate(), "yanis_calls": yanis_calls, "yanis_chair": yanis_chair.duplicate(),
		"daily": daily.duplicate(true), "earned_today": earned_today, "visited_today": visited_today.duplicate(), "daily_flags": daily_flags.duplicate(),
		"departure": departure.duplicate(true), "door": door.duplicate(), "owns_car": owns_car, "home": home, "car_zone": car_zone, "has_crypto": has_crypto, "police": police.duplicate(true),
		"map_discovered": map_discovered.duplicate(), "map_target": map_target, "missions": missions.duplicate(true), "contracts": contracts.duplicate(true),
	}


func settle_events() -> void:
	# Événements uniques (page de Malo, concert, appel de la veille du loyer) sauvegardés en cours de scène :
	# au rechargement, ils ne se rejouent pas et ne doublent rien.
	#   - la page au vent : Malo l'a ramassée lui-même ;
	#   - le concert commencé : la foule l'a fini a cappella, sans le joueur (rappelé le lendemain comme tel) ;
	#   - l'appel de Yanis coupé : on revient à l'état d'avant l'appel (il sonne de nouveau, ou on peut le rappeler).
	var pg: Dictionary = malo["page"]
	if str(pg["state"]) == "flying":
		pg["state"] = "done"
		pg["outcome"] = "ramassee_par_malo"
	var cc: Dictionary = friends["nino"]["concert"]
	if str(cc["state"]) == "live":
		cc["state"] = "done"
		cc["outcome"] = "voix"
		cc["seen"] = false
		if not has_decision("concert_voix") and not has_decision("concert_aide"):
			decide("concert_voix", int(cc["day"]), "Le concert de Charles-de-Gaulle : la foule a fini la chanson a cappella.")
	match str(yanis_chair["state"]):
		"ringing":
			yanis_chair["state"] = "none"
		"en_appel":
			yanis_chair["state"] = {"pickup": "none", "rappel": "later", "renoue": "vocal_lu"}.get(str(yanis_chair.get("kind", "")), "none")


func _merge(dst: Dictionary, src: Variant) -> void:
	# Fusionne src dans dst en gardant les valeurs par défaut des clés absentes.
	if typeof(src) != TYPE_DICTIONARY:
		return
	for k in src:
		if dst.has(k) and typeof(dst[k]) == TYPE_DICTIONARY and typeof(src[k]) == TYPE_DICTIONARY:
			_merge(dst[k], src[k])
		else:
			dst[k] = src[k]


func from_dict(d: Dictionary) -> void:
	# Valeurs par défaut pour les anciennes sauvegardes (clés absentes).
	money_c = int(d["money_c"]) if d.has("money_c") else int(d.get("money", B.START_MONEY)) * 100
	classic_seeds = int(d.get("classic_seeds", B.START_CLASSIC_SEEDS))
	wardrobe_owned = W.default_owned()
	wardrobe_worn = W.clean_worn(null)
	var wd: Variant = d.get("wardrobe", null)
	if typeof(wd) == TYPE_DICTIONARY:
		for id in Array(wd.get("owned", [])):
			if W.ITEMS.has(str(id)) and not wardrobe_owned.has(str(id)):
				wardrobe_owned.append(str(id))
		wardrobe_worn = W.clean_worn(wd.get("worn", null))
		for sl in W.SLOTS:                           # on ne porte que ce qu'on possède
			if not wardrobe_owned.has(wardrobe_worn[sl]):
				wardrobe_worn[sl] = W.DEFAULT_WORN[sl]
	contacts = {}
	var ct: Variant = d.get("contacts", {})
	if typeof(ct) == TYPE_DICTIONARY:
		for k in ct:
			if B.CUSTOMERS.has(k) and typeof(ct[k]) == TYPE_DICTIONARY:
				contacts[k] = {"from": str(ct[k].get("from", "")), "day": int(ct[k].get("day", 0))}
	debt_end = (d.get("debt_end", {}) as Dictionary).duplicate()
	overdraft_breached = false
	act = clampi(int(d.get("act", 1)), 1, 4)
	var rs := str(d.get("rent_status", "pending"))
	rent_status = rs if rs in ["pending", "late"] else "pending"
	rent_due_day = int(d.get("rent_due_day", B.RENT_FIRST_DAY))
	rent_paid_count = int(d.get("rent_paid_count", 0))
	shutters_open = bool(d.get("shutters_open", false))
	# partie neuve (état vide) : le début de partie reste à jouer ; ancienne sauvegarde : il est derrière
	opening = {"loic": not d.is_empty(), "outside": not d.is_empty(), "dette": ""}
	_merge(opening, d.get("opening", {}))
	_merge(needs, d.get("needs", {}))
	_merge(rep, d.get("rep", {}))
	_merge(skills, d.get("skills", {}))
	collection = []
	for cid in d.get("collection", []):
		if P.COLLECTION.has(str(cid)) and not collection.has(str(cid)):
			collection.append(str(cid))
	_merge(street, d.get("street", {}))
	grow = _grow_defaults()
	_merge(grow, d.get("grow", {}))
	day_stats = {"start_money": money, "sales": 0}
	_merge(day_stats, d.get("day_stats", {}))
	announced = {}
	_merge(announced, d.get("announced", {}))
	heat = {}
	var hd: Variant = d.get("heat", {})
	if typeof(hd) == TYPE_DICTIONARY:
		for z in hd:
			heat[str(z)] = clampi(int(hd[z]), 0, 100)
	curtains_closed = bool(d.get("curtains_closed", false))
	windows_broken = (d.get("windows_broken", []) as Array).duplicate()
	var p: Variant = d.get("pot", null)
	if typeof(p) == TYPE_DICTIONARY and ["ready", "growing", "empty"].has(str(p.get("state", ""))):
		pot = {"state": str(p["state"]), "yield": int(p.get("yield", 0)), "ready_at": float(p.get("ready_at", 0.0)),
			"ingredients": Array(p.get("ingredients", [])), "care": int(p.get("care", 0)), "care_day": int(p.get("care_day", 0))}
	else:
		pot = {"state": "ready", "yield": B.FIRST_HARVEST, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
	demands = {}
	var dm: Variant = d.get("demands", null)
	if typeof(dm) == TYPE_DICTIONARY:
		for k in dm:
			var e: Variant = dm[k]
			if typeof(e) == TYPE_DICTIONARY and B.CUSTOMERS.has(k) and (not B.CUSTOMERS[k].has("referral") or contacts.has(k)) and str(e.get("state", "new")) in ["new", "accepted", "done", "interrupted"]:
				demands[k] = {"qty": int(e.get("qty", 2)), "unit": int(e.get("unit", 0)), "state": str(e["state"]),
					"accepted_at": float(e.get("accepted_at", 0.0)), "special": str(e.get("special", "")),
					"deadline": float(e.get("deadline", 0.0)), "min_quality": int(e.get("min_quality", 0))}
	if demands.is_empty() and not d.has("demands") and not d.is_empty():
		_make_demands(1)
	var nt: Variant = d.get("notifs", null)
	if typeof(nt) == TYPE_ARRAY and not nt.is_empty():
		notifs = []
		for n in nt:
			if typeof(n) == TYPE_DICTIONARY and n.has("id"):
				notifs.append({"id": str(n["id"]), "from": str(n.get("from", "")), "title": V.migrate_text(str(n.get("title", ""))),
					"text": V.migrate_text(str(n.get("text", ""))), "read": bool(n.get("read", false)),
					"choices": Array(n.get("choices", [])), "answered": bool(n.get("answered", false))})
	yanis_debt = int(d.get("yanis_debt", 0))
	yanis_friendship = int(d.get("yanis_friendship", 3))
	yanis_called_day = int(d.get("yanis_called_day", 0))
	late_count = int(d.get("late_count", 0))
	police_seen = int(d.get("police_seen", 0))
	lots = []
	for l in Array(d.get("lots", [])):
		if typeof(l) == TYPE_DICTIONARY and int(l.get("qty", 0)) > 0:
			lots.append({"id": int(l.get("id", 0)), "ings": Array(l.get("ings", [])), "quality": int(l.get("quality", V.BASE_QUALITY)),
				"qty": int(l["qty"]), "day": int(l.get("day", 1))})
	stash_lots = []
	for l in Array(d.get("stash_lots", [])):
		if typeof(l) == TYPE_DICTIONARY and int(l.get("qty", 0)) > 0:
			stash_lots.append({"id": int(l.get("id", 0)), "ings": Array(l.get("ings", [])), "quality": int(l.get("quality", V.BASE_QUALITY)),
				"qty": int(l["qty"]), "day": int(l.get("day", 1))})
	next_lot = int(d.get("next_lot", lots.size() + 1))
	selected_lot = int(d.get("selected_lot", 0))
	ingredients = {}
	var ig: Variant = d.get("ingredients", {})
	if typeof(ig) == TYPE_DICTIONARY:
		for k in ig:
			if V.INGREDIENTS.has(k):
				ingredients[k] = int(ig[k])
	_merge(customers, d.get("customers", {}))
	for k in customers:
		for rv in customers[k].get("reviews", []):
			rv["text"] = V.migrate_text(str(rv.get("text", "")))
	_merge(malo, d.get("malo", {}))
	_merge(friends, d.get("friends", {}))
	_merge(nourrices, d.get("nourrices", {}))
	promises = Array(d.get("promises", []))
	decisions = Array(d.get("decisions", []))
	fx = {}
	var fd: Variant = d.get("fx", {})
	if typeof(fd) == TYPE_DICTIONARY:
		for k in fd:
			fx[k] = float(fd[k])
	memories = Array(d.get("memories", []))
	yanis_calls = int(d.get("yanis_calls", 0))
	_merge(yanis_chair, d.get("yanis_chair", {}))
	var dd: Variant = d.get("daily", null)
	daily = {"day": 0, "tasks": []}
	if typeof(dd) == TYPE_DICTIONARY:
		daily = {"day": int(dd.get("day", 0)), "tasks": Array(dd.get("tasks", []))}
	earned_today = int(d.get("earned_today", 0))
	visited_today = Array(d.get("visited_today", []))
	# carte : ancienne sauvegarde sans découvertes = Gares + les quartiers déjà parcourus aujourd'hui (le quartier courant est ajouté au chargement)
	map_discovered = ["gares"]
	for z in Array(d.get("map_discovered", visited_today)):
		if Transit.ZONES.has(str(z)) and not map_discovered.has(str(z)):
			map_discovered.append(str(z))
	map_target = str(d.get("map_target", ""))
	missions = {}
	var ms: Variant = d.get("missions", {})
	if typeof(ms) == TYPE_DICTIONARY:
		for k in ms:
			if M.DEFS.has(k) and typeof(ms[k]) == TYPE_DICTIONARY:
				var st := str(ms[k].get("state", "active"))
				missions[k] = {"state": st if st in ["active", "done"] else "active",
					"step": clampi(int(ms[k].get("step", 0)), 0, M.steps_of(k).size()),
					"day": int(ms[k].get("day", 1)), "done_day": int(ms[k].get("done_day", 0))}
	daily_flags = {}
	var fl: Variant = d.get("daily_flags", {})
	if typeof(fl) == TYPE_DICTIONARY:
		for k in fl:
			daily_flags[k] = fl[k]
	owns_car = bool(d.get("owns_car", false))
	home = str(d.get("home", "studio")) if str(d.get("home", "studio")) in ["studio", "appart"] else "studio"
	car_zone = str(d.get("car_zone", "gares"))
	has_crypto = bool(d.get("has_crypto", false))
	police = _police_defaults()
	_merge(police, d.get("police", {}))
	contracts = _contract_defaults()
	_merge(contracts, d.get("contracts", {}))
	departure = _departure_defaults()
	_merge(departure, d.get("departure", {}))
	door = {"open": false, "locked": false}
	_merge(door, d.get("door", {}))
	if bool(door.get("locked", false)):
		door["open"] = false          # une porte verrouillée est forcément fermée
	settle_events()
