class_name ChroniclePage
extends PanelContainer
## Druga strona gazetki: kronika wsi. Pokazuje ja FrontPage.

## Wysokosc zalezy od liczby graczy.
const WIDTH := 944.0

var _title: Label
var _issue: Label
var _table: ChronicleTable
var _next: Label


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.paper())
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiKit.vbox(0)
	add_child(box)
	var strip := UiKit.sheet(UiKit.paper(UiKit.YELLOW, [29, 0]))
	strip.custom_minimum_size.y = 74
	box.add_child(strip)
	var row := UiKit.hbox(24)
	strip.add_child(row)
	_title = UiKit.head("", 45, UiKit.BLACK, false, 1.0)
	_title.uppercase = true
	row.add_child(_title)
	_issue = UiKit.name_label("", 20)
	row.add_child(_issue)
	row.add_child(UiKit.label("wszystko prawda, Burek świadkiem", 20))
	var padded := UiKit.sheet(UiKit.paper(UiKit.WHITE, [29, 16]))
	padded.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(padded)
	var story := UiKit.vbox(14)
	padded.add_child(story)
	_table = ChronicleTable.new()
	story.add_child(_table)
	var foot := UiKit.hbox(10)
	foot.add_child(UiKit.keycap(Keybinds.label_of("interact")))
	_next = UiKit.label("", 20, UiKit.BLACK, true)
	foot.add_child(_next)
	story.add_child(foot)


## `next` mowi, co robi klawisz uzycia: rano zamyka strone, a po koncu gry zaczyna od nowa.
func show_rows(rows: Array, day: int, whole_game: bool, next: String) -> void:
	_title.text = "Kronika całej gry" if whole_game else "Kronika wsi"
	_issue.text = tr("po %d dniach") % day if whole_game and day > 1 else tr("dzień %d") % day
	_table.fill(rows)
	_next.text = next
	visible = true
	# Kontener sam rosnie, ale sam sie nie kurczy.
	reset_size()
	UiKit.pop_in(self)
