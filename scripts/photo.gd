extends Control
# Photo du retardateur dessinée en code : trois états (cadrage raté, flou, réussie).

var kind := "ok"        # failed1 | failed2 | ok


func _ready() -> void:
	custom_minimum_size = Vector2(460, 300)


func set_kind(k: String) -> void:
	kind = k
	queue_redraw()


func _person(cx: float, base: float, color: Color, head_up := true) -> void:
	draw_rect(Rect2(cx - 22, base - 100, 44, 70), color)                         # torse
	draw_rect(Rect2(cx - 20, base - 30, 16, 30), color.darkened(0.3))            # jambes
	draw_rect(Rect2(cx + 4, base - 30, 16, 30), color.darkened(0.3))
	if head_up:
		draw_circle(Vector2(cx, base - 122), 20, Color(0.86, 0.68, 0.56))
		draw_circle(Vector2(cx - 7, base - 126), 2.5, Color(0.1, 0.1, 0.1))
		draw_circle(Vector2(cx + 7, base - 126), 2.5, Color(0.1, 0.1, 0.1))
		draw_arc(Vector2(cx, base - 118), 9, 0.2, PI - 0.2, 12, Color(0.4, 0.1, 0.1), 2.0)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# ciel, mer, sable
	draw_rect(Rect2(0, 0, w, h * 0.45), Color(0.55, 0.78, 0.95))
	draw_rect(Rect2(0, h * 0.45, w, h * 0.22), Color(0.12, 0.5, 0.75))
	draw_rect(Rect2(0, h * 0.67, w, h * 0.33), Color(0.9, 0.82, 0.62))
	draw_circle(Vector2(w * 0.82, h * 0.16), 22, Color(1.0, 0.92, 0.55))
	var base := h * 0.95
	match kind:
		"failed1":
			# cadre trop bas : seulement des genoux et un goéland
			draw_rect(Rect2(w * 0.3 - 20, h * 0.8, 40, h * 0.2), Color(0.25, 0.3, 0.55))
			draw_rect(Rect2(w * 0.55 - 20, h * 0.8, 40, h * 0.2), Color(0.3, 0.45, 0.4))
			draw_polyline(PackedVector2Array([Vector2(w * 0.7, 40), Vector2(w * 0.74, 32), Vector2(w * 0.78, 40)]), Color.WHITE, 3.0)
		"failed2":
			# flou : l'un tombe, l'autre rit
			_person(w * 0.3, base, Color(0.25, 0.3, 0.55))
			draw_rect(Rect2(w * 0.55, base - 40, 120, 36), Color(0.3, 0.45, 0.4))
			draw_circle(Vector2(w * 0.55 + 130, base - 24), 18, Color(0.86, 0.68, 0.56))
			for i in range(6):
				draw_rect(Rect2(0, h * 0.1 * i, w, 3), Color(1, 1, 1, 0.12))
		_:
			_person(w * 0.38, base, Color(0.25, 0.3, 0.55))
			_person(w * 0.58, base, Color(0.3, 0.45, 0.4))
			draw_line(Vector2(w * 0.38 + 24, base - 80), Vector2(w * 0.58 - 24, base - 80), Color(0.25, 0.3, 0.55), 10.0)
	draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.0), false, 6.0)
