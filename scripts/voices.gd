extends RefCounted
# Voix des dialogues de l'histoire : chaque réplique dite par un personnage peut avoir son fichier audio
# res://assets/voices/<voix>_<empreinte>.mp3 (généré par tools/voices/generate_voices.py).
# L'empreinte vient du texte réellement prononcé : prénom du joueur retiré, accords résolus selon le héros,
# seule la parole entre « » est gardée (sans les répliques du joueur ni la mouette).
# Sans fichier, la réplique reste sous-titrée : rien ne casse.

const DIR := "res://assets/voices/"

# interlocuteur affiché -> voix (le plus long préfixe l'emporte). Toute personne qui parle a une voix.
const SPEAKERS := {
	"Yanis": "yanis", "Yanis t'appelle": "", "Message vocal · Yanis": "yanis", "Montpellier": "yanis", "La voiture de Yanis": "yanis",
	"Le balcon": "yanis", "La plage": "yanis", "La terrasse": "yanis",
	"Malo": "malo", "Une page de carnet": "malo",
	"Nino": "nino", "Inès": "ines", "Loïc": "loic", "Maryse": "maryse",
	"Arrestation": "police", "Contrôle de police": "police", "Patrouille": "police", "Policier": "police", "Audition": "police", "Fouille": "police",
	# clients, commerçants, passants : voix d'homme ou de femme
	"Théo": "homme", "Yoann": "homme", "Ruben": "homme", "Gaspard": "homme", "Numéro inconnu": "homme", "Inconnu": "homme",
	"Commerçant": "homme", "Vendeur": "homme", "M. Kerbrat": "ancien", "Passant": "homme", "Dylan": "homme",
	"Nora": "femme", "Léna": "femme", "Sam": "femme", "Roxane": "femme", "Pharmacienne": "femme", "Vendeuse": "femme", "Passante": "femme",
}
# moments qui font avancer l'histoire : ils passent en cinématique (avec ou sans voix)
const STORY := ["Yanis", "Message vocal · Yanis", "Montpellier", "La voiture de Yanis", "Le balcon", "La plage", "La terrasse",
	"Malo", "Une page de carnet", "Nino", "Inès", "Loïc", "Arrestation", "Contrôle de police", "Patrouille", "Audition", "Fouille",
	"Braquage", "Yanis t'appelle"]
const NOT_STORY := ["Loïc · ", "Nino · ", "Inès · ", "Malo · "]       # simple échange avec un client ou un ami (pas un moment de l'histoire)

static var _gender_re: RegEx
static var _capture_path := "?"


static func voice_of(speaker: String) -> String:
	var best := ""
	var voice := ""
	for k in SPEAKERS:
		if speaker.begins_with(k) and k.length() > best.length():
			best = k
			voice = SPEAKERS[k]
	return voice


static func is_story(speaker: String) -> bool:
	for k in NOT_STORY:
		if speaker.begins_with(k):
			return false
	for k in STORY:
		if speaker.begins_with(k):
			return true
	return false


static func speaker_of_line(text: String) -> String:
	# « Nom : « … » » en tête d'une ligne affichée (toast) : qui parle. « » si ce n'est pas une réplique.
	var i := text.find(" : «")
	if i <= 0 or i > 40 or text.substr(0, i).contains("\n"):
		return ""
	var who := text.substr(0, i).strip_edges()
	return "" if who == "Toi" else who


static func spoken(text: String, kind: String) -> String:
	# Ce que le personnage dit vraiment : la partie entre « », sans les répliques du joueur (« Toi : »).
	var t := text
	var gull := t.find("  (Une mouette")
	if gull >= 0:
		t = t.substr(0, gull)
	for pat in [", {prenom}", "{prenom}, ", " {prenom}", "{prenom}"]:
		t = t.replace(pat, "")
	if _gender_re == null:
		_gender_re = RegEx.new()
		_gender_re.compile("\\{([^|{}]*)\\|([^{}]*)\\}")
	t = _gender_re.sub(t, "$1" if kind != "f" else "$2", true)
	if not "«" in t:
		return t.strip_edges()
	var parts: Array = []
	var depth := 0
	var start := 0
	for i in range(t.length()):
		var ch := t[i]
		if ch == "«":
			if depth == 0:
				start = i
			depth += 1
		elif ch == "»" and depth > 0:
			depth -= 1
			if depth == 0:
				var before := t.substr(maxi(0, start - 8), start - maxi(0, start - 8))
				if not before.contains("Toi :"):
					parts.append(t.substr(start + 1, i - start - 1).strip_edges())
	return " ".join(parts).strip_edges()


static func key(voice: String, text: String) -> String:
	return "%s_%s" % [voice, text.md5_text().substr(0, 12)]


static func path(k: String) -> String:
	return DIR + k + ".mp3"


static func stream(k: String) -> AudioStream:
	var p := path(k)
	return load(p) as AudioStream if ResourceLoader.exists(p) else null


static func _variable(text: String) -> bool:
	# une somme, un nombre d'unités ou un jour changent d'une partie à l'autre : pas de voix figée pour eux
	for ch in text:
		if ch == "€" or (ch >= "0" and ch <= "9"):
			return true
	return false


static func capture(k: String, voice: String, text: String) -> void:
	# --voice-capture=<fichier.json> : chaque réplique dite est ajoutée au manifeste (pour générer les voix).
	if _capture_path == "?":
		_capture_path = ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--voice-capture="):
				_capture_path = a.trim_prefix("--voice-capture=")
	if _capture_path == "" or text == "" or _variable(text):
		return
	var data := {}
	if FileAccess.file_exists(_capture_path):
		var prev: Variant = JSON.parse_string(FileAccess.get_file_as_string(_capture_path))
		if typeof(prev) == TYPE_DICTIONARY:
			data = prev
	data[k] = {"voice": voice, "text": text}
	var f := FileAccess.open(_capture_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t", true))
