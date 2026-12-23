class_name QuestHud
extends CanvasLayer
## Lista wzietych fuch w prawym gornym rogu, pod dniem i godzina: co zrobic, ile juz jest i co za to bedzie.

const Data := preload("res://scripts/quests/quest_data.gd")
const WIDTH := 300.0
## Pod plansza z dniem i flaszka (LifeHud).
const TOP := 112.0

var quests: Quests

var _plank: PanelContainer
## Id fuchy -> [wiersz, tytul, opis].
var _rows := {}


func _ready() -> void:
	layer = 4
	_plank = PanelContainer.new()
	_plank.add_theme_stylebox_override("panel", UiKit.plank(12))
	_plank.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_plank.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_plank.offset_right = -20
	_plank.offset_top = TOP
	_plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plank)
	var box := UiKit.vbox(10)
	_plank.add_child(box)
	for id: StringName in Data.QUESTS:
		var row := UiKit.vbox(1)
		var title := _text(row, 17, UiKit.AMBER, true)
		var detail := _text(row, 15, UiKit.CREAM, false)
		box.add_child(row)
		_rows[id] = [row, title, detail]
	_update()


func _text(row: Control, size: int, color: Color, bold: bool) -> Label:
	var text := UiKit.name_label("", size, color, bold)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = WIDTH
	row.add_child(text)
	return text


func _process(_delta: float) -> void:
	if is_instance_valid(quests):
		_update()


func _update() -> void:
	var any := false
	for id: StringName in _rows:
		var detail := quests.describe(id)
		var row: Control = _rows[id][0]
		row.visible = not detail.is_empty()
		if row.visible:
			any = true
			(_rows[id][1] as Label).text = "%s (%s)" % [tr(Data.QUESTS[id]["title"]), quests.reward_text(id)]
			(_rows[id][2] as Label).text = detail
	_plank.visible = any and not Player.menu_open
	# Kontener sam rosnie, ale sam sie nie kurczy.
	_plank.reset_size()
