class_name TimingBar
extends ColorRect
## Pasek na wyczucie: zielone pole i znacznik, ktory trzeba na nim zlapac. Wartosci od 0 do 1.

const WIDTH := 634.0
const HEIGHT := 42.0

var _zone: ColorRect
var _edge: ColorRect
var _marker: ColorRect


func _init(zone_width: float) -> void:
	color = UiKit.BLACK
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone = _part(UiKit.GREEN, Vector2(zone_width * WIDTH, HEIGHT))
	# Znacznik ma czarna obwodke, zeby odcinal sie od kazdego tla.
	_edge = _part(UiKit.BLACK, Vector2(16, HEIGHT + 22))
	_marker = _part(UiKit.WHITE, Vector2(10, HEIGHT + 16))


func _part(part_color: Color, part_size: Vector2) -> ColorRect:
	var part := ColorRect.new()
	part.color = part_color
	part.size = part_size
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(part)
	return part


## `outcome`: 1 trafienie, -1 pudlo, 0 jeszcze nic.
func show_state(marker: float, zone_middle: float, outcome: int) -> void:
	_zone.position.x = zone_middle * WIDTH - _zone.size.x / 2.0
	_marker.position = Vector2(marker * WIDTH - _marker.size.x / 2.0, -8)
	_edge.position = _marker.position - Vector2(3, 3)
	_marker.color = [UiKit.RED, UiKit.WHITE, UiKit.GREEN][outcome + 1]
