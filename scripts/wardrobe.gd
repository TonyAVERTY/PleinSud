extends RefCounted
# Garde-robe : catalogue du magasin de vêtements de Sainte-Anne, tenue par défaut, aides de lecture.
# Les prix sont en euros entiers (de 5 € à 10 000 €). Les vêtements sont purement esthétiques.

const SLOTS := ["haut", "bas", "tete", "pieds"]
const SLOT_NAMES := {"haut": "Hauts", "bas": "Bas", "tete": "Couvre-chefs", "pieds": "Chaussures"}

# style : forme particulière (manteau long, costume, casquette, chapeau…) ; color : teinte principale ; accent : détail
const ITEMS := {
	# --- hauts
	"veste_marine": {"name": "Veste marine (celle de départ)", "slot": "haut", "price": 0, "color": Color(0.24, 0.3, 0.42), "style": "", "accent": Color(0.2, 0.24, 0.32)},
	"tshirt_blanc": {"name": "T-shirt blanc", "slot": "haut", "price": 5, "color": Color(0.9, 0.9, 0.88), "style": "court", "accent": Color(0.8, 0.8, 0.78)},
	"mariniere": {"name": "Marinière", "slot": "haut", "price": 14, "color": Color(0.85, 0.87, 0.9), "style": "raye", "accent": Color(0.16, 0.24, 0.42)},
	"sweat_gris": {"name": "Sweat gris à capuche", "slot": "haut", "price": 35, "color": Color(0.46, 0.47, 0.5), "style": "", "accent": Color(0.38, 0.39, 0.42)},
	"chemise_lin": {"name": "Chemise en lin", "slot": "haut", "price": 48, "color": Color(0.82, 0.76, 0.62), "style": "", "accent": Color(0.7, 0.64, 0.5)},
	"veste_jean": {"name": "Veste en jean", "slot": "haut", "price": 80, "color": Color(0.27, 0.38, 0.56), "style": "", "accent": Color(0.2, 0.3, 0.46)},
	"blouson_cuir": {"name": "Blouson en cuir", "slot": "haut", "price": 240, "color": Color(0.12, 0.09, 0.08), "style": "", "accent": Color(0.2, 0.15, 0.12)},
	"manteau_laine": {"name": "Manteau long en laine", "slot": "haut", "price": 650, "color": Color(0.32, 0.27, 0.22), "style": "long", "accent": Color(0.25, 0.2, 0.17)},
	"costume_mesure": {"name": "Costume sur mesure", "slot": "haut", "price": 10000, "color": Color(0.1, 0.11, 0.16), "style": "costume", "accent": Color(0.8, 0.7, 0.35)},
	# --- bas
	"jean_sombre": {"name": "Jean sombre (celui de départ)", "slot": "bas", "price": 0, "color": Color(0.13, 0.15, 0.22), "style": "", "accent": Color(0.1, 0.1, 0.14)},
	"short_toile": {"name": "Short en toile", "slot": "bas", "price": 9, "color": Color(0.7, 0.62, 0.45), "style": "short", "accent": Color(0.6, 0.52, 0.36)},
	"jean_brut": {"name": "Jean brut", "slot": "bas", "price": 28, "color": Color(0.2, 0.3, 0.5), "style": "", "accent": Color(0.16, 0.24, 0.42)},
	"cargo_kaki": {"name": "Pantalon cargo kaki", "slot": "bas", "price": 45, "color": Color(0.34, 0.37, 0.24), "style": "", "accent": Color(0.28, 0.3, 0.2)},
	"chino_sable": {"name": "Chino sable", "slot": "bas", "price": 70, "color": Color(0.74, 0.66, 0.5), "style": "", "accent": Color(0.64, 0.56, 0.42)},
	"pantalon_costume": {"name": "Pantalon de costume", "slot": "bas", "price": 380, "color": Color(0.12, 0.13, 0.18), "style": "", "accent": Color(0.2, 0.2, 0.26)},
	"jean_japonais": {"name": "Jean japonais (denim sélvedge)", "slot": "bas", "price": 1200, "color": Color(0.1, 0.16, 0.34), "style": "", "accent": Color(0.8, 0.3, 0.25)},
	# --- couvre-chefs
	"bonnet_noir": {"name": "Bonnet noir (celui de départ)", "slot": "tete", "price": 0, "color": Color(0.1, 0.1, 0.12), "style": "bonnet", "accent": Color(0.1, 0.1, 0.12)},
	"nu_tete": {"name": "Tête nue", "slot": "tete", "price": 0, "color": Color(0.2, 0.15, 0.1), "style": "aucun", "accent": Color(0.2, 0.15, 0.1)},
	"casquette_rouge": {"name": "Casquette rouge", "slot": "tete", "price": 15, "color": Color(0.7, 0.14, 0.14), "style": "casquette", "accent": Color(0.5, 0.1, 0.1)},
	"bonnet_moutarde": {"name": "Bonnet moutarde", "slot": "tete", "price": 22, "color": Color(0.82, 0.62, 0.15), "style": "bonnet", "accent": Color(0.7, 0.5, 0.1)},
	"chapeau_feutre": {"name": "Chapeau en feutre", "slot": "tete", "price": 90, "color": Color(0.28, 0.24, 0.2), "style": "chapeau", "accent": Color(0.1, 0.1, 0.1)},
	"panama": {"name": "Panama", "slot": "tete", "price": 160, "color": Color(0.88, 0.8, 0.6), "style": "chapeau", "accent": Color(0.12, 0.12, 0.14)},
	# --- chaussures
	"baskets_noires": {"name": "Baskets noires (celles de départ)", "slot": "pieds", "price": 0, "color": Color(0.1, 0.1, 0.1), "style": "", "accent": Color(0.8, 0.8, 0.8)},
	"baskets_toile": {"name": "Baskets en toile", "slot": "pieds", "price": 18, "color": Color(0.8, 0.78, 0.7), "style": "", "accent": Color(0.9, 0.9, 0.9)},
	"baskets_blanches": {"name": "Baskets blanches de marque", "slot": "pieds", "price": 120, "color": Color(0.93, 0.93, 0.95), "style": "", "accent": Color(0.2, 0.2, 0.22)},
	"bottes_cuir": {"name": "Bottines en cuir", "slot": "pieds", "price": 340, "color": Color(0.3, 0.17, 0.1), "style": "botte", "accent": Color(0.2, 0.12, 0.08)},
	"richelieus": {"name": "Richelieus cousus main", "slot": "pieds", "price": 900, "color": Color(0.16, 0.08, 0.05), "style": "", "accent": Color(0.3, 0.2, 0.12)},
}

