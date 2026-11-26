extends RefCounted
# État et règles de la campagne « Plein Sud » (argent, loyer, culture, demandes, notifications).
# Aucune dépendance à la scène : testable seul.

const B := preload("res://scripts/balance.gd")

var money := B.START_MONEY
var rent_status := "pending"          # pending | late
var rent_due_day := B.RENT_FIRST_DAY  # dernier jour pour payer le loyer en cours
var rent_amount := B.RENT
var rent_paid_count := 0
var shutters_open := false
var pot := {"state": "ready", "yield": B.FIRST_HARVEST, "ready_at": 0.0}
var demands := {}                     # client -> {qty, unit, state: new | accepted | done}
var notifs: Array = []                # {id, from, title, text, read}
var yanis_debt := 0
var yanis_friendship := 3
var yanis_called_day := 0
var late_count := 0
var police_seen := 0


func _init() -> void:
	notifs = [
		{"id": "banque_debut", "from": "Banque", "title": "Solde disponible",
		 "text": "Solde disponible : −50,00 €. Prochain prélèvement : loyer, 430 €, dans 5 jours.", "read": false},
		{"id": "yanis_balcon", "from": "Yanis", "title": "Yanis",
		 "text": "J'ai enfin trouvé un appart avec un balcon. Bon, si je sors une chaise, je peux plus ouvrir la porte. Mais y a la place pour toi.", "read": false},
	]
	_make_demands()


static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	out = s + out
	return ("−" if n < 0 else "") + out + " €"


# ---------- loyer ----------

func rent_total() -> int:
	return rent_amount + (B.LATE_FEE if rent_status == "late" else 0)


func goal_remaining() -> int:
	# Ce qu'il manque pour payer, calculé depuis le solde réel (dépenses comprises).
	return maxi(0, rent_total() - money)


func days_left(day: int) -> int:
	return maxi(0, rent_due_day - day)


func add_notif(id: String, from: String, title: String, text: String) -> void:
	for n in notifs:
		if n["id"] == id:
			return
	notifs.append({"id": id, "from": from, "title": title, "text": text, "read": false})


func unread() -> int:
	var c := 0
	for n in notifs:
		if not n["read"]:
			c += 1
	return c


func read_notif(id: String) -> void:
	for n in notifs:
		if n["id"] == id:
			n["read"] = true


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
			# deuxième échec : Yanis avance la somme manquante, la partie continue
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


# ---------- jours ----------

func _make_demands() -> void:
	demands = {}
	for k in B.CLIENTS:
		demands[k] = {"qty": int(B.CLIENTS[k]["qty"]), "unit": int(B.CLIENTS[k]["unit"]), "state": "new"}


func new_day(day: int) -> Array:
	var ev := settle(day)
	_make_demands()
	return ev


func demand_total(k: String) -> int:
	return int(demands[k]["qty"]) * int(demands[k]["unit"])


func accept(k: String) -> bool:
	if not demands.has(k) or demands[k]["state"] != "new":
		return false
	demands[k]["state"] = "accepted"
	return true


func complete(k: String) -> int:
	# Retourne le gain, 0 si la demande n'est pas acceptée (verrou anti-doublon).
	if not demands.has(k) or demands[k]["state"] != "accepted":
		return 0
	demands[k]["state"] = "done"
	var g := demand_total(k)
	money += g
	return g


func accepted_key() -> String:
	for k in demands:
		if demands[k]["state"] == "accepted":
			return k
	return ""


# ---------- culture ----------

static func abs_time(day: int, minutes: float) -> float:
	return float(day - 1) * 1440.0 + minutes


func pot_ready(now: float) -> bool:
	if pot["state"] == "ready":
		return true
	return pot["state"] == "growing" and now >= float(pot["ready_at"])


func harvest(now: float) -> int:
	if not pot_ready(now):
		return 0
	var n := int(pot["yield"])
	pot = {"state": "empty", "yield": 0, "ready_at": 0.0}
	return n


func plant(now: float) -> bool:
	if pot["state"] != "empty" or money < B.REPLANT_COST:
		return false
	money -= B.REPLANT_COST
	pot = {"state": "growing", "yield": B.HARVEST_YIELD, "ready_at": now + B.GROW_MINUTES}
	return true


# ---------- sauvegarde ----------

func to_dict() -> Dictionary:
	return {
		"money": money, "rent_status": rent_status, "rent_due_day": rent_due_day, "rent_paid_count": rent_paid_count,
		"shutters_open": shutters_open, "pot": pot.duplicate(), "demands": demands.duplicate(true),
		"notifs": notifs.duplicate(true), "yanis_debt": yanis_debt, "yanis_friendship": yanis_friendship,
		"yanis_called_day": yanis_called_day, "late_count": late_count, "police_seen": police_seen,
	}


func from_dict(d: Dictionary) -> void:
	# Valeurs par défaut pour les anciennes sauvegardes (clés absentes).
	money = int(d.get("money", B.START_MONEY))
	var rs := str(d.get("rent_status", "pending"))
	rent_status = rs if rs in ["pending", "late"] else "pending"
	rent_due_day = int(d.get("rent_due_day", B.RENT_FIRST_DAY))
	rent_paid_count = int(d.get("rent_paid_count", 0))
	shutters_open = bool(d.get("shutters_open", false))
	var p: Variant = d.get("pot", null)
	if typeof(p) == TYPE_DICTIONARY and ["ready", "growing", "empty"].has(str(p.get("state", ""))):
		pot = {"state": str(p["state"]), "yield": int(p.get("yield", 0)), "ready_at": float(p.get("ready_at", 0.0))}
	else:
		pot = {"state": "ready", "yield": B.FIRST_HARVEST, "ready_at": 0.0}
	var dm: Variant = d.get("demands", null)
	_make_demands()
	if typeof(dm) == TYPE_DICTIONARY:
		for k in B.CLIENTS:
			var e: Variant = dm.get(k, null)
			if typeof(e) == TYPE_DICTIONARY and str(e.get("state", "new")) in ["new", "accepted", "done"]:
				demands[k]["state"] = str(e["state"])
	var nt: Variant = d.get("notifs", null)
	if typeof(nt) == TYPE_ARRAY and not nt.is_empty():
		notifs = []
		for n in nt:
			if typeof(n) == TYPE_DICTIONARY and n.has("id"):
				notifs.append({"id": str(n["id"]), "from": str(n.get("from", "")), "title": str(n.get("title", "")),
					"text": str(n.get("text", "")), "read": bool(n.get("read", false))})
	yanis_debt = int(d.get("yanis_debt", 0))
	yanis_friendship = int(d.get("yanis_friendship", 3))
	yanis_called_day = int(d.get("yanis_called_day", 0))
	late_count = int(d.get("late_count", 0))
	police_seen = int(d.get("police_seen", 0))
