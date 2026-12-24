class_name JobsBoard
extends CanvasLayer
## Przytrzymany Tab: wszystkie wziete fuchy jako kupony i cala zawartosc kieszeni. Gracz moze dalej chodzic.

const Data := preload("res://scripts/quests/quest_data.gd")
const QuestLog := preload("res://scripts/quests/quest_log.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")

## Czy lista jest na ekranie. Kupon w rogu wtedy znika.
static var is_open := false

var life: Life
## Widoczna zawsze (zrzuty ekranu).
var force_open := false

var _root: Control
var _coupons: GridContainer
var _pockets: VBoxContainer
var _flask: Label
var _close_key: Label
## Co jest teraz narysowane. Przebudowa tylko, gdy sie zmieni.
var _shown := []


func _ready() -> void:
	layer = 5
	is_open = false
	_root = Control.new()
	_root.theme = UiKit.theme()
	UiKit.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	var shade := UiKit.shade(0.62)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	var column := UiKit.vbox(20)
	UiKit.full_rect(column)
	column.offset_left = 48
	column.offset_right = -48
	column.offset_top = 44
	column.offset_bottom = -44
	_root.add_child(column)
	var top := UiKit.hbox(12)
	column.add_child(top)
	var title := UiKit.head("Fuchy i kieszenie", 62, UiKit.WHITE, false, 1.0)
	title.uppercase = true
	top.add_child(title)
	top.add_child(UiKit.spacer())
	var key := UiKit.keycap("Tab", 19, true)
	_close_key = key.get_child(0) as Label
	top.add_child(key)
	top.add_child(UiKit.label("puść, żeby schować", 21, UiKit.WHITE))
	var row := UiKit.hbox(16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	_coupons = GridContainer.new()
	_coupons.columns = 2
	_coupons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coupons.add_theme_constant_override("h_separation", 16)
	_coupons.add_theme_constant_override("v_separation", 16)
	row.add_child(_coupons)
	row.add_child(_build_pockets())


func _exit_tree() -> void:
	is_open = false


func _build_pockets() -> Control:
	var side := UiKit.sheet(UiKit.paper(UiKit.WHITE))
	side.custom_minimum_size.x = 320
	var box := UiKit.vbox(0)
	side.add_child(box)
	_pockets = UiKit.vbox(0)
	var margin := UiKit.scroll_padding(_pockets, 22)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(margin)
	var bottom := UiKit.sheet(UiKit.paper(UiKit.BLACK, [22, 16]))
	box.add_child(bottom)
	var texts := UiKit.vbox(4)
	bottom.add_child(texts)
	texts.add_child(UiKit.label("Flaszka na wieczór", 19, UiKit.WHITE))
	_flask = UiKit.head_name("", 42, UiKit.YELLOW, false, 1.0)
	_flask.uppercase = true
	texts.add_child(_flask)
	return side


func _process(_delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	var open := zul != null and zul.can_act() and not Player.menu_open and life.theft.grab == null \
		and (force_open or Input.is_action_pressed("jobs"))
	if open != is_open:
		is_open = open
		_root.visible = open
		if open:
			_close_key.text = Keybinds.label_of("jobs")
			_shown = []
			UiSound.play(UiSound.Cue.OPEN)
	if open:
		_update(zul)


func _update(zul: ZulState) -> void:
	var now := [zul.products.duplicate(), zul.flask_halves, zul.scrap_weight(), life.day]
	for id: StringName in Data.QUESTS:
		now.append([life.quests.describe(id), life.quests.book.progress_of(id)])
	if now == _shown:
		return
	_shown = now
	for box: Control in [_coupons, _pockets]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	for id: StringName in Data.QUESTS:
		var detail := life.quests.describe(id)
		if not detail.is_empty():
			_coupons.add_child(_coupon(id, detail))
	if _coupons.get_child_count() == 0:
		_coupons.add_child(_no_jobs())
	_fill_pockets(zul)
	match zul.flask_halves:
		0: _flask.text = tr("Brak, %s") % Catalog.format_money(DayRules.flask_price(life.day))
		1: _flask.text = tr("Pół")
		_: _flask.text = tr("Cała")


func _expand(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


func _coupon(id: StringName, detail: String) -> Control:
	var quest: Dictionary = Data.QUESTS[id]
	var ready: bool = life.quests.book.stage_of(id) == QuestLog.Stage.READY
	var coupon := Coupon.new(UiKit.YELLOW if ready else UiKit.WHITE, [32, 28, 32, 24], 11)
	_expand(coupon)
	var box := UiKit.vbox(6)
	coupon.add_child(box)
	var giver := UiKit.label(life.quests.giver_name(id), 16, UiKit.RED_DARK, true)
	giver.uppercase = true
	box.add_child(giver)
	box.add_child(UiKit.wrap(UiKit.head(quest["title"], 45, UiKit.BLACK, false, 0.95)))
	box.add_child(UiKit.wrap(UiKit.name_label(detail, 19)))
	box.add_child(UiKit.spacer())
	var last := UiKit.hbox(8)
	box.add_child(last)
	if ready:
		var stamp := UiKit.badge(UiKit.head("Zrobione!", 36, UiKit.RED, false, 1.0), Color(UiKit.RED, 0.0), [12, 4])
		(stamp.get_child(0) as Label).uppercase = true
		var frame := stamp.get_theme_stylebox("panel") as StyleBoxFlat
		frame.set_border_width_all(5)
		frame.border_color = UiKit.RED
		last.add_child(stamp)
	elif int(quest["goal"]) > 1:
		var progress := UiKit.hbox(1)
		progress.size_flags_vertical = Control.SIZE_SHRINK_END
		last.add_child(progress)
		progress.add_child(UiKit.head_name(str(life.quests.book.progress_of(id)), 67, UiKit.BLACK, false, 0.72))
		var goal := UiKit.head_name("/%d" % quest["goal"], 37, UiKit.GREY, false, 0.8)
		goal.size_flags_vertical = Control.SIZE_SHRINK_END
		progress.add_child(goal)
	last.add_child(UiKit.spacer())
	if life.quests.money_for(id) > 0:
		last.add_child(PriceLabel.new(90).set_money(life.quests.money_for(id)))
	if quest.has("product"):
		last.add_child(ProductArt.image(quest["product"], 86))
	return coupon


func _no_jobs() -> Control:
	var coupon := Coupon.new(UiKit.WHITE, 40, 14)
	coupon.dash_color = UiKit.GREY
	_expand(coupon)
	var box := UiKit.vbox(10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	coupon.add_child(box)
	for text: Label in [UiKit.head("Bezrobocie", 74, UiKit.GREY), UiKit.label("Zagadaj do kogoś na wsi. Zawsze się coś znajdzie.", 21, UiKit.TEXT)]:
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(text)
	return coupon


func _fill_pockets(zul: ZulState) -> void:
	var title := UiKit.head("W kieszeniach", 37, UiKit.BLACK, false, 1.0)
	title.uppercase = true
	_pockets.add_child(title)
	var keys := { Life.first_product(zul, true): "drink", Life.first_product(zul, false): "eat" }
	var any := false
	for product: StringName in Catalog.PRODUCTS:
		var amount: int = zul.products.get(product, 0)
		if amount == 0:
			continue
		any = true
		var row := UiKit.hbox(10)
		row.custom_minimum_size.y = 58
		var picture := ProductArt.image(product, 48)
		picture.custom_minimum_size.x = 54
		row.add_child(picture)
		row.add_child(UiKit.ellipsis(UiKit.label(Catalog.PRODUCTS[product]["name"], 19)))
		row.add_child(UiKit.head_name("×%d" % amount, 34, UiKit.BLACK, false, 1.0))
		if keys.has(product):
			row.add_child(UiKit.keycap(Keybinds.label_of(keys[product]), 17))
		_pockets.add_child(row)
		_pockets.add_child(UiKit.line(UiKit.LINE))
	if zul.scrap_weight() > 0:
		var row := UiKit.hbox(10)
		row.custom_minimum_size.y = 58
		row.add_child(UiKit.ellipsis(UiKit.label("Złom na plecach", 19)))
		row.add_child(UiKit.head_name("%d kg" % zul.scrap_weight(), 34, UiKit.BLACK, false, 1.0))
		_pockets.add_child(row)
	elif not any:
		_pockets.add_child(UiKit.wrap(UiKit.label("Pusto. Tylko okruszki i stary bilet na PKS.", 19, UiKit.TEXT)))
