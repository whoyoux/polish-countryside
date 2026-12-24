class_name FirstSteps
extends Node
## Pierwsza minuta nowego gracza: puszki, skup, flaszka. Kartka z jednym krokiem naraz i strzalka do sklepu.
## Zapamietuje, ze gracz juz to umie, a wlaczyc ja z powrotem mozna w ustawieniach.

const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const CANS := 5
const WIDTH := 306.0
## Tyle widac odhaczony krok, zanim przyjdzie nastepny.
const DONE_SECONDS := 1.6

enum Step { COLLECT, SELL, FLASK, DONE }

var life: Life
## Kolumna z lewej strony HUD-u (StatusHud), zeby kartki sie nie nakrywaly.
var column: Control

var _step := Step.COLLECT
var _card: PanelContainer
var _number: Label
var _title: Label
var _about: Label
var _arrow: Arrow
var _way: Label
var _way_row: Control
var _tick: Control
var _money := 0
var _next_in := -1.0


## Strzalka, ktora obraca sie w strone celu.
class Arrow:
	extends Control
	var angle := 0.0:
		set(value):
			angle = value
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(30, 30)

	func _draw() -> void:
		draw_set_transform(size / 2.0, angle)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -14), Vector2(11, 11), Vector2(0, 5), Vector2(-11, 11)]), UiKit.RED)


func _ready() -> void:
	_card = UiKit.sheet(UiKit.paper(UiKit.WHITE, 0))
	_card.custom_minimum_size.x = WIDTH
	_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_card)
	var all := UiKit.vbox(0)
	_card.add_child(all)
	var bar := UiKit.sheet(UiKit.paper(UiKit.YELLOW, [14, 4]))
	all.add_child(bar)
	var top := UiKit.hbox(8)
	bar.add_child(top)
	var caption := UiKit.label("Pierwsze kroki", 15, UiKit.BLACK, true)
	caption.uppercase = true
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(caption)
	_number = UiKit.name_label("", 15, UiKit.BLACK, true)
	top.add_child(_number)
	var margin := UiKit.sheet(UiKit.paper(UiKit.WHITE, [14, 8, 14, 12]))
	all.add_child(margin)
	var box := UiKit.vbox(4)
	margin.add_child(box)
	_title = UiKit.head("", 40, UiKit.RED, true, 0.95)
	box.add_child(_title)
	_about = UiKit.wrap(UiKit.name_label("", 17), WIDTH - 28)
	box.add_child(_about)
	_way_row = UiKit.hbox(8)
	box.add_child(_way_row)
	_arrow = Arrow.new()
	_way_row.add_child(_arrow)
	_way = UiKit.name_label("", 18, UiKit.BLACK, true)
	_way_row.add_child(_way)
	_tick = UiKit.badge(UiKit.head("Zrobione!", 34, UiKit.WHITE, true, 1.0), UiKit.GREEN_DARK, [14, 2])
	_tick.top_level = true
	_tick.rotation_degrees = -7.0
	_tick.visible = false
	_card.add_child(_tick)
	var zul := life.local_zul()
	_money = zul.money if zul != null else 0
	_show()


func _show() -> void:
	_tick.visible = false
	_number.text = "%d/%d" % [_step + 1, Step.DONE]
	match _step:
		Step.COLLECT:
			_title.text = "Zbierz puszki"
		Step.SELL:
			_title.text = "Sprzedaj je"
			_about.text = tr("Pani Magda skupuje puszki przy ladzie. Podejdź i naciśnij [%s].") % Keybinds.label_of("interact")
		Step.FLASK:
			_title.text = "Kup flaszkę"
			_about.text = tr("Kosztuje %s. Wypij ją z kumplem przed nocą, bo inaczej obudzisz się trzeźwy.") % Catalog.format_money(DayRules.flask_price(life.day))
	_card.reset_size()
	UiKit.pop_in(_card, 0.0, Vector2(0.85, 0.85))


func _process(delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	var player := life.world.local_player() if zul != null else null
	if player == null:
		return
	if _next_in > 0.0:
		_next_in -= delta
		if _next_in <= 0.0:
			_advance()
		return
	if _step == Step.COLLECT:
		_about.text = tr("Leżą w rowach, za domami i w śmietnikach. Podnosisz je klawiszem [%s]. Masz %d z %d.") % [
			Keybinds.label_of("interact"), mini(zul.empties_count(), CANS), CANS]
	_way_row.visible = _step != Step.COLLECT
	if _way_row.visible:
		var counter := (life.in_village("shop_counter")[0] as Node3D).global_position
		var to := counter - player.global_position
		_arrow.angle = player.yaw - atan2(-to.x, -to.z)
		_way.text = tr("Sklep: %d m") % roundi(Vector2(to.x, to.z).length())
	var done := false
	match _step:
		Step.COLLECT:
			done = zul.empties_count() >= CANS
		Step.SELL:
			done = zul.money > _money
		Step.FLASK:
			done = zul.flask_halves > 0
	_money = zul.money
	if done:
		_next_in = DONE_SECONDS
		_tick.visible = true
		_tick.reset_size()
		_tick.global_position = _card.global_position + Vector2(_card.size.x - _tick.size.x + 16.0, _card.size.y - _tick.size.y * 0.6)
		UiKit.pop_in(_tick, 0.0, Vector2(1.8, 1.8))
		UiSound.play(UiSound.Cue.CONFIRM)


func _advance() -> void:
	_step = (_step + 1) as Step
	if _step == Step.DONE:
		Settings.set_value("first_steps", false)
		_card.queue_free()
		queue_free()
		return
	_show()
