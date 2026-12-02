extends Control
# Schéma du réseau : quartiers, lignes a/b, repères de lieux, position du joueur, itinéraire conseillé.
# Les quartiers pas encore découverts sont grisés (nom et station restent lisibles).

const Transit := preload("res://scripts/transit.gd")
const Style := preload("res://scripts/style.gd")

const POS := {
	"gares": Vector2(0.13, 0.52), "cdg": Vector2(0.37, 0.2), "republique": Vector2(0.63, 0.2),
	"sainte_anne": Vector2(0.87, 0.52), "saint_germain": Vector2(0.5, 0.82),
}
const GREY := Color("#5A6170")

var here := ""
var marks := {}          # quartier -> [{"text": "Graines", "color": Color}]
var highlight := ""      # quartier mis en avant (destination)
var discovered: Array = []   # vide = tout est découvert (écran du métro)
var route: Array = []        # étapes de Transit.route() : segments surlignés
var min_size := Vector2(640, 340)
var legend := true
var heat := {}           # quartier -> chaleur policière (0 à 100) : halo rouge autour de la station
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = min_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if highlight != "" and not GameSettings.reduce_motion:
		queue_redraw()


func _p(id: String) -> Vector2:
	var q: Vector2 = POS.get(id, Vector2(0.5, 0.5))
	return Vector2(q.x * size.x, q.y * size.y)


func _known(id: String) -> bool:
	return discovered.is_empty() or discovered.has(id) or id == "saint_germain"


func _on_route(line: String, a: String, b: String) -> bool:
	for g in route:
		if g["line"] != line:
			continue
		var st: Array = Transit.LINES[line]
		var i0 := st.find(g["from"])
		var i1 := st.find(g["to"])
		var ia := st.find(a)
		var ib := st.find(b)
		if mini(ia, ib) >= mini(i0, i1) and maxi(ia, ib) <= maxi(i0, i1):
			return true
	return false


func _draw() -> void:
	var font := Style.body_font()
	var k := clampf(size.y / 340.0, 0.6, 1.4)
	var fs := int(round(16 * k))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.12, 0.95), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.33, 0.4), false, 2.0)
	for l in Transit.LINES:
		var st: Array = Transit.LINES[l]
		var col: Color = Transit.LINE_COLORS[l]
		var off := 5.0 * k if l == "b" else -5.0 * k
		for i in range(st.size() - 1):
			var on := _on_route(l, st[i], st[i + 1])
			var cc := col if (route.is_empty() or on) else col.darkened(0.55)
			draw_line(_p(st[i]) + Vector2(0, off), _p(st[i + 1]) + Vector2(0, off), cc, (10.0 if on else 6.0) * k, true)
	for id in POS:
		var c := _p(id)
		var known := _known(id)
		var col2 := Color(0.85, 0.85, 0.9) if known else GREY
		if id == highlight:
			var pulse := 0.5 + 0.5 * sin(_t * 4.0) if not GameSettings.reduce_motion else 0.6
			draw_arc(c, (26.0 + pulse * 6.0) * k, 0.0, TAU, 40, Color(1.0, 0.75, 0.2, 0.9), 3.0, true)
		var h := int(heat.get(id, 0))
		if h > 0 and known:
			# chaleur policière : halo rouge, d'autant plus large et dense que la police a vu de choses ici
			var hc := Color(1.0, 0.75 - 0.55 * h / 100.0, 0.2, 0.18 + 0.5 * h / 100.0)
			draw_circle(c, (18.0 + 16.0 * h / 100.0) * k, hc)
			var hl := "Police : " + ("calme" if h < 20 else ("surveillé" if h < 50 else ("chaud" if h < 80 else "brûlant")))
			var hw := font.get_string_size(hl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2).x
			draw_string(font, Vector2(clampf(c.x - hw * 0.5, 4.0, size.x - hw - 4.0), c.y + 56.0 * k), hl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, hc.lightened(0.3))
		draw_circle(c, 15.0 * k, Color(0.12, 0.14, 0.19) if known else Color(0.1, 0.11, 0.13))
		draw_arc(c, 15.0 * k, 0.0, TAU, 32, col2, 3.0, true)
		var nm := Transit.station_name(id)
		var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tx := clampf(c.x - tw * 0.5, 4.0, size.x - tw - 4.0)
		draw_string(font, Vector2(tx, c.y + 36.0 * k), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.95, 0.97) if known else Color("#8E96A4"))
		if marks.has(id) and known:
			var y := -34.0 * k
			for m in marks[id]:
				var txt: String = m["text"]
				var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x + 14.0
				var r := Rect2(c + Vector2(-w * 0.5, y - 14.0 * k), Vector2(w, 22.0 * k))
				draw_rect(r, m["color"], true)
				draw_string(font, r.position + Vector2(7.0, 16.0 * k), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1, Color(0.05, 0.05, 0.06))
				y -= 26.0 * k
		if id == here:
			draw_circle(c, 7.0 * k, Color(0.3, 0.9, 0.5))
	if not discovered.is_empty():
		draw_string(font, Vector2(8.0, size.y - 8.0), "Gris : quartier à découvrir", HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color("#8E96A4"))
	if legend:
		draw_string(font, Vector2(14.0, size.y - 34.0 * k), "● Tu es ici", HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1, Color(0.3, 0.9, 0.5))
		draw_string(font, Vector2(14.0, size.y - 14.0 * k), "Lignes a (bleue) et b (lilas) · correspondances à Gares et à Sainte-Anne", HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color(0.7, 0.72, 0.78))
