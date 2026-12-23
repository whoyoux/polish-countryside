class_name StatusHud
extends CanvasLayer
## Klopoty z prawem i z ksiedzem, pod ostrzezeniami na gorze ekranu: pouczenia, czas w izbie wytrzezwien
## i umowa o trzezwosc.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const TOP := 62.0

var life: Life

var _box: VBoxContainer
var _jail: Label
var _warnings: Label
var _vow: Label


func _ready() -> void:
	layer = 4
	_box = UiKit.vbox(4)
	_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.offset_top = TOP
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_jail = _text(28, UiKit.CREAM)
	_warnings = _text(18, Color("ff9c7a"))
	_vow = _text(18, UiKit.AMBER)


func _text(size: int, color: Color) -> Label:
	var text := UiKit.name_label("", size, color, true)
	text.add_theme_color_override("font_outline_color", UiKit.INK)
	text.add_theme_constant_override("outline_size", 8)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(text)
	return text


func _process(_delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	_box.visible = zul != null and not Player.menu_open
	if zul == null:
		return
	_jail.visible = zul.is_jailed()
	_jail.text = tr("Izba wytrzeźwień. Wyjdziesz za %s") % _time(zul.jail_left)
	_warnings.visible = zul.warnings > 0
	_warnings.text = tr("Pouczenia: %d/%d") % [zul.warnings, ZulState.WARNING_LIMIT]
	_vow.visible = zul.vow_pay > 0
	if zul.vow_is_kept():
		_vow.text = tr("Umowa dotrzymana! Biegnij do księdza po %s") % Catalog.format_money(zul.vow_pay)
	elif zul.promile > 0.0:
		_vow.text = tr("Umowa z księdzem: poczekaj, aż zejdziesz do 0‰")
	else:
		_vow.text = tr("Umowa z księdzem: jeszcze %s na trzeźwo") % _time(zul.vow_left)


static func _time(seconds: float) -> String:
	var left := ceili(seconds)
	return "%d:%02d" % [int(left / 60.0), left % 60]
