extends RefCounted
# Faim et fatigue : avertissements, ralentissement, perte de forces à jeun (jamais mortelle), jauges du HUD.
# Extrait de main.gd ; main garde un `_update_needs()` qui délègue ici.

const Balance := preload("res://scripts/balance.gd")

var game: Node
var _starve_t := 0.0
var _shown := ""
var _warned := {"faim": false, "fatigue": false}


func _init(g: Node) -> void:
	game = g


func update() -> void:
	if not game.extras_enabled or game.finished or game.epilogue or game.player == null:
		return
	var camp = game.camp
	var faim := float(camp.needs["faim"])
	var fat := float(camp.needs["fatigue"])
	var key := "%d/%d" % [int(ceil(faim / 20.0)), int(ceil(fat / 20.0))]
	if key != _shown:
		_shown = key
		game.ui.set_needs(faim, fat)
	game.player.needs_mult = (0.88 if faim < Balance.NEED_CRITICAL else 1.0) * (0.85 if fat < Balance.NEED_CRITICAL else 1.0)
	for n in ["faim", "fatigue"]:
		var v := float(camp.needs[n])
		if v < Balance.NEED_LOW and not bool(_warned[n]):
			_warned[n] = true
			game.ui.toast("Tu as faim : une boulangerie, une épicerie, un café…" if n == "faim" else "La fatigue te rattrape : un café, des vitamines, ou rentre te reposer.", 6.0)
		elif v >= Balance.NEED_LOW + 10.0:
			_warned[n] = false
	if faim <= 0.0 and not game.busy and not game._menus_open():
		_starve_t += 0.5                       # ce rappel tombe deux fois par seconde réelle = une demi-minute de jeu
		if _starve_t >= Balance.STARVE_MINUTES:
			_starve_t = 0.0
			if game.health > 1.0:
				game.health = maxf(1.0, game.health - 0.5)
				game.health_changed.emit(game.health)
				game.ui.toast("Le ventre vide te fait tourner la tête. Tu perds des forces.", 4.0)
	else:
		_starve_t = 0.0
