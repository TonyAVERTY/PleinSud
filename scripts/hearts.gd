extends Control
# Barre de vie : 10 cœurs, par demi-cœur. Blancs, rouges (signal) quand il n'en reste qu'un.

const Style := preload("res://scripts/style.gd")

var value := 10.0
var max_value := 10
var px := 22


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(max_value * (px + 4), px + 2)


func set_value(v: float) -> void:
	value = v
	queue_redraw()


func _heart(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(28):
		var t := TAU * float(i) / 28.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(center + Vector2(x, y) * (r / 17.0))
	return pts


func _draw() -> void:
	var r := px * 0.5
	for i in range(max_value):
		var c := Vector2(i * (px + 4) + r, r + 1)
		var shape := _heart(c, r)
		var col: Color = Style.ALERT if value <= 1.0 else Style.TEXT
		draw_colored_polygon(shape, Color(Style.FOCUS_GAP, 0.55))
		var fill := clampf(value - float(i), 0.0, 1.0)
		if fill >= 0.99:
			draw_colored_polygon(shape, col)
		elif fill > 0.0:
			var clip := PackedVector2Array([c + Vector2(-r - 1, -r - 1), c + Vector2(0, -r - 1), c + Vector2(0, r + 2), c + Vector2(-r - 1, r + 2)])
			for part in Geometry2D.intersect_polygons(shape, clip):
				draw_colored_polygon(part, col)
		draw_polyline(shape + PackedVector2Array([shape[0]]), Style.TEXT_3 if fill <= 0.0 else Style.TEXT_OUTLINE, 1.5)
