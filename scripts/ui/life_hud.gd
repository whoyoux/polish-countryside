class_name LifeHud
extends CanvasLayer
## Stan zula na ekranie: promile, kac, glod, kasa, reklamowka i kieszenie, a do tego teksty postaci,
## ostrzezenie o trzezwieniu, urwany film i koniec gry.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const SUBTITLE_SECONDS := 4.5
const NIGHT_SECONDS := 5.0

var life: Life

var _content: Control
var _bars := {}
var _money: Label
var _bag: Label
var _pockets: Label
var _subtitle: Label
var _warning: Label
var _shade: ColorRect
var _big: Label
var _subtitle_left := 0.0
var _load: Label
var _day: Label
var _flask: Label
var _night_left := 0.0
var _night_text := ""
var _fine_text := ""
var _fine_left := 0.0


func _ready() -> void:
	layer = 4
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_shade = ColorRect.new()
	_shade.color = Color.BLACK
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_shade)

	var plank := PanelContainer.new()
	plank.add_theme_stylebox_override("panel", UiKit.plank(12))
	plank.position = Vector2(20, 20)
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(plank)
	var box := UiKit.vbox(5)
	plank.add_child(box)
	_add_bar(box, "promile", "Promile", UiKit.AMBER, ZulState.BLACKOUT_PROMILE)
	_add_bar(box, "hangover", "Kac", UiKit.BAD, ZulState.MAX_STAT)
	_add_bar(box, "hunger", "Głód", Color("b07a3c"), ZulState.MAX_STAT)
	_money = _text(box, 20, UiKit.AMBER)
	_bag = _text(box, 16, UiKit.CREAM)
	_load = _text(box, 16, UiKit.CREAM)
	_pockets = _text(box, 16, UiKit.CREAM)
	_build_day()

	_subtitle = _floating(20, Control.PRESET_CENTER_BOTTOM, -170)
	_warning = _floating(24, Control.PRESET_CENTER_TOP, 24)
	_warning.add_theme_color_override("font_color", Color("ff9c7a"))
	_big = _floating(34, Control.PRESET_CENTER, -80)
	life.subtitle.connect(show_subtitle)
	life.fined.connect(_on_fined)
	life.day_cycle.night_passed.connect(_on_night_passed)


## Prawy gorny rog: dzien, godzina i flaszka na wieczor.
func _build_day() -> void:
	var plank := PanelContainer.new()
	plank.add_theme_stylebox_override("panel", UiKit.plank(12))
	plank.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	plank.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	plank.offset_left = -20
	plank.offset_right = -20
	plank.offset_top = 20
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(plank)
	var box := UiKit.vbox(3)
	plank.add_child(box)
	_day = _text(box, 22, UiKit.CREAM)
	_flask = _text(box, 16, UiKit.AMBER)


func _on_fined(amount: int) -> void:
	_fine_text = tr("Mandat: %s") % Catalog.format_money(amount)
	_fine_left = SUBTITLE_SECONDS


func _on_night_passed(new_day: int, halves: int) -> void:
	var results: Array[String] = [
		tr("Noc na sucho. Budzisz się trzeźwy, masz 5 minut na ratunek!"),
		tr("Poszło pół flaszki. Poranek jest taki sobie."),
		tr("Cała flaszka poszła. Piękny poranek!"),
	]
	_night_text = "%s\n%s\n%s" % [tr("Dzień %d") % new_day, results[halves], tr("Flaszka na dziś: %s") % Catalog.format_money(DayRules.flask_price(new_day))]
	_night_left = NIGHT_SECONDS
	_shade.color.a = 1.0


func show_subtitle(who: String, text: String) -> void:
	_subtitle.text = tr(text) if who.is_empty() else "%s: %s" % [tr(who), tr(text)]
	_subtitle_left = SUBTITLE_SECONDS


func _add_bar(box: Control, key: String, text: String, color: Color, top: float) -> void:
	var row := UiKit.hbox(10)
	var name_label := UiKit.label(text, 16, UiKit.CREAM, true)
	name_label.custom_minimum_size.x = 72
	row.add_child(name_label)
	var bar := Hud._bar(color, 150, 14)
	bar.max_value = top
	bar.step = 0.01
	row.add_child(bar)
	var value := UiKit.label("", 15, UiKit.CREAM)
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value.custom_minimum_size.x = 44
	row.add_child(value)
	box.add_child(row)
	_bars[key] = [bar, value]