const DEFAULT_WORN := {"haut": "veste_marine", "bas": "jean_sombre", "tete": "bonnet_noir", "pieds": "baskets_noires"}


static func default_owned() -> Array:
	var out: Array = []
	for id in ITEMS:
		if int(ITEMS[id]["price"]) == 0:
			out.append(id)
	return out


static func ids_in(slot: String) -> Array:
	var out: Array = []
	for id in ITEMS:
		if ITEMS[id]["slot"] == slot:
			out.append(id)
	out.sort_custom(func(a, b): return int(ITEMS[a]["price"]) < int(ITEMS[b]["price"]))
	return out


# Ce que la tenue dit de toi (hors tenue de départ, neutre) : les vêtements ont des effets concrets.
const TAGS := {
	"discret": ["sweat_gris", "cargo_kaki", "blouson_cuir", "bonnet_moutarde"],      # on se fond dans le décor
	"respect": ["chemise_lin", "manteau_laine", "costume_mesure", "pantalon_costume", "chapeau_feutre", "panama", "richelieus", "bottes_cuir"],
	"suspect": ["casquette_rouge", "short_toile", "baskets_blanches"],               # ce qui attire l'œil des agents
}


static func tag_count(worn: Dictionary, tag: String) -> int:
	var n := 0
	for s in worn:
		if (TAGS[tag] as Array).has(str(worn[s])):
			n += 1
	return n


static func price_of(id: String) -> int:
	return int(ITEMS[id]["price"]) if ITEMS.has(id) else 0


static func name_of(id: String) -> String:
	return str(ITEMS[id]["name"]) if ITEMS.has(id) else id


static func min_price() -> int:
	var m := 1 << 30
	for id in ITEMS:
		var p := int(ITEMS[id]["price"])
		if p > 0:
			m = mini(m, p)
	return m


static func max_price() -> int:
	var m := 0
	for id in ITEMS:
		m = maxi(m, int(ITEMS[id]["price"]))
	return m


static func clean_worn(w: Variant) -> Dictionary:
	# Tenue valide : un article connu par emplacement, sinon l'article de départ.
	var out: Dictionary = DEFAULT_WORN.duplicate()
	if typeof(w) == TYPE_DICTIONARY:
		for s in SLOTS:
			var id := str(w.get(s, ""))
			if ITEMS.has(id) and ITEMS[id]["slot"] == s:
				out[s] = id
	return out
