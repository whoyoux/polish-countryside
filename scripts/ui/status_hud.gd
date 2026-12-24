class_name StatusHud
extends CanvasLayer
## Klopoty z prawem i z ksiedzem: naklejki za pouczenia i umowa o trzezwosc pod promilami, a na srodku
## u gory czas w izbie wytrzezwien. Wyglada jak LifeHud, bo stoi zaraz pod nim.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
## Pod cenowka z promilami.
const TOP := 172.0

var life: Life

var _content: Control
var _jail: Control
var _jail_time: Label
var _warnings: Control
var _stamps: HBoxContainer
var _vow: Control
var _vow_time: Label
var _vow_text: Label
var _shift: Control
var _shift_time: Label
var _shift_text: Label
var _odd: Control
var _odd_level: Label
var _odd_text: Label
## Pasek przy fuchach soltysa.
var _work: Control
var _work_bar: TimingBar
var _seen := 0
## Kartki z lewej strony, jedna pod druga. Dopisuje sie tu FirstSteps.
var column: VBoxContainer


func _ready() -> void:
	layer = 4
	_content = Control.new()
	_content.theme = UiKit.theme()
	UiKit.full_rect(_content)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	column = UiKit.vbox(6)
	column.position = Vector2(LifeHud.EDGE, TOP)
	_content.add_child(column)
	_build_warnings()
	_build_vow()
	_build_shift()
	_build_odd()
	_build_work_bar()
	_build_jail()


## Naklejki jak w programie lojalnosciowym sklepu.
func _build_warnings() -> void:
	_warnings = UiKit.sheet(UiKit.paper(UiKit.WHITE, [14, 8, 14, 10]))
	_warnings.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_warnings)
	var box := UiKit.vbox(7)
	_warnings.add_child(box)
	box.add_child(UiKit.label("3 pouczenia = nocleg gratis", 15, UiKit.BLACK, true))
	_stamps = UiKit.hbox(6)
	box.add_child(_stamps)
	for i in ZulState.WARNING_LIMIT:
		var number := UiKit.head_name(str(i + 1), 30, UiKit.GREY, false, 1.0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.custom_minimum_size.x = 26
		_stamps.add_child(UiKit.badge(number, UiKit.LINE, [6, 3]))


func _build_vow() -> void:
	_vow = UiKit.sheet(UiKit.paper(UiKit.WHITE, [14, 8, 14, 10]))
	_vow.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_vow)
	var box := UiKit.vbox(5)
	_vow.add_child(box)
	box.add_child(UiKit.label("Umowa z księdzem", 15, UiKit.BLACK, true))
	var row := UiKit.hbox(10)
	box.add_child(row)
	_vow_time = UiKit.head_name("", 40, UiKit.GREEN_DARK, false, 1.0)
	row.add_child(_vow_time)
	_vow_text = UiKit.label("", 16)
	row.add_child(_vow_text)


## Nocka w PGR: ile zostalo czasu i ile juz jest za plotem.
func _build_shift() -> void:
	_shift = UiKit.sheet(UiKit.paper(UiKit.BLACK, [14, 8, 14, 10]))
	_shift.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_shift)
	var box := UiKit.vbox(5)
	_shift.add_child(box)
	box.add_child(UiKit.label("Nocka w PGR", 15, UiKit.WHITE, true))
	var row := UiKit.hbox(10)
	box.add_child(row)
	_shift_time = UiKit.head_name("", 40, UiKit.YELLOW, false, 1.0)
	row.add_child(_shift_time)
	_shift_text = UiKit.name_label("", 16, UiKit.WHITE)
	row.add_child(_shift_text)


## Fucha u soltysa: jaka, ile juz zrobione i jak dobrze.
func _build_odd() -> void:
	_odd = UiKit.sheet(UiKit.paper(UiKit.WHITE, [14, 8, 14, 10]))
	_odd.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_odd)
	var box := UiKit.vbox(5)
	_odd.add_child(box)
	box.add_child(UiKit.label("Robota u sołtysa", 15, UiKit.BLACK, true))
	var row := UiKit.hbox(10)
	box.add_child(row)
	_odd_level = UiKit.head_name("", 40, UiKit.RED, false, 1.0)
	row.add_child(_odd_level)
	_odd_text = UiKit.name_label("", 16, UiKit.BLACK)
	row.add_child(_odd_text)


