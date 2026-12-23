class_name DuelHud
extends CanvasLayer
## Pasek pojedynku z Mietkiem: zielone pole, biegajacy znacznik i wynik.

const Duel := preload("res://scripts/gameplay/duel.gd")

var life: Life

var _root: Control
var _bar: TimingBar
var _score: Label
var _hint: Label


func _ready() -> void:
	layer = 4
	_root = PanelContainer.new()
	_root.add_theme_stylebox_override("panel", UiKit.plank(16))
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.offset_top = 70
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var box := UiKit.vbox(8)
	_root.add_child(box)
	_score = _text(box, 22)
	_bar = TimingBar.new(Duel.ZONE)
	box.add_child(_bar)
	_hint = _text(box, 16)


func _text(box: Control, size: int) -> Label:
	var text := UiKit.label("", size, UiKit.CREAM, true)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	return text


func _process(_delta: float) -> void:
	var duel: Duel = life.rival.duel if is_instance_valid(life) else null
	_root.visible = duel != null and not Player.menu_open
	if duel == null:
		return
	_bar.show_state(duel.marker, duel.zone, UiKit.CREAM if duel.last == 0 else (TimingBar.HIT if duel.last > 0 else TimingBar.MISS))
	_score.text = tr("Ty %d : %d Mietek") % [duel.my_hits, duel.his_hits]
	_hint.text = tr("[%s] Bij, gdy znacznik jest na zielonym") % Keybinds.label_of("use")
