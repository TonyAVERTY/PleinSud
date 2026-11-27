extends RefCounted
# Variétés (graines) de weed aux noms réels, croisements et effets. Tout est réglable ici.
# Les identifiants internes (comete, mouette, orage, phare) restent ceux des anciennes sauvegardes.

const INGREDIENTS := {
	"comete": {"name": "Purple Haze", "short": "Purple Haze", "cost": 15, "bonus": 5, "mult": 0.15,
		"effect": "Une traînée d'étoiles te suit pendant 20 minutes."},
	"mouette": {"name": "Blue Dream", "short": "Blue Dream", "cost": 12, "bonus": 5, "mult": 0.10,
		"effect": "Une mouette invisible répond à certaines répliques."},
	"orage": {"name": "Sour Diesel", "short": "Sour Diesel", "cost": 18, "bonus": 8, "mult": 0.20,
		"effect": "De petits éclairs jaillissent de tes doigts."},
	"phare": {"name": "Northern Lights", "short": "Northern Lights", "cost": 14, "bonus": 5, "mult": 0.12,
		"effect": "Une lueur douce t'accompagne dans le noir."},
}

# règles fictives de mélange : paire triée "a+b" -> effet sur la qualité et nom de la variante
const PAIRS := {
	"mouette+phare": {"name": "White Widow", "quality": 10, "text": "Croisement très réussi : une weed douce et équilibrée."},
	"comete+orage": {"name": "AK-47", "quality": -10, "text": "Croisement instable : puissant mais irrégulier."},
	"comete+mouette": {"name": "Amnesia Haze", "quality": 4, "text": "Croisement correct : une weed rêveuse et brumeuse."},
	"comete+phare": {"name": "Girl Scout Cookies", "quality": 8, "text": "Croisement apprécié : sucré et très aromatique."},
	"mouette+orage": {"name": "Gorilla Glue", "quality": -4, "text": "Croisement collant, un peu trop fort."},
	"orage+phare": {"name": "Wedding Cake", "quality": 6, "text": "Croisement fin : vanillé et régulier."},
}

const PRODUCT := "Weed"            # nom du produit affiché partout

# ---- Prix : seule source de vérité (téléphone, stock, commandes, vente, banque). Euros entiers par unité vendue.
const CLASSIC_ID := "classic"       # la Weed « nature » (graine classique)
const PRICE_CLASSIC := 10           # 1 u = 10 €, 3 u = 30 €
const SALE_PRICES := {"comete": 15, "mouette": 13, "orage": 17, "phare": 14}              # variétés pures
const CROSS_PRICES := {"White Widow": 16, "AK-47": 14, "Amnesia Haze": 15, "Girl Scout Cookies": 18, "Gorilla Glue": 14, "Wedding Cake": 17}
const SEED_CLASSIC := 6             # achat d'une graine classique (le prix de vente de la récolte est distinct)


static func seed_price(id: String) -> int:
	if id == CLASSIC_ID:
		return SEED_CLASSIC
	return int(INGREDIENTS[id]["cost"]) if INGREDIENTS.has(id) else 0


static func seed_name(id: String) -> String:
	return "Weed classique" if id == CLASSIC_ID else str(INGREDIENTS[id]["name"])


static func sale_price_of(id: String) -> int:
	return PRICE_CLASSIC if id == CLASSIC_ID else int(SALE_PRICES.get(id, PRICE_CLASSIC))


static func unit_price(ings: Array, _quality := 0) -> int:
	# Prix de vente d'une unité d'un lot : identique partout. Weed classique (aucune graine variée) : 10 €.
	if ings.is_empty():
		return PRICE_CLASSIC
	if ings.size() == 1:
		return sale_price_of(str(ings[0]))
	var sorted: Array = ings.duplicate()
	sorted.sort()
	if sorted.size() == 2:
		var key := "%s+%s" % [sorted[0], sorted[1]]
		if PAIRS.has(key):
			return int(CROSS_PRICES.get(str(PAIRS[key]["name"]), PRICE_CLASSIC))
	var total := 0
	for i in sorted:
		total += sale_price_of(str(i))
	return int(round(float(total) / float(sorted.size())))
