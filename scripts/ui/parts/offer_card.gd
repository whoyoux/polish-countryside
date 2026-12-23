class_name OfferCard
extends Button
## Duzy przycisk jak oferta z gazetki: wielki napis i zdanie pod spodem. Glowna oferta jest czerwona.

const PAD := 24

var _primary: bool
var _title: Label
var _about: Label


func _init(title: String, about: String, font_size: int, is_primary: bool, key := "Enter") -> void:
	# Napis samego przycisku jest niewidoczny, ale zostaje: po nim testy znajduja przycisk.
	text = title
	clip_text = true
	_primary = is_primary
	add_theme_font_size_override("font_size", 1)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(color_name, Color.TRANSPARENT)
	var face := UiKit.RED if is_primary else UiKit.WHITE
	_style("normal", face, UiKit.WHITE)
	_style("hover", face if is_primary else UiKit.YELLOW, UiKit.YELLOW)
	_style("pressed", UiKit.BLACK, UiKit.BLACK)
	_style("hover_pressed", UiKit.BLACK, UiKit.BLACK)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, PAD if font_size > 50 else 18)
	UiKit.full_rect(margin)
	add_child(margin)
	var box := UiKit.vbox(18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(box)
	_title = UiKit.head(title, font_size, UiKit.WHITE if is_primary else UiKit.BLACK)
	_title.uppercase = true
	box.add_child(_title)
	if not about.is_empty():
		var row := UiKit.hbox(12)
		_about = UiKit.label(about, 20, UiKit.WHITE if is_primary else UiKit.BLACK)
		_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_about)
		if is_primary and not key.is_empty():
			row.add_child(UiKit.keycap(key, 19, true))
		box.add_child(row)
	UiKit.feel(self, UiSound.Cue.CONFIRM if is_primary else UiSound.Cue.PRESS)
	draw.connect(_recolor)


func _style(state: String, face: Color, border: Color) -> void:
	add_theme_stylebox_override(state, UiKit.paper(face, 0, 6 if _primary else 0, border))


func _recolor() -> void:
	var down := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	for part: Label in [_title, _about]:
		if part != null:
			part.add_theme_color_override("font_color", UiKit.WHITE if down or _primary else UiKit.BLACK)