func _build_work_bar() -> void:
	_work = UiKit.sheet(UiKit.paper(UiKit.WHITE, [14, 16]))
	_work.set_anchors_preset(Control.PRESET_CENTER)
	_work.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_work.offset_top = 130.0
	_work.offset_bottom = 130.0
	_work.scale = Vector2(0.6, 0.6)
	_content.add_child(_work)
	_work_bar = TimingBar.new(OddJobs.ZONE)
	_work.add_child(_work_bar)


func _build_jail() -> void:
	_jail = UiKit.sheet(UiKit.paper(UiKit.BLACK, [20, 7]))
	_jail.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_jail.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_jail.offset_top = LifeHud.EDGE
	_content.add_child(_jail)
	var row := UiKit.hbox(15)
	_jail.add_child(row)
	_jail_time = UiKit.head_name("", 48, UiKit.YELLOW, false, 1.0)
	row.add_child(_jail_time)
	row.add_child(UiKit.label("Izba wytrzeźwień. Leż i myśl.", 22, UiKit.WHITE, true))


func _process(_delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	_content.visible = zul != null and not Player.menu_open and not JobsBoard.is_open and not FrontPage.is_open
	if zul == null:
		return
	_jail.visible = zul.is_jailed()
	_jail_time.text = _time(zul.jail_left)
	_warnings.visible = zul.warnings > 0
	if zul.warnings != _seen:
		_seen = zul.warnings
		_show_stamps()
	var shift := life.night_shift
	_shift.visible = shift.phase == NightShift.Phase.ON and shift.crew.has(Net.local_id())
	_shift_time.text = _time(shift.left)
	_shift_text.text = "%s\n%s" % [tr("Do podziału: %s") % Catalog.format_money(shift.pot), tr("Zostało sztuk: %d") % shift.things.size()]
	var odd := life.odd_jobs
	_odd.visible = odd.active != &""
	if _odd.visible:
		var done := odd.steps_done(odd.active)
		_odd_level.text = "%d%%" % roundi(odd.average(odd.active) * 100.0) if done > 0 else "–"
		_odd_text.text = "%s\n%s" % [tr(OddJobs.JOBS[odd.active]["short"]), tr("Zrobione: %d z %d") % [done, OddJobs.JOBS[odd.active]["steps"]]]
	_work.visible = odd.shows_bar()
	if _work.visible:
		_work.pivot_offset = _work.size / 2.0
		_work_bar.show_state(odd.marker, 0.5, 0 if not odd.is_working() else (1 if OddJobs.quality_at(odd.marker) >= OddJobs.GOOD else -1))
	_vow.visible = zul.vow_pay > 0
	_vow_time.visible = zul.vow_is_kept() or zul.promile <= 0.0
	_vow_time.text = Catalog.format_money(zul.vow_pay) if zul.vow_is_kept() else _time(zul.vow_left)
	if zul.vow_is_kept():
		_vow_text.text = "Dotrzymana! Biegnij po nagrodę."
	elif zul.promile > 0.0:
		_vow_text.text = "Poczekaj, aż zejdziesz do 0‰."
	else:
		_vow_text.text = "Jeszcze trochę na trzeźwo."


func _show_stamps() -> void:
	for i in _stamps.get_child_count():
		var stamp := _stamps.get_child(i) as PanelContainer
		var on := i < _seen
		(stamp.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiKit.RED if on else UiKit.LINE
		(stamp.get_child(0) as Label).add_theme_color_override("font_color", UiKit.WHITE if on else UiKit.GREY)
		if i == _seen - 1:
			UiKit.bump(stamp)


static func _time(seconds: float) -> String:
	var left := ceili(seconds)
	return "%d:%02d" % [int(left / 60.0), left % 60]
