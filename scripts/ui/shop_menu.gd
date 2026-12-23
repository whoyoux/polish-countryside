class_name ShopMenu
extends CanvasLayer
## Zakupy u pani Magdy: skup puszek i towar z cenami. Zamyka je Esc.

const Catalog := preload("res://scripts/gameplay/catalog.gd")

var life: Life
var is_open := false

var _root: Control
var _card: Control
var _speech: Label
var _money: Label
var _sell: Button


func _ready() -> void:
	# Pod pauza (6), nad HUD-em.
	layer = 5
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var box := UiKit.centered_panel(_root, 620)
	box.add_theme_constant_override("separation", 8)
	_card = box.get_parent() as Control
	box.add_child(UiKit.label("Pani Magda", 26, UiKit.INK, true))
	_speech = UiKit.label("", 17, UiKit.MUTED)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.custom_minimum_size.y = 48
	box.add_child(_speech)
	_money = UiKit.label("", 20, UiKit.GOOD, true)
	_money.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_money)
	_sell = UiKit.primary(UiKit.button("", func(): life.request({ "a": "sell" })))
	_sell.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_sell)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for product: StringName in Catalog.PRODUCTS:
		grid.add_child(_product_button(product))
	box.add_child(UiKit.label("W cenie piwa jest 50 groszy kaucji. Oddasz puszkę, wrócą do ciebie.", 14, UiKit.MUTED))
	box.add_child(UiKit.button("Wyjdź", close, UiSound.Cue.BACK))
	life.shop_opened.connect(open)
	life.shop_said.connect(func(text: String): _speech.text = text)


func _exit_tree() -> void:
	if is_open:
		Player.menu_open = false


func _product_button(product: StringName) -> Button:
	var info: Dictionary = Catalog.PRODUCTS[product]
	var text := "%s  %s" % [tr(info["name"]), Catalog.format_money(Catalog.price_of(product))]
	var button := UiKit.button(text, func(): life.request({ "a": "buy", "p": product }))
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2(280, 0)
	return button


func _process(_delta: float) -> void:
	if not is_open:
		return
	var zul := life.local_zul()
	if zul == null or not zul.can_act():
		close()
		return
	_money.text = tr("Masz: %s") % Catalog.format_money(zul.money)
	_sell.text = tr("Oddaj puszki i butelki (%d) za %s") % [zul.empties_count(), Catalog.format_money(zul.empties_value())]
	_sell.disabled = zul.empties_count() == 0


## Przed pauza, zeby Esc zamknal najpierw sklep.
func _input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	is_open = true
	_root.visible = true
	Player.menu_open = true
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiSound.play(UiSound.Cue.OPEN)
	UiKit.pop_in(_card)


func close() -> void:
	is_open = false
	_root.visible = false
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
