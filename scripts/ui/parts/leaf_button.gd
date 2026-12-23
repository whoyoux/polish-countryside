class_name LeafButton
extends Button
## Przycisk z gazetki: wielkie litery waskim, grubym pismem. Button nie umie sam zamienic liter na wielkie,
## wiec jego wlasny napis jest niewidoczny, a na wierzchu stoi Label z tym samym tekstem.

var _label: Label
var _size: int
var _ink := UiKit.BLACK
var _shown := ""


func _init(button_text := "", font_size := 30) -> void:
	text = button_text
	_size = font_size
	_label = Label.new()
	_label.uppercase = true
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_constant_override("line_spacing", 0)
	UiKit.full_rect(_label)
	add_child(_label)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		add_theme_color_override(key, Color.TRANSPARENT)
	_boxes(UiKit.WHITE, UiKit.BLACK, UiKit.YELLOW, UiKit.BLACK)
	draw.connect(_sync)


func set_primary() -> void:
	_ink = UiKit.WHITE
	_boxes(UiKit.RED, UiKit.RED, UiKit.RED, UiKit.YELLOW)
	queue_redraw()


## Bez ramki, na cala wysokosc stopki strony (START, GOTOWE).
func set_block(side_pad := 60) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := get_theme_stylebox(state) as StyleBoxFlat
		box.content_margin_left = side_pad
		box.content_margin_right = side_pad
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _boxes(face: Color, border: Color, hover_face: Color, hover_border: Color) -> void:
	var pad := [roundi(_size * 0.65), roundi(_size * 0.36)]
	var width := 4 if _size >= 26 else 3
	add_theme_stylebox_override("normal", UiKit.paper(face, pad, width, border))
	add_theme_stylebox_override("hover", UiKit.paper(hover_face, pad, width, hover_border))
	add_theme_stylebox_override("pressed", UiKit.paper(UiKit.BLACK, pad, width, UiKit.BLACK))
	add_theme_stylebox_override("hover_pressed", UiKit.paper(UiKit.BLACK, pad, width, UiKit.BLACK))
	add_theme_stylebox_override("disabled", UiKit.paper(UiKit.WHITE, pad, width, Color("bbbbbb")))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var font := UiKit.head_font(_size, false, 0.9)
	for target: Control in [self, _label]:
		target.add_theme_font_override("font", font)
		target.add_theme_font_size_override("font_size", _size)


func _ready() -> void:
	_sync()


func _sync() -> void:
	var color := _ink
	match get_draw_mode():
		DRAW_DISABLED:
			color = UiKit.GREY
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			color = UiKit.WHITE
	_label.add_theme_color_override("font_color", color)
	_label.auto_translate_mode = auto_translate_mode
	var now := text if auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED else tr(text)
	if now == _shown:
		return
	_shown = now
	_label.text = text
	# Wielkie litery sa szersze od napisu, z ktorego Button liczy swoja wielkosc.
	var box := get_theme_stylebox("normal")
	custom_minimum_size.x = maxf(custom_minimum_size.x if _fixed else 0.0, _label.get_minimum_size().x + box.get_minimum_size().x)


## Szerokosc ustawiona z zewnatrz zostaje dolna granica.
var _fixed := false


func min_width(width: float) -> LeafButton:
	_fixed = true
	custom_minimum_size.x = width
	return self
