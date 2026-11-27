extends SceneTree
# Génère l'image de démarrage (assets/ui/demarrage.png) à partir de l'écran de chargement lui-même,
# pour que l'un prenne le relais de l'autre sans saut visuel.
# Usage (fenêtre réelle, pas en headless) :
#   Godot --path . -s res://tools/capture_demarrage.gd
#   (ajouter « -- --etat=chargement --sortie=chemin.png » pour un aperçu de l'écran en cours de chargement)
# Rendu hors écran en 1920x1080 (mise en page de base 1280x720, comme le jeu).

const OUT := "res://assets/ui/demarrage.png"

var _n := 0
var _out := ""
var _vp: SubViewport


func _initialize() -> void:
	var Loader: GDScript = load("res://scripts/chargement.gd")
	var ov: CanvasLayer = Loader.Overlay.new()
	var etat := "demarrage"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--etat="):
			etat = a.get_slice("=", 1)
		elif a.begins_with("--sortie="):
			_out = a.get_slice("=", 1)
	ov.splash = etat == "demarrage"
	if not ov.splash:
		ov.target = 0.42
		ov.shown = 0.42
		ov.status = "Rennes se construit sous la pluie"
	_vp = SubViewport.new()
	_vp.size = Vector2i(1920, 1080)
	_vp.size_2d_override = Vector2i(1280, 720)
	_vp.size_2d_override_stretch = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_vp.add_child(ov)


func _process(_delta: float) -> bool:
	_n += 1
	if _n < 40:
		return false
	var img := _vp.get_texture().get_image()
	var path := _out if _out != "" else ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	print("capture %dx%d -> %s (%s)" % [img.get_width(), img.get_height(), path, error_string(err)])
	return true