func _text(box: Control, size: int, color: Color) -> Label:
	var text := UiKit.label("", size, color, true)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(text)
	return text


func _floating(size: int, preset: Control.LayoutPreset, offset: float) -> Label:
	var text := UiKit.label("", size, UiKit.CREAM, true)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_theme_color_override("font_outline_color", UiKit.INK)
	text.add_theme_constant_override("outline_size", 8)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.set_anchors_preset(preset)
	text.offset_left = -420
	text.offset_right = 420
	text.offset_top = offset
	text.offset_bottom = offset
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(text)
	return text


func _process(delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	_content.visible = zul != null and not Player.menu_open
	if zul == null:
		return
	_show_bar("promile", zul.promile, "%.1f‰" % zul.promile)
	_show_bar("hangover", zul.hangover, "%d%%" % roundi(zul.hangover))
	_show_bar("hunger", zul.hunger, "%d%%" % roundi(zul.hunger))
	_money.text = Catalog.format_money(zul.money)
	_bag.text = (tr("Puszki w wózku: %d/%d") if zul.cart else tr("Reklamówka: %d/%d")) % [zul.empties_count(), zul.bag_capacity()]
	_load.text = tr("Złom: %d/%d kg") % [zul.scrap_weight(), zul.scrap_capacity()]
	_load.visible = zul.scrap_weight() > 0
	_day.text = "%s  %s" % [tr("Dzień %d") % life.day, life.day_cycle.clock_text()]
	match zul.flask_halves:
		0:
			_flask.text = tr("Na wieczór: brak flaszki (%s)") % Catalog.format_money(DayRules.flask_price(life.day))
		1:
			_flask.text = tr("Na wieczór: pół flaszki")
		_:
			_flask.text = tr("Na wieczór: cała flaszka")
	_pockets.text = _pockets_text(zul)
	_pockets.visible = not _pockets.text.is_empty()

	_subtitle_left -= delta
	_subtitle.visible = _subtitle_left > 0.0
	_warning.visible = zul.sober_seconds > 0.0 and zul.can_act()
	if _warning.visible:
		var left := ceili(ZulState.SOBER_LIMIT - zul.sober_seconds)
		_warning.text = tr("Trzeźwiejesz! Napij się w ciągu %d:%02d") % [int(left / 60.0), left % 60]
	_fine_left -= delta
	if _fine_left > 0.0:
		_warning.visible = true
		_warning.text = _fine_text
	_night_left -= delta
	var night := _night_left > 0.0
	_shade.color.a = move_toward(_shade.color.a, 0.95 if night else (0.85 if zul.is_down() else 0.0), delta * 1.5)
	_big.visible = night or zul.is_down()
	if night:
		_big.text = _night_text
	elif zul.is_out():
		_big.text = tr("Wytrzeźwiałeś na dobre. Koniec z tym życiem.")
	elif zul.is_passed_out():
		_big.text = tr("Urwał ci się film... Pobudka za %d s") % ceili(zul.blackout_left)


func _show_bar(key: String, value: float, text: String) -> void:
	(_bars[key][0] as ProgressBar).value = value
	(_bars[key][1] as Label).text = text


## Co jest w kieszeniach. Przy tym, co pojdzie pierwsze, stoi klawisz.
func _pockets_text(zul: ZulState) -> String:
	var lines := PackedStringArray()
	for pair: Array in [["drink", true], ["eat", false]]:
		var first := Life.first_product(zul, pair[1])
		for product: StringName in Catalog.PRODUCTS:
			var amount: int = zul.products.get(product, 0)
			if amount == 0 or (Catalog.PRODUCTS[product]["promile"] > 0.0) != pair[1]:
				continue
			var text := "%s ×%d" % [tr(Catalog.PRODUCTS[product]["name"]), amount]
			lines.append("[%s] %s" % [Keybinds.label_of(pair[0]), text] if product == first else text)
	return "\n".join(lines)
