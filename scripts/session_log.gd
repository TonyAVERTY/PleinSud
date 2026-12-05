extends RefCounted
# Journal de session local : un fichier texte dans le dossier de données du jeu (user://session_log.txt).
# Rien n'est envoyé sur internet. Il sert à voir où l'on joue, combien de temps, et ce qui s'est passé au démarrage.
# Les tests (--test-sandbox) écrivent dans un fichier séparé pour ne pas mêler les données.

const MAX_BYTES := 200000


static func _path() -> String:
	return "user://_test_session_log.txt" if OS.get_cmdline_user_args().has("--test-sandbox") else "user://session_log.txt"


static func write(kind: String, text := "") -> void:
	var path := _path()
	var f: FileAccess
	if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).length() > MAX_BYTES:
		f = FileAccess.open(path, FileAccess.WRITE)          # fichier trop gros : on repart de zéro
	else:
		f = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s | %s | %s" % [Time.get_datetime_string_from_system(), kind, text])
	f.close()
