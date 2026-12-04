extends Node
# Ambiances sonores réelles (BigSoundBank, CC0) : fond de ville, nuit, pluie, foule de terrasse, marché.
# Les niveaux suivent le quartier, l'heure, la météo, et baissent quand le joueur est à l'intérieur ou à l'abri.
# Chaque couche s'arrête tout à fait quand elle est inaudible (aucun coût).

const DIR := "res://assets/audio/"
const OFF_DB := -60.0
const FADE_DB_PER_S := 14.0

var game: Node
var _layers := {}              # nom -> {"player", "db"}
var _t := 0.0


func setup(g: Node) -> void:
	game = g
	for n in ["ville", "nuit", "pluie", "foule", "marche"]:
		var path: String = DIR + n + ".ogg"
		if not ResourceLoader.exists(path):
			continue
		var st := load(path) as AudioStream
		if st is AudioStreamOggVorbis:
			st = (st as AudioStreamOggVorbis).duplicate()
			(st as AudioStreamOggVorbis).loop = true
		var p := AudioStreamPlayer.new()
		p.stream = st
		p.bus = "Effets"
		p.volume_db = OFF_DB
		add_child(p)
		_layers[n] = {"player": p, "db": OFF_DB, "target": OFF_DB}


static func targets(zone: String, hour: float, raining: bool, indoors: bool, sheltered: bool) -> Dictionary:
	# Niveau voulu (dB) de chaque couche. Pure fonction : testable sans scène.
	var day := hour >= 7.0 and hour < 21.0
	var t := {"ville": OFF_DB, "nuit": OFF_DB, "pluie": OFF_DB, "foule": OFF_DB, "marche": OFF_DB}
	if zone == "montpellier" or zone == "":
		return t
	match zone:
		"gares":
			t["ville"] = -15.0 if day else -26.0
		"republique":
			t["ville"] = -17.0 if day else -26.0
		"cdg":
			t["ville"] = -20.0 if day else -28.0
			if hour >= 12.0 and hour < 17.0:
				t["marche"] = -14.0
			elif hour >= 17.0 and hour < 22.5:
				t["foule"] = -22.0
		"sainte_anne":
			t["ville"] = -22.0 if day else -30.0
			if hour >= 11.0 and hour < 23.0:
				t["foule"] = -20.0
	if not day:
		t["nuit"] = -17.0
	if raining:
		t["pluie"] = -28.0 if (indoors or sheltered) else -16.0
	if indoors:
		for k in ["ville", "nuit", "foule", "marche"]:
			if float(t[k]) > OFF_DB:
				t[k] = float(t[k]) - 14.0         # étouffé par les murs
	return t


func _indoors() -> bool:
	var gp: Vector3 = game.player.global_position
	if game.in_appart():
		return true
	for p in game.world.map_pois:
		var r: Rect2 = p["inside"]
		if r.size != Vector2.ZERO and r.has_point(Vector2(gp.x, gp.z)):
			return true
	return false


func _sheltered() -> bool:
	var gp: Vector3 = game.player.global_position
	for s in game.world.rain_shelters:
		if (s[0] as Rect2).has_point(Vector2(gp.x, gp.z)):
			return true
	return false


func _process(delta: float) -> void:
	if game == null or game.player == null or _layers.is_empty():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		var silent: bool = game.finished or game.epilogue
		var raining: bool = game.world.rain != null and game.world.rain.emitting
		var tg := targets("" if silent else str(game.zone), float(game.minutes) / 60.0, raining, _indoors(), _sheltered())
		for n in _layers:
			_layers[n]["target"] = float(tg[n])
	for n in _layers:
		var l: Dictionary = _layers[n]
		var db := move_toward(float(l["db"]), float(l["target"]), FADE_DB_PER_S * delta)
		l["db"] = db
		var p: AudioStreamPlayer = l["player"]
		if db <= OFF_DB + 0.5 and float(l["target"]) <= OFF_DB + 0.5:
			if p.playing:
				p.stop()
			continue
		p.volume_db = db
		if not p.playing:
			p.play(randf() * maxf(0.0, p.stream.get_length() - 1.0))
