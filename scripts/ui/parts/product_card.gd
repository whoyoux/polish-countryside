class_name ProductCard
extends Button
## Pole z towarem na stronie sklepu: nazwa, co daje, rysunek i cena. Towar, na ktory nie stac, jest szary,
## ale da sie go kliknac, bo odmawia dopiero pani Magda.

const Catalog := preload("res://scripts/gameplay/catalog.gd")

var product: StringName

var _title: Label
var _effect: Label
var _price: PriceLabel
var _picture: TextureRect
var _discount: Label
var _discount_tag: Control
var _owned: Label
var _owned_tag: Control
var _amount := -1


func _init(id: StringName) -> void:
	product = id
	var info: Dictionary = Catalog.PRODUCTS[id]
	custom_minimum_size = Vector2(0, 160)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("normal", UiKit.paper(UiKit.WHITE))
	add_theme_stylebox_override("hover", UiKit.paper(UiKit.YELLOW, 0, 6))
	add_theme_stylebox_override("pressed", UiKit.paper(UiKit.YELLOW, 0, 10))
	add_theme_stylebox_override("hover_pressed", UiKit.paper(UiKit.YELLOW, 0, 10))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiKit.feel(self)
	_title = UiKit.head(info["name"], 32, UiKit.BLACK, false, 1.0)
	_title.uppercase = true
	_title.position = Vector2(14, 10)
	add_child(_title)
	var gives := "+%.2f‰" % info["promile"] if info["promile"] > 0.0 else tr("głód −%d") % int(info["food"])
	if Catalog.is_ingredient(id):
		gives = tr("do zacieru")
	_effect = UiKit.name_label(gives.replace(".", ","), 16, UiKit.BLACK, true)
	_effect.position = Vector2(14, 44)
	add_child(_effect)
	_picture = ProductArt.image(id, 92)
	_place(_picture, Control.PRESET_BOTTOM_LEFT, Vector2(16, -12))
	_price = PriceLabel.new(80).set_money(Catalog.price_of(id))
	_place(_price, Control.PRESET_BOTTOM_RIGHT, Vector2(-14, -14))
	_discount = UiKit.head_name("", 30, UiKit.BLACK, true, 1.0)
	_discount_tag = UiKit.badge(_discount, UiKit.YELLOW, [9, 1])
	_place(_discount_tag, Control.PRESET_TOP_RIGHT, Vector2(-12, 8))
	_discount_tag.visible = false
	_owned = UiKit.name_label("", 15, UiKit.WHITE, true)
	_owned_tag = UiKit.badge(_owned, UiKit.BLACK, [8, 3])
	_place(_owned_tag, Control.PRESET_TOP_RIGHT, Vector2(-12, 44))


func _place(part: Control, corner: Control.LayoutPreset, offset: Vector2) -> void:
	part.set_anchors_preset(corner)
	part.grow_horizontal = Control.GROW_DIRECTION_BEGIN if offset.x < 0 else Control.GROW_DIRECTION_END
	part.grow_vertical = Control.GROW_DIRECTION_BEGIN if offset.y < 0 else Control.GROW_DIRECTION_END
	part.offset_left = offset.x
	part.offset_right = offset.x
	part.offset_top = offset.y
	part.offset_bottom = offset.y
	add_child(part)


## Dzisiejsza cena i o ile procent jest nizsza niz zwykle.
func show_price(price: int, discount: int) -> void:
	_price.set_money(price)
	_discount.text = "−%d%%" % discount
	_discount_tag.visible = discount > 0


## `amount`: ile gracz juz ma w kieszeni.
func show_state(affordable: bool, amount: int) -> void:
	_picture.modulate.a = 1.0 if affordable else 0.4
	_price.set_color(UiKit.RED if affordable else UiKit.GREY)
	_title.add_theme_color_override("font_color", UiKit.BLACK if affordable else UiKit.GREY)
	if amount == _amount:
		return
	_owned.text = tr("masz: %d") % amount
	_owned_tag.visible = amount > 0
	if _amount >= 0 and amount > _amount:
		_picture.pivot_offset = _picture.size / 2.0
		UiKit.bump(_picture, 1.35)
		UiKit.bump(_owned_tag, 1.4)
	_amount = amount
