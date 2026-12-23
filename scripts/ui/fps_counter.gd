class_name FpsCounter
extends CanvasLayer
## Licznik klatek w prawym dolnym rogu (ustawienie "show_fps"). Ten rog HUD-u ma byc wolny.

const NODE_NAME := "FpsCounter"

var _label: Label
var _timer := 0.0


## Tworzy licznik pod `owner_node` (Settings) albo go chowa, zaleznie od ustawienia.
static func ensure(owner_node: Node) -> void:
	var counter := owner_node.get_node_or_null(NODE_NAME) as FpsCounter
	var wanted := bool(owner_node.call("value", "show_fps"))
	if counter == null and wanted:
		counter = FpsCounter.new()
		counter.name = NODE_NAME
		owner_node.add_child(counter)
	if counter != null:
		counter.visible = wanted
		counter.set_process(wanted)


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = UiKit.head("", 20, UiKit.WHITE, false, 1.0)
	_label.add_theme_color_override("font_outline_color", UiKit.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.anchor_left = 1.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_left = -160
	_label.offset_right = -14
	_label.offset_top = -34
	_label.offset_bottom = -10
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_update()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_update()


func _update() -> void:
	_timer = 0.5
	_label.text = tr("%d kl./s") % roundi(Engine.get_frames_per_second())
