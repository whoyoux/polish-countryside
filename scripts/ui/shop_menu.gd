class_name ShopMenu
extends CanvasLayer
## Zakupy u pani Magdy: skup puszek i towar z cenami. Zamyka je Esc.

const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")

var life: Life
var is_open := false

var _root: Control
var _card: Control
var _speech: Label
var _money: Label
var _sell: Button
var _flask: Button
var _crew: Label
var _crew_toggle: Button
var _crew_pay: Array[Button] = []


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
	_speech.custom_minimum_size.y = 26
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
	_flask = UiKit.button("", func(): life.request({ "a": "flask" }))
	_flask.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_flask.custom_minimum_size = Vector2(280, 0)
	grid.add_child(_flask)
	for button: Control in grid.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_crew(box)
	box.add_child(UiKit.label("W cenie piwa jest 50 groszy kaucji. Oddasz puszkę, wrócą do ciebie.", 14, UiKit.MUTED))
	box.add_child(UiKit.button("Wyjdź", close, UiSound.Cue.BACK))
	life.shop_opened.connect(open)
	life.shop_said.connect(func(text: String): _speech.text = text)
	# Z otwartym sklepem nie da sie zlapac zlodzieja za reke.
	life.theft.warned.connect(func():
		if is_open:
			close())


## Wspolna kasa: kto chce, wchodzi i wplaca. Doklada sie sama, gdy komus brakuje na flaszke.
func _build_crew(box: Control) -> void:
	var row := UiKit.hbox(8)
	_crew = UiKit.label("", 16, UiKit.INK, true)
	_crew.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_crew.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_crew)
	for entry: Array in [["Wpłać 5 zł", "crew_in"], ["Wypłać 5 zł", "crew_out"]]:
		var button := UiKit.button(entry[0], func(): life.request({ "a": entry[1], "n": 500 }))
		_crew_pay.append(button)
		row.add_child(button)
	_crew_toggle = UiKit.button("", func(): life.request({ "a": "crew_leave" if _in_crew() else "crew_join" }))
	row.add_child(_crew_toggle)
	box.add_child(row)


func _in_crew() -> bool:
	return life.day_cycle.crew.members.has(Net.local_id())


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
	_flask.text = tr("Flaszka na wieczór  %s") % Catalog.format_money(DayRules.flask_price(life.day))
	_flask.disabled = zul.flask_halves > 0
	_crew.text = tr("Wspólna kasa: %s (osób: %d)") % [Catalog.format_money(life.day_cycle.crew.fund), life.day_cycle.crew.members.size()]
	_crew_toggle.text = "Wyjdź z kasy" if _in_crew() else "Dołącz do kasy"
	for button in _crew_pay:
		button.visible = _in_crew()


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
