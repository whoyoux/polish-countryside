class_name Skyline
extends Control
## Miasto za ekranem TownMenu: blokowisko o zmierzchu, narysowane prostokatami.

const SKY := [Color("f7b23b"), Color("e8743b")]
const FAR_BLOCK := Color("b0522f")
const NEAR_BLOCK := Color("3a2230")
const WINDOW := Color("ffd900")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(self)
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [SKY[0], SKY[0], SKY[1], SKY[1]])
	# To samo miasto przy kazdym otwarciu i w kazdym oknie.
	var random := RandomNumberGenerator.new()
	random.seed = 7
	_row(random, FAR_BLOCK, 0.62, false)
	_row(random, NEAR_BLOCK, 0.42, true)


func _row(random: RandomNumberGenerator, color: Color, height: float, lit: bool) -> void:
	var left := -30.0
	while left < size.x:
		var block := Vector2(random.randf_range(110, 210), size.y * height * random.randf_range(0.7, 1.25))
		var top := size.y - block.y
		draw_rect(Rect2(left, top, block.x, block.y), color)
		draw_rect(Rect2(left + block.x * 0.3, top - 26, 4, 26), color)
		if lit:
			_windows(random, Rect2(left, top, block.x, block.y))
		left += block.x + random.randf_range(0, 26)


func _windows(random: RandomNumberGenerator, block: Rect2) -> void:
	for y in range(18, int(block.size.y), 34):
		for x in range(14, int(block.size.x) - 18, 26):
			if random.randf() < 0.35:
				draw_rect(Rect2(block.position + Vector2(x, y), Vector2(13, 17)), Color(WINDOW, random.randf_range(0.5, 1.0)))
