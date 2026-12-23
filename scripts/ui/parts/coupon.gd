class_name Coupon
extends PanelContainer
## Kupon do wyciecia: kartka z przerywana ramka.

var inset := 10.0
var dash_color := UiKit.BLACK


func _init(color := UiKit.WHITE, pad: Variant = [26, 24, 26, 21], frame_inset := 10.0) -> void:
	inset = frame_inset
	add_theme_stylebox_override("panel", UiKit.paper(color, pad))
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_color(color: Color) -> void:
	(get_theme_stylebox("panel") as StyleBoxFlat).bg_color = color


func _draw() -> void:
	var a := Vector2(inset, inset)
	var b := size - a
	for edge: Array in [[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [Vector2(a.x, b.y), b], [a, Vector2(a.x, b.y)]]:
		draw_dashed_line(edge[0], edge[1], dash_color, 3.0, 8.0)
