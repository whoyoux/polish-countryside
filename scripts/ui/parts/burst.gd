class_name Burst
extends Control
## Czerwona gwiazda z haslem, jak naklejka "PROMOCJA". Stoi krzywo, wiec nie wkladaj jej do kontenera.

const POINTS := 18
const INNER := 0.84

var _color: Color


func _init(diameter := 264.0, color := UiKit.RED) -> void:
	_color = color
	custom_minimum_size = Vector2(diameter, diameter)
	size = custom_minimum_size
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle := size / 2.0
	var shape := PackedVector2Array()
	for i in POINTS * 2:
		var reach := middle.x * (INNER if i % 2 else 1.0)
		shape.append(middle + Vector2.UP.rotated(PI * i / POINTS) * reach)
	draw_colored_polygon(shape, _color)
	# Krawedz wielokata nie jest wygladzana, a obrys juz tak.
	shape.append(shape[0])
	draw_polyline(shape, _color, 2.0, true)
