class_name DieFace
extends Control
## Scianka kosci do gry z oczkami. Zero to kosc, ktora sie jeszcze toczy.

const SPOTS := {
	0: [],
	1: [Vector2(0, 0)],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)],
	5: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(0, 0)],
	6: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0)],
}

var _value: int


func _init(value: int, side := 52.0) -> void:
	_value = value
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := custom_minimum_size.x
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), UiKit.BLACK)
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size).grow(-4), UiKit.WHITE)
	for spot: Vector2 in SPOTS[_value]:
		draw_circle(custom_minimum_size / 2.0 + spot * side * 0.24, side * (0.13 if _value == 1 else 0.085), UiKit.RED if _value == 1 else UiKit.BLACK, true, -1.0, true)
