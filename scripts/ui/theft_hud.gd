class_name TheftHud
extends CanvasLayer
## Ostrzezenie dla okradanego i pasek, na ktorym ratuje puszki (Theft).

const Grab := preload("res://scripts/theft/grab.gd")
## Odleglosc od srodka ekranu. Przy otwartym menu wyzej, zeby nie zaslaniac przyciskow.
const TOP := 70.0
const TOP_OVER_MENU := -340.0

var life: Life

var _root: PanelContainer
var _bar: TimingBar
var _hint: Label


func _ready() -> void:
	# Nad pauza (6), zeby bylo widac, ze ktos kradnie, takze przy otwartych ustawieniach.
	layer = 7
	_root = PanelContainer.new()
	_root.add_theme_stylebox_override("panel", UiKit.plank(16))
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	var box := UiKit.vbox(10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	var title := UiKit.label("Ktoś ci kitra puszki!", 28, Color("ff9c7a"), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_bar = TimingBar.new(Grab.ZONE)
	box.add_child(_bar)
	_hint = UiKit.label("", 16, UiKit.CREAM, true)
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	life.theft.warned.connect(UiSound.play.bind(UiSound.Cue.ERROR))


func is_shown() -> bool:
	return _root.visible


func _process(_delta: float) -> void:
	var grab: Grab = life.theft.grab if is_instance_valid(life) else null
	_root.visible = grab != null
	if grab == null:
		return
	_root.offset_top = TOP_OVER_MENU if Player.menu_open else TOP
	_root.offset_bottom = _root.offset_top
	var marker_color := UiKit.CREAM
	if grab.result != Grab.Result.WAITING:
		marker_color = TimingBar.HIT if grab.result == Grab.Result.SAVED else TimingBar.MISS
	_bar.show_state(grab.marker, grab.zone, marker_color)
	_hint.text = tr("Zamknij menu i łap za reklamówkę!") if Player.menu_open else tr("[%s] Łap za reklamówkę, gdy znacznik jest na zielonym") % Keybinds.label_of("use")
