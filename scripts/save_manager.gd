extends Node
# Trois emplacements de sauvegarde JSON dans user://saves.

const SLOT_COUNT := 3
const MAX_NAME := 24

var dir := "user://saves"
var active_slot := 0          # 0 = aucune partie liée à un emplacement
var current_data := {}        # données de la partie en cours (nom, dates, état)
var simulate_error := ""      # utilisé par les tests pour provoquer un échec d'écriture


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--test-sandbox"):
		dir = "user://_test_saves"
	DirAccess.make_dir_recursive_absolute(dir)


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [dir, slot]


func _recover(slot: int) -> void:
	# Coupure entre le retrait de l'ancienne sauvegarde et la pose de la nouvelle : on remet la copie de secours en place.
	var path := slot_path(slot)
	if not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".bak"):
		DirAccess.rename_absolute(path + ".bak", path)


func read_slot(slot: int) -> Dictionary:
	# {"status": "empty" | "ok" | "corrupt", "data": {...}}
	_recover(slot)
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return {"status": "empty", "data": {}}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"status": "corrupt", "data": {}}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("name") or typeof(parsed.get("state")) != TYPE_DICTIONARY:
		return {"status": "corrupt", "data": {}}
	return {"status": "ok", "data": parsed}


func used_count() -> int:
	var n := 0
	for i in range(1, SLOT_COUNT + 1):
		_recover(i)
		if FileAccess.file_exists(slot_path(i)):
			n += 1
	return n


func can_create() -> bool:
	return used_count() < SLOT_COUNT


func is_free(slot: int) -> bool:
	_recover(slot)
	return not FileAccess.file_exists(slot_path(slot))


func default_name(slot: int) -> String:
	return "Partie %d" % slot


func clean_name(raw: String, slot: int) -> String:
	var n := raw.strip_edges().left(MAX_NAME).strip_edges()
	return n if n != "" else default_name(slot)


const DEFAULT_HERO := {"kind": "h", "name": "Alex"}


func new_data(game_name: String, hero: Dictionary = DEFAULT_HERO) -> Dictionary:
	# hero : apparence (« h » / « f ») et prénom choisis à la création du personnage
	var now := Time.get_unix_time_from_system()
	return {
		"version": 1,
		"name": game_name,
		"hero": {"kind": str(hero.get("kind", "h")), "name": str(hero.get("name", "Alex"))},
		"created": now,
		"saved_at": now,
		"playtime": 0.0,
		"fresh": true,
		"health": 10.0,
		"day": 1,
		"minutes": 450.0,
		"inventory": [],
		"selected": 0,
		"picked": [],
		"state": {"money": -50, "stock": 0, "day": 1, "finished": false},
		"camp": {},
		"player": {},
	}


func write_slot(slot: int, data: Dictionary) -> String:
	# Retourne "" si tout va bien, sinon un message d'erreur lisible.
	if slot < 1 or slot > SLOT_COUNT:
		return "Emplacement invalide."
	if simulate_error != "":
		return simulate_error
	data["saved_at"] = Time.get_unix_time_from_system()
	DirAccess.make_dir_recursive_absolute(dir)
	var final_path := slot_path(slot)
	var tmp := final_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "Impossible d'écrire la sauvegarde (%s)." % error_string(FileAccess.get_open_error())
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var check := FileAccess.open(tmp, FileAccess.READ)
	var ok := check != null and typeof(JSON.parse_string(check.get_as_text())) == TYPE_DICTIONARY
	if check != null:
		check.close()
	if not ok:
		DirAccess.remove_absolute(tmp)
		return "La sauvegarde écrite est illisible (disque plein ou protégé ?)."
	# L'ancienne sauvegarde reste valide (en .bak) tant que la nouvelle n'est pas en place.
	var bak := final_path + ".bak"
	if FileAccess.file_exists(final_path):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		var e0 := DirAccess.rename_absolute(final_path, bak)
		if e0 != OK:
			DirAccess.remove_absolute(tmp)
			return "Impossible de remplacer l'ancienne sauvegarde (%s)." % error_string(e0)
	var err := DirAccess.rename_absolute(tmp, final_path)
	if err != OK:
		if FileAccess.file_exists(bak):
			DirAccess.rename_absolute(bak, final_path)
		return "Impossible de finaliser la sauvegarde (%s)." % error_string(err)
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(bak)
	return ""


func snapshot_path(slot: int) -> String:
	return "%s/slot_%d.depart.json" % [dir, slot]


func snapshot(slot: int) -> bool:
	# Copie de la partie juste avant le départ : l'épilogue ne l'écrase jamais.
	var src := slot_path(slot)
	if not FileAccess.file_exists(src):
		return false
	var f := FileAccess.open(src, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var o := FileAccess.open(snapshot_path(slot), FileAccess.WRITE)
	if o == null:
		return false
	o.store_string(text)
	o.close()
	return true


func endings_path() -> String:
	return "user://_test_endings.json" if dir.contains("_test") else "user://endings.json"


func endings_seen() -> Array:
	if not FileAccess.file_exists(endings_path()):
		return []
	var f := FileAccess.open(endings_path(), FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	var out: Array = []
	if typeof(parsed) == TYPE_ARRAY:
		for v in parsed:
			out.append(int(v))
	return out


func record_ending(id: int) -> void:
	var a := endings_seen()
	if not a.has(id):
		a.append(id)
	var f := FileAccess.open(endings_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(a))
		f.close()


func delete_slot(slot: int) -> bool:
	for p in [slot_path(slot), slot_path(slot) + ".tmp", slot_path(slot) + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	return not FileAccess.file_exists(slot_path(slot))


func wipe_all() -> void:
	for i in range(1, SLOT_COUNT + 1):
		delete_slot(i)


func progress_text(data: Dictionary) -> String:
	var st: Dictionary = data.get("state", {})
	if st.get("finished", false):
		return "Terminée (abandon)" if (data.get("camp", {}) as Dictionary).get("debt_end", {}).size() > 0 else "Terminée"
	return "Jour %d" % int(st.get("day", 1))


func summary(data: Dictionary) -> String:
	var st: Dictionary = data.get("state", {})
	var mc: int = int(st["money_c"]) if st.has("money_c") else int(st.get("money", st.get("credits", -50))) * 100
	var neg := mc < 0
	var a := absi(mc)
	var cents := a % 100
	return "%s%d%s €  ·  Weed ×%d  ·  %s" % ["−" if neg else "", a / 100, (",%02d" % cents) if cents != 0 else "", int(st.get("stock", 0)), progress_text(data)]


func format_date(unix: float) -> String:
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var d := Time.get_datetime_dict_from_unix_time(int(unix) + bias * 60)
	return "%02d/%02d/%04d à %02d:%02d" % [d["day"], d["month"], d["year"], d["hour"], d["minute"]]
