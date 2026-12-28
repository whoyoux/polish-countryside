class_name RecordsPanel
extends CenterContainer
## Ekran "Rekordy" z menu glownego: najlepsze dni na tym komputerze i tytuly z ostatniej gry.

signal closed

const Records := preload("res://scripts/gameplay/records.gd")
const Rules := preload("res://scripts/gameplay/chronicle_rules.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")

const PAGE := Vector2(1040, 620)
const LAST_WIDTH := 400.0
const NAMES := {
	"cans": "Najwięcej puszek",
	"drinks": "Najwięcej kolejek",
	"ditch": "Najwięcej rowów",
	"stolen": "Najwięcej cudzych puszek",
	"jobs": "Najwięcej fuch",
	"scrap": "Najlepszy utarg na złomie",
}

var _records := Records.new()


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	_records.read(Records.default_path())
	var leaf := Leaf.new("Rekordy wsi", PAGE)
	add_child(leaf)
	var columns := UiKit.hbox(0)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaf.body.add_child(columns)
	columns.add_child(_build_best())
	columns.add_child(_build_last())
	leaf.add_foot(UiKit.label("Zapisane na tym komputerze.", 18, UiKit.TEXT))
	leaf.add_foot(UiKit.spacer())
	leaf.add_foot(UiKit.button("Zdjęcia z gazetki", Photos.open_folder, UiSound.Cue.PRESS, 24))
	leaf.add_main(UiKit.button("Gotowe", func(): closed.emit(), UiSound.Cue.BACK, 56))


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _build_best() -> Control:
	var side := UiKit.sheet(UiKit.paper(UiKit.WHITE, [27, 18]))
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UiKit.vbox(0)
	side.add_child(box)
	var caption := UiKit.label("Jednego dnia", 20, UiKit.BLACK, true)
	caption.custom_minimum_size.y = 34
	box.add_child(caption)
	for deed in Records.DEEDS:
		var record: Dictionary = _records.best.get(deed, {})
		var holder := ""
		if not record.is_empty():
			holder = "%s, %s" % [record.n, tr("dzień %d") % record.d]
		var amount := int(record.get("v", 0))
		box.add_child(_row(NAMES[deed], holder, Catalog.format_money(amount) if deed in Rules.MONEY else str(amount), amount > 0))
	box.add_child(_row("Najdłuższa gra", "", tr("dzień %d") % _records.longest, _records.longest > 0))
	return side


func _row(caption: String, holder: String, value: String, beaten: bool) -> Control:
	var all := UiKit.vbox(0)
	all.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(UiKit.line(UiKit.LINE))
	var row := UiKit.hbox(12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(row)
	var texts := UiKit.vbox(0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(UiKit.label(caption, 20, UiKit.BLACK, true))
	if not holder.is_empty():
		texts.add_child(UiKit.ellipsis(UiKit.name_label(holder, 17, UiKit.TEXT)))
	row.add_child(UiKit.head_name(value if beaten else "–", 46, UiKit.RED if beaten else UiKit.GREY, false, 1.0))
	return all


func _build_last() -> Control:
	var side := UiKit.sheet(UiKit.paper(UiKit.YELLOW, [27, 18]))
	side.custom_minimum_size.x = LAST_WIDTH
	var box := UiKit.vbox(14)
	side.add_child(box)
	var title := UiKit.head("Ostatnia gra", 46, UiKit.BLACK, true, 1.0)
	title.uppercase = true
	box.add_child(title)
	if _records.last.is_empty():
		box.add_child(UiKit.wrap(UiKit.label("Jeszcze nikt niczego nie dokonał. Zagraj choć jeden dzień, a kronikarz weźmie się do roboty.", 20)))
		return side
	box.add_child(UiKit.name_label(tr("dzień %d") % _records.last.d, 20, UiKit.BLACK, true))
	for row: Dictionary in _records.last.r:
		var entry := UiKit.vbox(2)
		entry.add_child(UiKit.line())
		var what := UiKit.head(Rules.title_of(row.t), 40, UiKit.BLACK, false, 1.0)
		what.uppercase = true
		entry.add_child(what)
		entry.add_child(UiKit.ellipsis(UiKit.name_label("%s, %s" % [row.n, ChronicleTable.reason_of(row)], 18)))
		box.add_child(entry)
	return side
