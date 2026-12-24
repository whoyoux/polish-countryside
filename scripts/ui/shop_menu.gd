class_name ShopMenu
extends CanvasLayer
## Zakupy u pani Magdy: skup puszek i towar z cenami. Zamyka je Esc.

const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")

var life: Life
var is_open := false

const ScratchCard := preload("res://scripts/gameplay/scratch_card.gd")
const PAGE := Vector2(1168, 666)

var _root: Control
var _leaf: Leaf
var _day: Label
var _speech: Label
var _goods: Array[ProductCard] = []
var _money: PriceLabel
var _sell: OfferBox
var _flask: OfferBox
var _crew: Label
var _crew_toggle: Button
var _crew_pay: Array[Button] = []
var _seen_money := -1
var _debt: Label
var _debt_pay: Button
var _scratch: Button


func _ready() -> void:
	# Pod pauza (6), nad HUD-em.
	layer = 5
	_root = Control.new()
	UiKit.full_rect(_root)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	_root.add_child(UiKit.shade(0.5))
	_leaf = Leaf.centered(_root, "Sklep „Magda”", PAGE)
	_day = UiKit.head_name("", 35, UiKit.BLACK, false, 1.0)
	_day.uppercase = true
	_leaf.header.add_child(UiKit.badge(_day, UiKit.YELLOW, [13, 2]))
	_speech = UiKit.wrap(UiKit.label("", 20, UiKit.WHITE))
	_speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_leaf.header.add_child(_speech)
	var columns := UiKit.hbox(0)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_leaf.body.add_child(columns)
	columns.add_child(_build_goods())
	columns.add_child(UiKit.line(UiKit.BLACK, 2, true))
	columns.add_child(_build_side())
	_leaf.add_foot(UiKit.keycap(Keybinds.label_of("pause")))
	_leaf.add_foot(UiKit.button("Wyjdź", close, UiSound.Cue.BACK))
	_leaf.add_foot(UiKit.spacer())
	_leaf.add_foot(UiKit.label("W cenie piwa jest 50 groszy kaucji. Oddasz puszkę, wrócą do ciebie.", 18, UiKit.TEXT))
	_scratch = _leaf.add_main(UiKit.button("", func(): life.request({ "a": "scratch_buy" })))
	_scratch.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var card := ScratchMenu.new()
	card.life = life
	card.closed.connect(open)
	add_child(card)
	life.shop_opened.connect(open)
	life.shop_said.connect(func(text: String): _speech.text = "„%s”" % tr(text))
	# Z otwartym sklepem nie da sie zlapac zlodzieja za reke.
	life.theft.warned.connect(func():
		if is_open:
			close())


## Siatka towaru. Lezy na czarnym tle, a szpary miedzy polami robia linie.
func _build_goods() -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	for product: StringName in Catalog.PRODUCTS.keys().filter(Catalog.is_sold):
		var card := ProductCard.new(product)
		card.pressed.connect(func(): life.request({ "a": "buy", "p": product }))
		_goods.append(card)
		grid.add_child(card)
	var back := UiKit.sheet(UiKit.paper(UiKit.BLACK))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_child(UiKit.scroll_list(grid))
	return back


func _build_side() -> Control:
	var side := UiKit.sheet(UiKit.paper(UiKit.WHITE, [22, 16]))
	side.custom_minimum_size.x = 358
	var box := UiKit.vbox(12)
	side.add_child(box)
	var wallet := UiKit.hbox(8)
	box.add_child(wallet)
	wallet.add_child(UiKit.label("MASZ", 18, UiKit.BLACK, true))
	wallet.add_child(UiKit.spacer())
	_money = PriceLabel.new(70, UiKit.BLACK).set_money(0)
	wallet.add_child(_money)
	_sell = OfferBox.new("Skup puszek", UiKit.YELLOW, UiKit.BLACK, UiKit.RED)
	_sell.pressed.connect(func(): life.request({ "a": "sell" }))
	box.add_child(_sell)
	_flask = OfferBox.new("Hit na wieczór", UiKit.BLACK, UiKit.WHITE, UiKit.YELLOW)
	_flask.pressed.connect(func(): life.request({ "a": "flask" }))
	box.add_child(_flask)
	box.add_child(UiKit.spacer())
	_build_debt(box)
	_build_crew(box)
	return side


