class_name FinalePage
extends CanvasLayer
## Wyniki wyborow na Krola Żuli po siedmiu dniach. Pokazuje sie po gazetce i kronice, a znika po klawiszu albo po czasie.
## Nie zatrzymuje gry, bo reszta ekipy moze juz zbierac puszki.

const Catalog := preload("res://scripts/gameplay/catalog.gd")
const PAGE := Vector2(980, 600)
const SHOW_SECONDS := 25.0

var life: Life

var _root: Control
var _king: Label
var _rows: VBoxContainer
var _left := 0.0


func _ready() -> void:
	layer = 5
	_root = Control.new()
	UiKit.full_rect(_root)
	_root.theme = UiKit.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	var shade := UiKit.shade(0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	var leaf := Leaf.centered(_root, "Dożynki i wybory", PAGE)
	var margin := UiKit.scroll_padding(UiKit.vbox(14), 28)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaf.body.add_child(margin)
	var box := margin.get_child(0) as VBoxContainer
	box.add_child(UiKit.label("Królem Żuli zostaje", 24, UiKit.BLACK, true))
	_king = UiKit.head_name("", 118, UiKit.RED, true, 0.9)
	_king.uppercase = true
	box.add_child(_king)
	box.add_child(UiKit.line())
	_rows = UiKit.vbox(6)
	box.add_child(_rows)
	leaf.add_foot(UiKit.keycap(Keybinds.label_of("interact")))
	leaf.add_foot(UiKit.label("Dalej. Korona jest z kapsli, zwrotu nie przyjmujemy.", 19, UiKit.TEXT))
	for control: Control in _root.find_children("*", "Control", true, false):
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	life.finale.election.connect(show_results)


## `rows` jak w Finale.election.
func show_results(rows: Array) -> void:
	# Wyniki przychodza tuz przed noca, wiec gazetka dopiero sie otworzy.
	await get_tree().create_timer(1.0, false).timeout
	while FrontPage.is_morning:
		await get_tree().create_timer(0.2, false).timeout
	_king.text = String(rows[0].name)
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for entry: Dictionary in rows:
		var row := UiKit.hbox(18)
		var who := UiKit.ellipsis(UiKit.name_label(String(entry.name), 28, UiKit.BLACK, true))
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		for text: String in [tr("głosy: %d") % entry.votes, tr("puszki: %d") % entry.cans, tr("utarg: %s") % Catalog.format_money(entry.earned)]:
			var cell := UiKit.name_label(text, 22)
			cell.custom_minimum_size.x = 185
			row.add_child(cell)
		_rows.add_child(row)
	_root.visible = true
	_left = SHOW_SECONDS
	UiSound.play(UiSound.Cue.OPEN)
	Music.jingle("reward")


func is_shown() -> bool:
	return _root.visible


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_left -= delta
	if _left <= 0.0 or (_left < SHOW_SECONDS - 1.0 and not Player.menu_open and Input.is_action_just_pressed("interact")):
		_root.visible = false
