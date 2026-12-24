class_name PlaceCard
extends Button
## Pole z miejscem w miescie (TownMenu): nazwa, po co tam isc, rysunek, cena i ile to potrwa.
## Gdy czegos nie da sie zrobic, zamiast opisu jest powod, a miejsce, w ktorym gracz wlasnie jest, robi sie zolte.

var _title: Label
var _about: Label
var _picture: TextureRect
var _price: PriceLabel
var _side: Label
var _off: StyleBoxFlat


func _init(title: String, art: StringName, seconds: float) -> void:
	custom_minimum_size = Vector2(0, 230)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for state: Array in [["normal", UiKit.WHITE, 0], ["hover", UiKit.YELLOW, 6], ["pressed", UiKit.YELLOW, 10], ["hover_pressed", UiKit.YELLOW, 10]]:
		add_theme_stylebox_override(state[0], UiKit.paper(state[1], 0, state[2]))
	_off = UiKit.paper(UiKit.WHITE)
	add_theme_stylebox_override("disabled", _off)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiKit.feel(self, UiSound.Cue.CONFIRM)
	_title = UiKit.head(title, 34, UiKit.BLACK, false, 1.0)
	_title.uppercase = true
	_place(_title, Control.PRESET_TOP_LEFT, Vector2(14, 10))
	_about = UiKit.wrap(UiKit.name_label("", 17, UiKit.BLACK, true))
	_about.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_about.offset_left = 14
	_about.offset_right = -14
	_about.offset_top = 48
	add_child(_about)
	_picture = ProductArt.image(art, 96)
	_place(_picture, Control.PRESET_BOTTOM_LEFT, Vector2(16, -14))
	var column := UiKit.vbox(2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(column, Control.PRESET_BOTTOM_RIGHT, Vector2(-14, -12))
	var time := UiKit.badge(UiKit.name_label("%d s" % int(seconds), 16, UiKit.WHITE, true), UiKit.BLACK, [8, 2])
	time.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(time)
	_side = UiKit.label("", 15, UiKit.BLACK, true)
	_side.uppercase = true
	_side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_side)
	_price = PriceLabel.new(70)
	_price.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_price)


func _place(part: Control, corner: Control.LayoutPreset, offset: Vector2) -> void:
	part.set_anchors_preset(corner)
	part.grow_horizontal = Control.GROW_DIRECTION_BEGIN if offset.x < 0 else Control.GROW_DIRECTION_END
	part.grow_vertical = Control.GROW_DIRECTION_BEGIN if offset.y < 0 else Control.GROW_DIRECTION_END
	part.offset_left = offset.x
	part.offset_right = offset.x
	part.offset_top = offset.y
	part.offset_bottom = offset.y
	add_child(part)


## `pays`: kwota idzie do gracza, a nie od niego. Bez kwoty nie ma tez podpisu.
func show_state(text: String, open: bool, here: bool, amount: int, pays: bool) -> void:
	disabled = not open
	_off.bg_color = UiKit.YELLOW if here else UiKit.WHITE
	var ink := UiKit.BLACK if open or here else UiKit.GREY
	_about.text = text
	_about.add_theme_color_override("font_color", ink)
	_title.add_theme_color_override("font_color", ink)
	_picture.modulate.a = 1.0 if open or here else 0.4
	_side.text = "Dostaniesz" if pays else "Płacisz"
	_side.visible = amount > 0
	_price.visible = amount > 0
	_price.set_money(amount)
	_price.set_color(ink if not open else (UiKit.GREEN_DARK if pays else UiKit.RED))
