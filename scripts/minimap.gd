extends Control
# Plan d'un quartier (minicarte du HUD et carte agrandie) : passages praticables mesurés sur le décor,
# portes des lieux, bouches de métro, position et orientation du joueur, itinéraire vers le repère suivi.
# Nord (−z) en haut, plan fixe : le marqueur tourne avec le joueur.

const Style := preload("res://scripts/style.gd")
const MapPlan := preload("res://scripts/map_plan.gd")

var game: Node                 # scène principale (main.gd)
var big := false               # carte agrandie : noms des lieux, sélection
var selected := ""             # lieu sélectionné dans la carte agrandie
var scale_px := 1.0            # pixels par mètre (calculé)
var _off := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func plan() -> MapPlan:
	return game.map_plan(game.zone) if game != null else null


func to_px(p: Vector3) -> Vector2:
	var pl := plan()
	if pl == null:
		return Vector2.ZERO
	return _off + Vector2(p.x - pl.origin.x - pl.rect.position.x, p.z - pl.origin.z - pl.rect.position.y) * scale_px


func _icon(kind: String, id: String) -> String:
	match kind:
		"home":
			return "home"
		"metro":
			return "train"
		"service":
			return "shield"
	match id:
		"graineterie":
			return "plant"
		"vetements":
			return "shirt"
		"laverie":
			return "refresh"
	return "map-pin"


func _draw() -> void:
	if game == null:
		return
	var pl := plan()
	draw_rect(Rect2(Vector2.ZERO, size), Style.BG_SUNKEN, true)
	if pl == null:
		return
	scale_px = minf(size.x / pl.rect.size.x, size.y / pl.rect.size.y)
	var map_size := pl.rect.size * scale_px
	_off = (size - map_size) * 0.5
	draw_texture_rect(pl.texture, Rect2(_off, map_size), false)
	var k := clampf(scale_px / 6.0, 0.8, 2.2)
	var font := Style.body_font(true)
	var ifont := Style.icon_font()
	# itinéraire vers le repère suivi (dans ce quartier : chemin praticable ; ailleurs : jusqu'à la bouche de métro)
	var pts: PackedVector3Array = game.map_route_points()
	if pts.size() >= 2:
		var line := PackedVector2Array()
		for p in pts:
			line.append(to_px(p))
		draw_polyline(line, Color(0, 0, 0, 0.6), 5.0 * k, true)
		draw_polyline(line, Style.ACCENT, 3.0 * k, true)
	# lieux
	var target: String = game.camp.map_target
	var placed: Array = []          # étiquettes déjà posées : on évite qu'elles se recouvrent
	for p in game.map_pois_here():
		var c := to_px(p["door"])
		var is_t: bool = p["id"] == target or game.map_target_leg_poi() == p["id"]
		var is_sel: bool = big and p["id"] == selected
		var r := 8.0 * k
		var bg := Style.ACCENT if is_t else (Style.LINE_A if p["kind"] == "metro" else Style.BG_RAISED)
		if is_t and not GameSettings.reduce_motion:
			draw_arc(c, r + (3.0 + 2.0 * sin(_t * 4.0)) * k, 0.0, TAU, 28, Style.ACCENT, 2.0, true)
		draw_circle(c, r + 1.5, Color(0, 0, 0, 0.75))
		draw_circle(c, r, bg)
		if is_sel:
			draw_arc(c, r + 4.0 * k, 0.0, TAU, 28, Style.TEXT, 2.0, true)
		var ic := Style.icon_char(_icon(p["kind"], p["id"]))
		var isz := int(round(11 * k))
		var iw := ifont.get_string_size(ic, HORIZONTAL_ALIGNMENT_LEFT, -1, isz)
		draw_string(ifont, c + Vector2(-iw.x * 0.5, isz * 0.38), ic, HORIZONTAL_ALIGNMENT_LEFT, -1, isz, Style.BG_DEEP if (is_t or p["kind"] == "metro") else Style.TEXT)
		if big or is_t:
			var nm: String = p["name"]
			var fs := int(round(12 * k)) if big else 13
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var tp := Vector2.ZERO
			for cand in [Vector2(-tw * 0.5, -r - 5.0), Vector2(-tw * 0.5, r + fs + 4.0), Vector2(r + 5.0, fs * 0.35), Vector2(-tw - r - 5.0, fs * 0.35)]:
				tp = c + cand
				tp.x = clampf(tp.x, 2.0, size.x - tw - 2.0)
				tp.y = clampf(tp.y, fs + 2.0, size.y - 3.0)
				var lr := Rect2(tp - Vector2(0, fs), Vector2(tw, fs + 3.0))
				if not placed.any(func(o): return (o as Rect2).intersects(lr)):
					break
			placed.append(Rect2(tp - Vector2(0, fs), Vector2(tw, fs + 3.0)))
			draw_string_outline(font, tp, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
			draw_string(font, tp, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.ACCENT if is_t else Style.TEXT)
	# joueur : flèche dans le sens du regard
	var pp: Vector3 = game.player.global_position
	var c0 := to_px(pp)
	var yaw: float = game.player.rotation.y
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-fwd.y, fwd.x)
	var s := 9.0 * k
	var tri := PackedVector2Array([c0 + fwd * s * 1.3, c0 - fwd * s * 0.7 + side * s * 0.8, c0 - fwd * s * 0.35, c0 - fwd * s * 0.7 - side * s * 0.8])
	draw_colored_polygon(tri, Color(0, 0, 0, 0.8))
	var tri2 := PackedVector2Array()
	for v in tri:
		tri2.append(c0 + (v - c0) * 0.78)
	draw_colored_polygon(tri2, Color("#5CE08A"))
	# rose : nord
	var nf := int(round(11 * k))
	draw_string_outline(font, Vector2(size.x - 16.0 * k, 14.0 * k), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, nf, 4, Color(0, 0, 0, 0.85))
	draw_string(font, Vector2(size.x - 16.0 * k, 14.0 * k), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, nf, Style.TEXT_2)


func poi_at(local_pos: Vector2) -> String:
	# lieu sous le pointeur (carte agrandie, clic souris)
	if game == null:
		return ""
	var best := ""
	var bd := 18.0 * clampf(scale_px / 6.0, 0.8, 2.2)
	for p in game.map_pois_here():
		var d := to_px(p["door"]).distance_to(local_pos)
		if d < bd:
			bd = d
			best = p["id"]
	return best
