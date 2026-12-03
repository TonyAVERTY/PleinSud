class_name WorldSounds
extends Node
# Sons placés dans la rue, à l'endroit de l'action visible : auvent qu'on replie, cagettes, roulettes du diable,
# conversation qui s'éloigne, applaudissements qui partent du premier rang.
#
# Chaque son est synthétisé (AudioGen). Si un fichier res://assets/audio/<nom>.ogg (ou .wav) existe, il le remplace :
# on peut ainsi passer à de vrais enregistrements sans toucher au code.

const AudioGen := preload("res://scripts/audio_gen.gd")
const DIR := "res://assets/audio/"
const SYNTH := {
	"rideau": "shutter", "cagette": "crate", "roulettes": "wheels",
	"murmure": "murmur", "murmure_b": "murmur_b", "applaudissements": "applause",
}

var game: Node
var log: Array = []                 # {"id", "pos", "t"} : ce qui a été joué (lu par les tests)
var _cache := {}
var _follow: Array = []             # {"p": lecteur, "node": suivi, "until": Callable, "t": restant, "fade": durée du fondu}
var _clock := 0.0


func setup(g: Node) -> void:
	game = g


func stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var s: AudioStream = null
	for ext in [".ogg", ".wav"]:
		if ResourceLoader.exists(DIR + id + ext):
			s = load(DIR + id + ext)
			if id in ["roulettes", "murmure", "murmure_b"]:
				if s is AudioStreamOggVorbis:
					(s as AudioStreamOggVorbis).loop = true
				elif s is AudioStreamWAV:
					var wv := s as AudioStreamWAV
					wv.loop_mode = AudioStreamWAV.LOOP_FORWARD
					wv.loop_begin = 0
					wv.loop_end = int(wv.get_length() * wv.mix_rate)
			break
	if s == null:
		match str(SYNTH.get(id, "")):
			"shutter": s = AudioGen.shutter()
			"crate": s = AudioGen.crate()
			"wheels": s = AudioGen.wheels()
			"murmur": s = AudioGen.murmur(5, true)
			"murmur_b": s = AudioGen.murmur(9, false)
			"applause": s = AudioGen.applause(16000, 4.0)
	_cache[id] = s
	return s


func is_file(id: String) -> bool:
	# vrai si ce son vient d'un fichier (et pas de la synthèse)
	return ResourceLoader.exists(DIR + id + ".ogg") or ResourceLoader.exists(DIR + id + ".wav")


func _player(id: String, db: float, size: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Effets"
	p.stream = stream(id)
	p.volume_db = db
	p.unit_size = size
	p.max_distance = size * 9.0
	p.attenuation_filter_cutoff_hz = 6000.0       # de loin, le son s'assourdit
	return p


func play_at(id: String, pos: Vector3, db := 0.0, delay := 0.0, size := 4.0) -> void:
	# son ponctuel à un endroit fixe ; delay en secondes (les applaudissements partent du premier rang)
	if game == null or stream(id) == null:
		return
	var p := _player(id, db, size)
	game.world.add_child(p)
	p.global_position = pos
	log.append({"id": id, "pos": pos, "t": _clock + delay})
	p.finished.connect(p.queue_free)
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(func():
			if is_instance_valid(p):
				p.play())
	else:
		p.play()


func attach(id: String, node: Node3D, db := 0.0, until := Callable(), max_secs := 30.0, fade := 1.5, size := 4.0, offset := Vector3(0, 1.0, 0)) -> AudioStreamPlayer3D:
	# son qui suit quelqu'un (roulettes, conversation) jusqu'à ce que `until` renvoie vrai, puis s'éteint en fondu
	if game == null or node == null or stream(id) == null:
		return null
	var p := _player(id, db, size)
	node.add_child(p)
	p.position = offset
	p.play()
	log.append({"id": id, "pos": node.global_position, "t": _clock, "node": str(node.name)})
	_follow.append({"p": p, "until": until, "t": max_secs, "fade": fade, "db": db, "f": -1.0})
	return p


func stop(p: AudioStreamPlayer3D, fade := 1.0) -> void:
	for f in _follow:
		if f["p"] == p and float(f["f"]) < 0.0:
			f["fade"] = fade
			f["f"] = fade


func following(id: String) -> int:
	var n := 0
	for f in _follow:
		if is_instance_valid(f["p"]) and (f["p"] as AudioStreamPlayer3D).stream == stream(id) and float(f["f"]) < 0.0:
			n += 1
	return n


func _process(delta: float) -> void:
	_clock += delta
	for i in range(_follow.size() - 1, -1, -1):
		var f: Dictionary = _follow[i]
		var p = f["p"]                                   # volontairement sans type : le lecteur peut avoir été libéré avec son porteur
		if not is_instance_valid(p):
			_follow.remove_at(i)
			continue
		if float(f["f"]) < 0.0:
			f["t"] = float(f["t"]) - delta
			var done: bool = float(f["t"]) <= 0.0
			var u: Callable = f["until"]
			if not done and u.is_valid():
				done = bool(u.call())
			if done:
				f["f"] = float(f["fade"])
			continue
		f["f"] = float(f["f"]) - delta
		var k := clampf(float(f["f"]) / maxf(float(f["fade"]), 0.01), 0.0, 1.0)
		p.volume_db = float(f["db"]) + linear_to_db(maxf(k, 0.001))
		if float(f["f"]) <= 0.0:
			p.queue_free()
			_follow.remove_at(i)