## Zeszyt: pozyczka u pani Magdy. Zasady sa w Debt.
func _build_debt(box: Control) -> void:
	_debt = UiKit.name_label("", 18, UiKit.BLACK, true)
	box.add_child(_debt)
	var row := UiKit.hbox(6)
	box.add_child(row)
	row.add_child(UiKit.button("Weź dychę", func(): life.request({ "a": "debt_take" }), UiSound.Cue.PRESS, 22))
	_debt_pay = UiKit.button("Oddaj dług", func(): life.request({ "a": "debt_pay" }), UiSound.Cue.PRESS, 22)
	row.add_child(_debt_pay)


## Wspolna kasa: kto chce, wchodzi i wplaca. Doklada sie sama, gdy komus brakuje na flaszke.
func _build_crew(box: Control) -> void:
	_crew = UiKit.name_label("", 18, UiKit.BLACK, true)
	box.add_child(_crew)
	var row := UiKit.hbox(6)
	box.add_child(row)
	for entry: Array in [["+5 zł", "crew_in"], ["−5 zł", "crew_out"]]:
		var b := UiKit.button(entry[0], func(): life.request({ "a": entry[1], "n": 500 }), UiSound.Cue.PRESS, 22)
		_crew_pay.append(b)
		row.add_child(b)
	_crew_toggle = UiKit.button("Dołącz do kasy", func(): life.request({ "a": "crew_leave" if _in_crew() else "crew_join" }), UiSound.Cue.PRESS, 22)
	row.add_child(_crew_toggle)


func _in_crew() -> bool:
	return life.day_cycle.crew.members.has(Net.local_id())


func _exit_tree() -> void:
	if is_open:
		Player.menu_open = false


func _process(_delta: float) -> void:
	if not is_open:
		return
	var zul := life.local_zul()
	# Kupiona zdrapka zajmuje caly ekran (ScratchMenu), a sklep wraca po niej.
	if zul == null or not zul.can_act() or not zul.scratch_card.is_empty():
		close()
		return
	_scratch.text = "%s  %s" % [tr("Zdrapka"), Catalog.format_money(ScratchCard.price(life.day))]
	_scratch.disabled = zul.money < ScratchCard.price(life.day)
	_day.text = tr("Oferta dnia %d") % life.day
	_money.set_money(zul.money)
	if _seen_money >= 0 and _seen_money != zul.money:
		UiKit.bump(_money)
	_seen_money = zul.money
	for card in _goods:
		card.show_price(life.events.today.price_of(card.product), life.events.today.discount_of(card.product))
		card.show_state(zul.money >= life.events.today.price_of(card.product), zul.products.get(card.product, 0))
	var count := zul.empties_count()
	_sell.show_offer(tr("Oddaj %d szt.") % count if count > 0 else tr("Pusto"),
		tr("Kaucja wraca do kieszeni.") if count > 0 else tr("Pozbieraj puszki i wróć."), zul.empties_value(), count > 0)
	var price := DayRules.flask_price(life.day)
	_flask.show_offer(tr("Flaszka"), _flask_text(zul, price), price, zul.flask_halves == 0)
	_debt.text = life.debt.text_for(zul)
	_debt_pay.visible = zul.debt > 0
	var crew := life.day_cycle.crew
	_crew.text = tr("Wspólna kasa: %s (osób: %d)") % [Catalog.format_money(crew.fund), crew.members.size()]
	_crew_toggle.text = "Wyjdź z kasy" if _in_crew() else "Dołącz do kasy"
	for b in _crew_pay:
		b.visible = _in_crew()


## Czy starczy na flaszke, a jesli nie, to ile brakuje i czy pomoze oddanie puszek.
func _flask_text(zul: Object, price: int) -> String:
	if zul.flask_halves > 0:
		return tr("Już masz. Wieczór uratowany.")
	var available: int = zul.money + (life.day_cycle.crew.fund if _in_crew() else 0)
	if available >= price:
		return tr("Stać cię. Bierz, póki jest.")
	var missing := tr("Brakuje %s.") % Catalog.format_money(price - available)
	if available + zul.empties_value() >= price:
		return "%s %s" % [missing, tr("Oddaj puszki, starczy.")]
	return "%s %s" % [missing, tr("Zbieraj dalej.")]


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
	_seen_money = -1
	if _speech.text.is_empty():
		_speech.text = "„%s”" % tr("Dzień dobry. To co zwykle?")
	UiKit.pop_in(_leaf)


func close() -> void:
	is_open = false
	_root.visible = false
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
