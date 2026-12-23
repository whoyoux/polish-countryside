class_name DuelHud
extends CanvasLayer
## Pasek pojedynku z Mietkiem: zielone pole, biegajacy znacznik i wynik.

const Duel := preload("res://scripts/gameplay/duel.gd")
const WIDTH := 460.0
const HEIGHT := 30.0

var life: Life

var _root: Control
var _zone: ColorRect
var _marker: ColorRect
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
	var bar := ColorRect.new()
	bar.color = Color(0.1, 0.06, 0.04)
	bar.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	box.add_child(bar)
	_zone = ColorRect.new()
	_zone.color = UiKit.GOOD
	_zone.size = Vector2(Duel.ZONE * WIDTH, HEIGHT)
	bar.add_child(_zone)
	_marker = ColorRect.new()
	_marker.size = Vector2(6, HEIGHT + 10)
	bar.add_child(_marker)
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
	_zone.position.x = (duel.zone - Duel.ZONE / 2.0) * WIDTH
	_marker.position = Vector2(duel.marker * WIDTH - 3.0, -5)
	_marker.color = UiKit.CREAM if duel.last == 0 else (Color("8fe07a") if duel.last > 0 else Color("ff7a5c"))
	_score.text = tr("Ty %d : %d Mietek") % [duel.my_hits, duel.his_hits]
	_hint.text = tr("[%s] Bij, gdy znacznik jest na zielonym") % Keybinds.label_of("use")
