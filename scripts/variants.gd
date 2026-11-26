extends RefCounted
# Ingrédients imaginaires, mélanges et règles fictives. Tout est réglable ici.

const INGREDIENTS := {
	"comete": {"name": "Poussière de comète", "short": "Comète", "cost": 15, "bonus": 5, "mult": 0.15,
		"effect": "Une traînée d'étoiles te suit pendant 20 minutes."},
	"mouette": {"name": "Écho de mouette", "short": "Mouette", "cost": 12, "bonus": 5, "mult": 0.10,
		"effect": "Une mouette invisible répond à certaines répliques."},
	"orage": {"name": "Sucre d'orage", "short": "Orage", "cost": 18, "bonus": 8, "mult": 0.20,
		"effect": "De petits éclairs jaillissent de tes doigts."},
	"phare": {"name": "Mousse de phare", "short": "Phare", "cost": 14, "bonus": 5, "mult": 0.12,
		"effect": "Une lueur douce t'accompagne dans le noir."},
}

# règles fictives de mélange : paire triée "a+b" -> effet sur la qualité et nom de la variante
const PAIRS := {
	"mouette+phare": {"name": "Chant du phare", "quality": 10, "text": "La mouette et le phare s'accordent : un chant doux résonne."},
	"comete+orage": {"name": "Tonnerre d'étoiles", "quality": -10, "text": "Instable : des étoiles explosent en petit tonnerre."},
	"comete+mouette": {"name": "Migration céleste", "quality": 4, "text": "Les mouettes suivent la traînée d'étoiles."},
	"comete+phare": {"name": "Aurore de poche", "quality": 8, "text": "Une aurore minuscule danse autour du flacon."},
	"mouette+orage": {"name": "Orage de plage", "quality": -4, "text": "Les éclairs font crier les mouettes."},
	"orage+phare": {"name": "Éclair de veille", "quality": 6, "text": "Des éclairs lents, comme un phare qui hésite."},
}

const PRODUCT := "Weed"            # nom du produit affiché partout
const BASE_QUALITY := 60
const CARE_BONUS := 10          # par arrosage
const MAX_CARE := 3
const QUALITY_MIN := 20


static func key(ings: Array) -> String:
	var a: Array = ings.duplicate()
	a.sort()
	return "+".join(a)


static func name_of(ings: Array) -> String:
	# « Weed » pour la nature, « Weed — Poussière de comète » pour une variante.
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
	if not t.contains("Brume"):
		return t
	var out := t
	var r1 := RegEx.new()
	r1.compile("Brume « ([^»]+?) »")
	out = r1.sub(out, PRODUCT + " — $1", true)
	out = out.replace("Brume nature", PRODUCT + " nature")
	var by_short := {}
	for i in INGREDIENTS:
		by_short[INGREDIENTS[i]["short"]] = INGREDIENTS[i]["name"]
	var r2 := RegEx.new()
	r2.compile("Brume ([A-ZÉ][a-zéèêàç]+)(?:-([A-ZÉ][a-zéèêàç]+))?")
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
