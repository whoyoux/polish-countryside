class_name Barcode
extends Control
## Pasek 0-1 jak kod kreskowy: czarne kreski to wartosc, jasne to reszta.

var value := 0.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if not is_equal_approx(v, value):
			value = v
			queue_redraw()
var ink := UiKit.BLACK:
	set(c):
		if c != ink:
			ink = c
			queue_redraw()

## Kreski: [x, szerokosc].
var _bars: Array[Vector2] = []


func _init(width := 120.0, height := 27.0) -> void:
	custom_minimum_size = Vector2(width, height)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Stale ziarno: kod nie zmienia sie miedzy uruchomieniami.
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var x := 0.0
	while x < width:
		var bar := float(random.randi_range(2, 4))
		_bars.append(Vector2(x, minf(bar, width - x)))
		x += bar + random.randi_range(2, 3)


func _draw() -> void:
	var edge := custom_minimum_size.x * value
	for bar in _bars:
		var height := custom_minimum_size.y
		draw_rect(Rect2(bar.x, 0, bar.y, height), Color("d8d8d8"))
		if bar.x < edge:
			draw_rect(Rect2(bar.x, 0, minf(bar.y, edge - bar.x), height), ink)
