class_name TheftHud
extends CanvasLayer
## Ostrzezenie dla okradanego: wielki czerwony kartonik z paskiem, na ktorym ratuje puszki (Theft).

const Grab := preload("res://scripts/theft/grab.gd")
const SIZE := Vector2(720, 246)
## Odleglosc od srodka ekranu. Przy otwartym menu wyzej, zeby nie zaslaniac przyciskow.
const TOP := -40.0
const TOP_OVER_MENU := -350.0

var life: Life

var _root: PanelContainer
var _bar: TimingBar
var _key: Control
var _hint: Label
var _title: Label


func _ready() -> void:
	# Nad pauza (6), zeby bylo widac, ze ktos kradnie, takze przy otwartych ustawieniach.
	layer = 7
	_root = UiKit.sheet(UiKit.tilted_paper(UiKit.RED, [36, 20], 7, UiKit.YELLOW))
	_root.theme = UiKit.theme()
	_root.custom_minimum_size = SIZE
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.rotation_degrees = -2
	_root.pivot_offset = SIZE / 2.0
	_root.visible = false
	add_child(_root)
	var box := UiKit.vbox(20)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(box)
	var title := UiKit.head("Ktoś ci kitra puszki!", 90, UiKit.WHITE, true)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_title = title
	_bar = TimingBar.new(Grab.ZONE)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_bar)
	var row := UiKit.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	_key = UiKit.keycap("")
	row.add_child(_key)
	_hint = UiKit.label("", 22, UiKit.WHITE, true)
	_hint.uppercase = true
	row.add_child(_hint)
	life.theft.warned.connect(UiSound.play.bind(UiSound.Cue.ERROR))


func is_shown() -> bool:
	return _root.visible


func _process(_delta: float) -> void:
	var grab: Grab = life.theft.grab if is_instance_valid(life) else null
	if grab != null and not _root.visible:
		_title.text = "Ktoś ci zwija wózek!" if life.theft.cart_at_stake else "Ktoś ci kitra puszki!"
		UiKit.pop_in(_root, 0.0, Vector2(1.5, 1.5))
	_root.visible = grab != null
	if grab == null:
		return
	_root.offset_top = TOP_OVER_MENU if Player.menu_open else TOP
	_root.offset_bottom = _root.offset_top
	var outcome := 0
	if grab.result != Grab.Result.WAITING:
		outcome = 1 if grab.result == Grab.Result.SAVED else -1
	_bar.show_state(grab.marker, grab.zone, outcome)
	_key.visible = outcome == 0 and not Player.menu_open
	(_key.get_child(0) as Label).text = Keybinds.label_of("use")
	if outcome != 0:
		_hint.text = "Uratowane!" if outcome > 0 else "Pudło!"
	else:
		_hint.text = ("Zamknij menu i łap za wózek!" if life.theft.cart_at_stake else "Zamknij menu i łap za reklamówkę!") if Player.menu_open else "Łap, gdy na zielonym"
