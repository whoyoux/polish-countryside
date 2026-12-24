class_name QuestHud
extends CanvasLayer
## Kupon na fuche w prawym gornym rogu, pod dniem i flaszka (LifeHud). Jest tylko jeden: ta fucha, przy
## ktorej ostatnio cos sie zmienilo. Reszta czeka pod Tab (JobsBoard).

const Data := preload("res://scripts/quests/quest_data.gd")
const QuestLog := preload("res://scripts/quests/quest_log.gd")
const WIDTH := 314.0
const TOP := 128.0
## Miejsce na plakietke ze zdarzeniem dnia.
const EVENT_ROW := 39.0

var quests: Quests

var _root: Control
var _coupon: Coupon
var _caption: Label
var _title: Label
var _detail: Label
var _price: PriceLabel
var _prize: TextureRect
var _more: Control
var _more_key: Label
var _more_text: Label
## Id fuchy -> ostatni opis.
var _seen := {}
var _current := &""


func _ready() -> void:
	layer = 4
	_root = Control.new()
	_root.theme = UiKit.theme()
	UiKit.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_coupon = Coupon.new()
	_coupon.custom_minimum_size.x = WIDTH
	_coupon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_coupon.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_coupon.offset_left = -22
	_coupon.offset_right = -22
	_coupon.offset_top = TOP
	_root.add_child(_coupon)
	var box := UiKit.vbox(4)
	_coupon.add_child(box)
	_caption = UiKit.label("Kupon na fuchę", 14, UiKit.RED_DARK, true)
	_caption.uppercase = true
	box.add_child(_caption)
	_title = UiKit.wrap(UiKit.head("", 37, UiKit.BLACK, false, 0.95), WIDTH - 52)
	box.add_child(_title)
	var row := UiKit.hbox(12)
	box.add_child(row)
	_detail = UiKit.wrap(UiKit.name_label("", 17), 150)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_detail)
	_price = PriceLabel.new(70)
	row.add_child(_price)
	_prize = ProductArt.image(&"vodka_small", 74)
	row.add_child(_prize)
	_more = UiKit.hbox(7)
	box.add_child(_more)
	var key := UiKit.keycap("Tab", 17)
	_more_key = key.get_child(0) as Label
	_more.add_child(key)
	_more_text = UiKit.name_label("", 16)
	_more.add_child(_more_text)
	_update()


func _process(_delta: float) -> void:
	if is_instance_valid(quests):
		_update()


func _update() -> void:
	var taken: Array[StringName] = []
	for id: StringName in Data.QUESTS:
		var detail := quests.describe(id)
		if detail.is_empty():
			_seen.erase(id)
			continue
		taken.append(id)
		if _seen.get(id, "") != detail:
			_seen[id] = detail
			_current = id
			_show(id, detail)
	_coupon.visible = not taken.is_empty() and not Player.menu_open and not JobsBoard.is_open and not FrontPage.is_open
	var top := TOP + (0.0 if quests.life.events.today.id == &"" else EVENT_ROW)
	if _coupon.offset_top != top:
		_coupon.offset_top = top
		_coupon.reset_size()
	if taken.is_empty():
		return
	if not taken.has(_current):
		_current = taken[0]
		_show(_current, _seen[_current])
	_more.visible = taken.size() > 1
	_more_key.text = Keybinds.label_of("jobs")
	_more_text.text = tr("i jeszcze fuchy: %d") % (taken.size() - 1)


func _show(id: StringName, detail: String) -> void:
	var ready: bool = quests.book.stage_of(id) == QuestLog.Stage.READY
	_coupon.set_color(UiKit.YELLOW if ready else UiKit.WHITE)
	_title.text = Data.QUESTS[id]["title"]
	_detail.text = detail
	var money := quests.money_for(id)
	_price.visible = money > 0
	_price.set_money(money)
	_prize.visible = Data.QUESTS[id].has("product")
	_coupon.reset_size()
	UiKit.bump(_coupon, 1.06)
