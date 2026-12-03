extends RefCounted
# Commerces du quartier : achats au comptoir, en dialogue (café, épicerie, boulangerie, pharmacie, librairie).
# Extrait de main.gd ; main garde `_shop_open`, `_shop_dialog` et `_shop_buy` qui délèguent ici.

const Campaign := preload("res://scripts/campaign.gd")
const SessionLog := preload("res://scripts/session_log.gd")

const SHOPS := {
	"cafe": {"text": "Le comptoir sent le café brûlé. Les conversations baissent d'un ton quand tu entres.", "items": [
		{"name": "Un café noir", "price": 3, "fatigue": 25.0, "faim": 5.0},
		{"name": "Un croque-monsieur", "price": 7, "faim": 35.0},
		{"name": "Écouter les conversations", "price": 0, "rumor": true}]},
	"epicerie": {"text": "Des cageots, une caisse enregistreuse, un gérant qui compte la monnaie deux fois.", "items": [
		{"name": "Un sandwich", "price": 5, "faim": 30.0},
		{"name": "Des fruits", "price": 3, "faim": 15.0, "heal": 0.5},
		{"name": "Une boisson énergisante", "price": 4, "fatigue": 30.0}]},
	"boulangerie": {"text": "Odeur de pain chaud. Une file de trois personnes, qui se tait en te voyant.", "items": [
		{"name": "Une baguette", "price": 2, "faim": 20.0},
		{"name": "Un pain au chocolat", "price": 3, "faim": 15.0},
		{"name": "Un jambon-beurre", "price": 5, "faim": 35.0}]},
	"pharmacie": {"text": "Lumière blanche, comptoir en verre. La pharmacienne te regarde un peu trop longtemps.", "items": [
		{"name": "Des vitamines", "price": 8, "fatigue": 20.0},
		{"name": "Des pansements", "price": 6, "heal": 2.0},
		{"name": "Un antidouleur", "price": 10, "heal": 3.0}]},
	"librairie": {"text": "Des piles de livres, une odeur de papier. Le libraire lève à peine les yeux.", "items": [
		{"name": "Un roman noir", "price": 9, "fatigue": 12.0, "collect": "roman_noir"},
		{"name": "Le journal du quartier", "price": 2, "rumor": true, "collect": "journal_quartier"}]},
}
const SHOP_RUMORS := [
	"« Les flics ont fait deux descentes cette semaine, du côté de la gare. »",
	"« Il paraît qu'un gars du quartier s'est fait racketter. Il n'a rien dit à personne. »",
	"« Dylan a de nouveaux amis. Je ne sais pas si c'est bon signe. »",
	"« Quelqu'un a vu un fourgon sans plaques rôder du côté de République. »",
	"« Les loyers montent. Ceux qui ne suivent pas, on ne les revoit plus. »",
	"« Le gérant de l'épicerie dort avec une batte sous le comptoir. Il en parle trop. »",
]


var game: Node
var _name := ""
var _zone := ""


func _init(g: Node) -> void:
	game = g


func open(id: String) -> String:
	var sf: Dictionary = game._storefront(id)
	if sf.is_empty() or not SHOPS.has(str(sf["type"])):
		return ""
	_name = str(sf["name"])
	_zone = str(sf["zone"])
	dialog(str(sf["type"]))
	return "shop"


func dialog(type: String) -> void:
	var d: Dictionary = SHOPS[type]
	var ch: Array = []
	var i := 0
	for it in d["items"]:
		var label := str(it["name"])
		if int(it["price"]) > 0:
			label += " (%d €)" % game.camp.price_with_rep(_zone, int(it["price"]))
		ch.append({"label": label, "do": "shop:%s:%d" % [type, i]})
		i += 1
	ch.append({"label": "Ressortir.", "do": "close"})
	game.open_dialog(_name, "%s Solde : %s." % [str(d["text"]), Campaign.fmt(game.camp.money)], ch)


func buy(type: String, idx: int) -> void:
	if not SHOPS.has(type) or idx < 0 or idx >= (SHOPS[type]["items"] as Array).size():
		return
	var camp = game.camp
	var it: Dictionary = SHOPS[type]["items"][idx]
	var price: int = camp.price_with_rep(_zone, int(it["price"]))
	if price > 0:
		if camp.would_breach(price):
			game.ui.toast("Tu ne peux pas te le permettre sans passer sous ton découvert.", 4.0)
			dialog(type)
			return
		camp.money -= price
		GameSettings.play_sfx("sale")
		game._gain_skill("debrouille")
	if it.has("collect"):
		game._unlock(str(it["collect"]))
	var said := PackedStringArray()
	if it.has("faim"):
		camp.eat(float(it["faim"]))
		said.append("Ton ventre se calme.")
		if game.high.munchies:
			game.high.eat_snack()
			said.append("La fringale est passée.")
	if it.has("fatigue"):
		camp.rest_up(float(it["fatigue"]))
		said.append("Tu te sens un peu moins vidé.")
	if it.has("heal"):
		game.health = minf(game.MAX_HEALTH, game.health + float(it["heal"]))
		game.health_changed.emit(game.health)
		said.append("Tu te sens mieux.")
	if bool(it.get("rumor", false)):
		said.append(SHOP_RUMORS[(game.day + idx * 2 + int(game.minutes / 60.0)) % SHOP_RUMORS.size()])
	if not said.is_empty():
		game.ui.toast(" ".join(said), 6.0)
	game._update_needs()
	SessionLog.write("achat", "%s : %s" % [type, str(it["name"])])
	dialog(type)
