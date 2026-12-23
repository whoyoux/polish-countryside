class_name DuelHud
extends CanvasLayer
## Bojka z Mietkiem: zolty kartonik z wynikiem i paskiem na wyczucie.

const Duel := preload("res://scripts/gameplay/duel.gd")

var life: Life

var _root: PanelContainer
var _bar: TimingBar
var _mine: Label
var _his: Label
var _key: Label
var _hint: Label
var _hits := Vector2i.ZERO


func _ready() -> void:
	layer = 4
	_root = UiKit.sheet(UiKit.paper(UiKit.YELLOW, [37, 21], 7))
	_root.theme = UiKit.theme()
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.offset_top = -40
	_root.visible = false
	add_child(_root)
	var box := UiKit.vbox(20)
	_root.add_child(box)
	var score := UiKit.hbox(21)
	score.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(score)
	_mine = UiKit.head_name("0", 74)
	_his = UiKit.head_name("0", 74)
	for part: Label in [UiKit.head("TY", 37), _mine, UiKit.head(":", 74), _his, UiKit.head("MIETEK", 37)]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		score.add_child(part)
	_bar = TimingBar.new(Duel.ZONE)
	box.add_child(_bar)
	var row := UiKit.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var key := UiKit.keycap("")
	_key = key.get_child(0) as Label
	row.add_child(key)
	_hint = UiKit.label("", 22, UiKit.BLACK, true)
	_hint.uppercase = true
	row.add_child(_hint)


func _process(_delta: float) -> void:
	var duel: Duel = life.rival.duel if is_instance_valid(life) else null
	var shown := duel != null and not Player.menu_open
	if shown and not _root.visible:
		_key.text = Keybinds.label_of("use")
		UiKit.pop_in(_root, 0.0, Vector2(0.6, 0.6))
	_root.visible = shown
	if duel == null:
		return
	_bar.show_state(duel.marker, duel.zone, duel.last)
	_mine.text = str(duel.my_hits)
	_his.text = str(duel.his_hits)
	var hits := Vector2i(duel.my_hits, duel.his_hits)
	if hits != _hits:
		if hits.x + hits.y > _hits.x + _hits.y:
			UiKit.bump(_mine if hits.x > _hits.x else _his, 1.5)
		_hits = hits
	_hint.text = "Bij, gdy na zielonym" if duel.last == 0 else ("Siadło!" if duel.last > 0 else "Oberwałeś!")