const BASE_QUALITY := 60
const CARE_BONUS := 10          # par arrosage
const MAX_CARE := 3
const QUALITY_MIN := 20


static func key(ings: Array) -> String:
	var a: Array = ings.duplicate()
	a.sort()
	return "+".join(a)


static func name_of(ings: Array) -> String:
	# « Weed » pour la nature, « Weed — Purple Haze » pour une variété.
	if ings.is_empty():
		return PRODUCT
	var k := key(ings)
	if PAIRS.has(k):
		return "%s — %s" % [PRODUCT, PAIRS[k]["name"]]
	var parts: Array = []
	for i in ings:
		parts.append(INGREDIENTS[i]["name"])
	return "%s — %s" % [PRODUCT, " + ".join(parts)]


static func migrate_text(t: String) -> String:
	# Anciennes sauvegardes : les textes déjà enregistrés (messages, avis) parlaient de « Brume ».
	var out := t
	# anciens noms inventés -> noms de variétés réelles
	var legacy := {"Poussière de comète": "Purple Haze", "Écho de mouette": "Blue Dream", "Sucre d'orage": "Sour Diesel", "Mousse de phare": "Northern Lights",
		"Chant du phare": "White Widow", "Tonnerre d'étoiles": "AK-47", "Migration céleste": "Amnesia Haze", "Aurore de poche": "Girl Scout Cookies",
		"Orage de plage": "Gorilla Glue", "Éclair de veille": "Wedding Cake"}
	for k in legacy:
		out = out.replace(k, legacy[k])
	if not out.contains("Brume"):
		return out
	var r1 := RegEx.new()
	r1.compile("Brume « ([^»]+?) »")
	out = r1.sub(out, PRODUCT + " — $1", true)
	out = out.replace("Brume nature", PRODUCT + " nature")
	var by_short := {"Comète": "Purple Haze", "Mouette": "Blue Dream", "Orage": "Sour Diesel", "Phare": "Northern Lights"}
	var r2 := RegEx.new()
	r2.compile("Brume (Comète|Mouette|Orage|Phare)(?:-(Comète|Mouette|Orage|Phare))?")
	var guard := 0
	var m := r2.search(out)
	while m != null and guard < 20:
		guard += 1
		var names: Array = []
		for gi in [1, 2]:
			var g := m.get_string(gi)
			if g != "":
				names.append(by_short.get(g, g))
		out = out.substr(0, m.get_start()) + PRODUCT + " — " + " + ".join(names) + out.substr(m.get_end())
		m = r2.search(out)
	return out.replace("Brume", PRODUCT)


static func quality(ings: Array, care: int) -> int:
	var q := BASE_QUALITY + CARE_BONUS * clampi(care, 0, MAX_CARE)
	for i in ings:
		q += int(INGREDIENTS[i]["bonus"])
	var k := key(ings)
	if PAIRS.has(k):
		q += int(PAIRS[k]["quality"])
	return clampi(q, QUALITY_MIN, 100)


static func price_mult(ings: Array, q: int) -> float:
	# prix : ingrédients (valeur ajoutée) et qualité. Weed nature de qualité 60 = 1,0.
	var m := 1.0
	for i in ings:
		m += float(INGREDIENTS[i]["mult"])
	return m * (0.85 + float(q) / 400.0)


static func effects(ings: Array) -> Array:
	return ings.duplicate()


static func describe(ings: Array) -> String:
	if ings.is_empty():
		return PRODUCT + " nature."
	var out: Array = []
	for i in ings:
		out.append(str(INGREDIENTS[i]["effect"]))
	var k := key(ings)
	if PAIRS.has(k):
		out.append(str(PAIRS[k]["text"]))
	return " ".join(out)


static func absurd(ings: Array) -> bool:
	return ings.size() >= 1
