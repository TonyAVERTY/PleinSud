extends Control
# Carte schématique des quartiers et des lignes de métro (écran « Carte »).
# Dessinée en code : quartiers, lignes a/b, repères de lieux (boutiques) et position du joueur.

const Transit := preload("res://scripts/transit.gd")

const POS := {
	"gares": Vector2(0.13, 0.52), "cdg": Vector2(0.37, 0.2), "republique": Vector2(0.63, 0.2),
	"sainte_anne": Vector2(0.87, 0.52), "saint_germain": Vector2(0.5, 0.82),
}

var here := ""
var marks := {}          # quartier -> [{"text": "Graines", "color": Color}]
var highlight := ""      # quartier mis en avant (la boutique cherchée)
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(640, 340)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if highlight != "":
		queue_redraw()


func _p(id: String) -> Vector2:
	var q: Vector2 = POS.get(id, Vector2(0.5, 0.5))
	return Vector2(q.x * size.x, q.y * size.y)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.12, 0.95), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.33, 0.4), false, 2.0)
	# quartiers : pastilles reliées par les lignes
	for l in Transit.LINES:
		var st: Array = Transit.LINES[l]
		var col: Color = Transit.LINE_COLORS[l]
		var off := 5.0 if l == "b" else -5.0
		for i in range(st.size() - 1):
			draw_line(_p(st[i]) + Vector2(0, off), _p(st[i + 1]) + Vector2(0, off), col, 6.0, true)
	for id in POS:
		var c := _p(id)
		var col2 := Color(0.85, 0.85, 0.9)
		if id == highlight:
			var pulse := 0.5 + 0.5 * sin(_t * 4.0)
			draw_arc(c, 26.0 + pulse * 6.0, 0.0, TAU, 40, Color(1.0, 0.75, 0.2, 0.9), 3.0, true)
		draw_circle(c, 15.0, Color(0.12, 0.14, 0.19))
		draw_arc(c, 15.0, 0.0, TAU, 32, col2, 3.0, true)
		var nm := Transit.station_name(id)
		draw_string(font, c + Vector2(-nm.length() * 4.6, 36.0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.95, 0.97))
		if marks.has(id):
			var y := -34.0
			for m in marks[id]:
				var txt: String = m["text"]
				var w := txt.length() * 8.4 + 14.0
				var r := Rect2(c + Vector2(-w * 0.5, y - 14.0), Vector2(w, 22.0))
				draw_rect(r, m["color"], true)
				draw_string(font, r.position + Vector2(7.0, 16.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.05, 0.05, 0.06))
				y -= 26.0
		if id == here:
			draw_circle(c + Vector2(0, 0), 7.0, Color(0.3, 0.9, 0.5))
	# légende
	draw_string(font, Vector2(14.0, size.y - 34.0), "● Tu es ici", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.3, 0.9, 0.5))
	draw_string(font, Vector2(14.0, size.y - 14.0), "Lignes a (rouge) et b (verte) · correspondances à Gares et à Sainte-Anne", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.72, 0.78))
