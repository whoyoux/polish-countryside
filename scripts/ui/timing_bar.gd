class_name TimingBar
extends ColorRect
## Pasek na wyczucie: zielone pole i znacznik, ktory trzeba na nim zlapac. Wartosci od 0 do 1.

const WIDTH := 460.0
const HEIGHT := 30.0
const HIT := Color("8fe07a")
const MISS := Color("ff7a5c")

var _zone: ColorRect
var _marker: ColorRect


func _init(zone_width: float) -> void:
	color = Color(0.1, 0.06, 0.04)
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone = _part(UiKit.GOOD, Vector2(zone_width * WIDTH, HEIGHT))
	_marker = _part(UiKit.CREAM, Vector2(6, HEIGHT + 10))


func _part(part_color: Color, part_size: Vector2) -> ColorRect:
	var part := ColorRect.new()
	part.color = part_color
	part.size = part_size
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(part)
	return part


func show_state(marker: float, zone_middle: float, marker_color: Color) -> void:
	_zone.position.x = zone_middle * WIDTH - _zone.size.x / 2.0
	_marker.position = Vector2(marker * WIDTH - 3.0, -5)
	_marker.color = marker_color
