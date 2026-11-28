extends Node
# Calibration graphique « Auto » : mesure les images par seconde de la scène 3D affichée derrière le menu
# (la rue de Kerdalu au menu, la vue du joueur en pause) pour chaque préréglage, du plus beau au plus léger, puis retient le
# plus beau qui tient la cible (30 ou 60 FPS). Le limiteur de FPS et la VSync sont neutralisés pendant la mesure
# (sinon on mesurerait le plafond, pas la machine) puis rétablis. Tout est réversible.

signal progress(text: String)
signal finished(result: Dictionary)

const WARMUP_S := 1.0                 # on laisse le temps aux ombres et aux shaders de se compiler
const MEASURE_S := 3.0
const AVG_MARGIN := 1.0               # la moyenne doit atteindre la cible
const LOW_MARGIN := 0.85              # et les 5 % d'images les plus lentes au moins 85 % de la cible

var running := false
var target := 60
var results: Array = []               # [{"quality": i, "name": s, "avg": fps, "low": fps}]
var snapshot := {}
var manual := false                   # tests : les durées d'image sont fournies par feed()
var _order: Array = []
var _i := 0
var _t := 0.0
var _frames: Array = []
var _warm := true
var last_result := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


static func summarize(frames: Array) -> Dictionary:
	# frames : durées d'image en secondes. Retourne la moyenne et le « creux » (5 % d'images les plus lentes) en FPS.
	if frames.is_empty():
		return {"avg": 0.0, "low": 0.0}
	var total := 0.0
	for f in frames:
		total += float(f)
	var sorted: Array = frames.duplicate()
	sorted.sort()
	var n := maxi(1, int(ceil(sorted.size() * 0.05)))
	var worst := 0.0
	for k in range(n):
		worst += float(sorted[sorted.size() - 1 - k])
	return {"avg": float(frames.size()) / total, "low": 1.0 / (worst / float(n))}


static func choose(measures: Array, tgt: int) -> int:
	# measures : du plus beau au plus léger. Retourne l'indice du plus beau préréglage qui tient la cible, ou du plus léger si aucun ne la tient.
	for m in measures:
		if float(m["avg"]) >= tgt * AVG_MARGIN and float(m["low"]) >= tgt * LOW_MARGIN:
			return int(m["quality"])
	return int(measures[measures.size() - 1]["quality"]) if not measures.is_empty() else 0


func start(tgt: int, is_manual := false) -> bool:
	if running or (tgt != 30 and tgt != 60):
		return false
	target = tgt
	manual = is_manual
	snapshot = {"quality": GameSettings.quality, "vsync": GameSettings.vsync, "fps_limit": GameSettings.fps_limit}
	results = []
	if DisplayServer.get_name() == "headless" and not manual:
		last_result = {"ok": false, "reason": "Mesure impossible sans affichage.", "target": target, "measures": [], "quality": GameSettings.quality}
		finished.emit(last_result)
		return false
	_order = range(GameSettings.QUALITY.size() - 1, -1, -1)      # du plus beau (Élevé) au plus léger (Faible)
	_i = 0
	running = true
	_begin_preset()
	Engine.max_fps = 0                                           # limiteur neutralisé pendant la mesure
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	return true


func _begin_preset() -> void:
	_t = 0.0
	_frames = []
	_warm = true
	GameSettings.quality = int(_order[_i])                       # appliqué sans écrire les réglages à chaque essai
	GameSettings.apply_quality()
	progress.emit("Mesure : %s (%d/%d)…" % [GameSettings.QUALITY[int(_order[_i])]["name"], _i + 1, _order.size()])


func _process(delta: float) -> void:
	if running and not manual:
		feed(delta)


func feed(delta: float) -> void:
	if not running:
		return
	_t += delta
	if _warm:
		if _t >= WARMUP_S:
			_warm = false
			_t = 0.0
		return
	_frames.append(delta)
	if _t < MEASURE_S:
		return
	var s := summarize(_frames)
	var q := int(_order[_i])
	results.append({"quality": q, "name": GameSettings.QUALITY[q]["name"], "avg": s["avg"], "low": s["low"]})
	# inutile de mesurer plus léger si ce préréglage tient déjà la cible
	var ok: bool = float(s["avg"]) >= target * AVG_MARGIN and float(s["low"]) >= target * LOW_MARGIN
	_i += 1
	if ok or _i >= _order.size():
		_finish()
	else:
		_begin_preset()


func _restore_limiter() -> void:
	Engine.max_fps = GameSettings.fps_limit if snapshot.is_empty() else int(snapshot["fps_limit"])
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if (snapshot.is_empty() or bool(snapshot["vsync"])) else DisplayServer.VSYNC_DISABLED)


func _finish() -> void:
	running = false
	_restore_limiter()
	var best := choose(results, target)
	var held := false
	for m in results:
		if int(m["quality"]) == best and float(m["avg"]) >= target * AVG_MARGIN and float(m["low"]) >= target * LOW_MARGIN:
			held = true
	GameSettings.set_quality(best)
	last_result = {"ok": held, "quality": best, "target": target, "measures": results.duplicate(true), "previous": int(snapshot["quality"])}
	finished.emit(last_result)


func cancel() -> void:
	# Abandon en cours de mesure : tout est remis comme avant.
	if not running:
		return
	running = false
	_restore_limiter()
	GameSettings.set_quality(int(snapshot["quality"]))
	last_result = {"ok": false, "cancelled": true, "target": target, "measures": results.duplicate(true), "quality": int(snapshot["quality"])}
	finished.emit(last_result)


func revert() -> void:
	# Retour arrière après un résultat : on rétablit le préréglage d'avant.
	if snapshot.is_empty():
		return
	GameSettings.set_quality(int(snapshot["quality"]))


static func describe(r: Dictionary) -> String:
	if r.has("reason"):
		return str(r["reason"])
	if r.get("cancelled", false):
		return "Calibration annulée : réglages inchangés."
	var parts: Array = []
	for m in r["measures"]:
		parts.append("%s : %d FPS (creux %d)" % [m["name"], roundi(float(m["avg"])), roundi(float(m["low"]))])
	var qn: String = GameSettings.QUALITY[int(r["quality"])]["name"]
	var head := ""
	if r["ok"]:
		head = "Préréglage retenu : %s (cible %d FPS tenue)." % [qn, int(r["target"])]
	else:
		head = "Aucun préréglage ne tient %d FPS : %s, le plus léger, est retenu." % [int(r["target"]), qn]
	return "%s Mesures : %s." % [head, " · ".join(parts)]
