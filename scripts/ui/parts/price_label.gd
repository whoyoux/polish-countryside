class_name PriceLabel
extends Control
## Cena jak z gazetki: duze zlote, male grosze nad kreska, a pod nia jednostka. Tak samo pokazujemy promile.

var font_size := 72
var color := UiKit.RED

var _whole := "0"
var _part := "00"
var _unit := "zł"


func _init(size_px := 72, ink := UiKit.RED) -> void:
	font_size = size_px
	color = ink
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func set_money(grosze: int) -> PriceLabel:
	@warning_ignore("integer_division")
	return set_parts(str(grosze / 100), "%02d" % (grosze % 100), "zł")


func set_promile(value: float) -> PriceLabel:
	var hundredths := roundi(value * 100.0)
	@warning_ignore("integer_division")
	return set_parts(str(hundredths / 100), "%02d" % (hundredths % 100), "‰")


func set_parts(whole: String, part: String, unit: String) -> PriceLabel:
	if whole != _whole or part != _part or unit != _unit or custom_minimum_size == Vector2.ZERO:
		_whole = whole
		_part = part
		_unit = unit
		custom_minimum_size = Vector2(_width(_whole, font_size) + font_size * 0.05
			+ maxf(_width(_part, _part_size()), _width(_unit, _unit_size())), font_size * 0.72).ceil()
		queue_redraw()
	return self


func set_color(ink: Color) -> void:
	if ink != color:
		color = ink
		queue_redraw()


func _part_size() -> int:
	return roundi(font_size * 0.5)


func _unit_size() -> int:
	return roundi(font_size * 0.27)


func _font(text_size: int) -> Font:
	return UiKit.head_font(text_size)


func _width(text: String, text_size: int) -> float:
	return _font(text_size).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x


func _draw() -> void:
	# Ulamki rozmiaru odpowiadaja klasie .pr z docs/interfejs/makieta.html.
	var s := float(font_size)
	var left := size.x - custom_minimum_size.x if size_flags_horizontal & Control.SIZE_SHRINK_END else 0.0
	draw_string(_font(font_size), Vector2(left, s * 0.68), _whole, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	left += _width(_whole, font_size) + s * 0.05
	var part_width := _width(_part, _part_size())
	draw_string(_font(_part_size()), Vector2(left, s * 0.35), _part, HORIZONTAL_ALIGNMENT_LEFT, -1, _part_size(), color)
	draw_rect(Rect2(left, s * 0.41, part_width, maxf(2.0, s * 0.045)), color)
	draw_string(_font(_unit_size()), Vector2(left, s * 0.68), _unit, HORIZONTAL_ALIGNMENT_LEFT, -1, _unit_size(), color)
