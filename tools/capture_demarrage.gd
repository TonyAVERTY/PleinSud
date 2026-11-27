extends SceneTree
# Génère l'image de démarrage (assets/ui/demarrage.png) à partir de l'écran de chargement lui-même,
# pour que l'un prenne le relais de l'autre sans saut visuel.
# Usage (fenêtre réelle, pas en headless) :
#   Godot --path . -s res://tools/capture_demarrage.gd
# Rendu hors écran en 1920x1080 (mise en page de base 1280x720, comme le jeu).

const OUT := "res://assets/ui/demarrage.png"

var _n := 0
var _vp: SubViewport


func _initialize() -> void:
	var Loader: GDScript = load("res://scripts/chargement.gd")
	var ov: CanvasLayer = Loader.Overlay.new()
	ov.splash = true
	_vp = SubViewport.new()
	_vp.size = Vector2i(1920, 1080)
	_vp.size_2d_override = Vector2i(1280, 720)
	_vp.size_2d_override_stretch = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_vp.add_child(ov)


func _process(_delta: float) -> bool:
	_n += 1
	if _n < 12:
		return false
	var img := _vp.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err := img.save_png(ProjectSettings.globalize_path(OUT))
	print("capture %dx%d -> %s (%s)" % [img.get_width(), img.get_height(), OUT, error_string(err)])
	return true
