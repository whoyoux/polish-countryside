class_name LifeHud
extends CanvasLayer
## Stan zula na cenowkach w rogach ekranu: promile, kac, glod, kasa, reklamowka i to, co jest pod reka,
## a do tego dzien, flaszka na wieczor, kwestie postaci i ostrzezenia. Wielkie chwile rysuje FrontPage.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const SUBTITLE_SECONDS := 4.5
const EDGE := 22.0
const SUBTITLE_WIDTH := 620.0

var life: Life

var _content: Control
var _promile: PriceLabel
## Nazwa stanu -> [Barcode, procent].
var _codes := {}
var _money: PriceLabel
var _bag: Label
var _bag_tag: PanelContainer
var _load: Label
var _load_tag: Control
var _hand: VBoxContainer
var _hand_tag: Control
var _day: Label
var _clock: Label
## Zdarzenie dnia, pod data.
var _event: Label
var _event_tag: PanelContainer
var _flask: Label
var _flask_tag: PanelContainer
var _subtitle: HBoxContainer
var _speaker: Label
var _speech: Label
var _warning: Control
var _warning_time: Label
var _warning_text: Label
var _subtitle_left := 0.0
var _fine_text := ""
var _fine_left := 0.0
## Ostatnio pokazane wartosci: gdy sie zmienia, cenowka mignie.
var _seen := {}


func _ready() -> void:
	layer = 4
	_content = Control.new()
	_content.theme = UiKit.theme()
	UiKit.full_rect(_content)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_build_condition()
	_build_belongings()
	_build_day()
	_build_subtitle()
	_build_warning()
	life.subtitle.connect(show_subtitle)
	life.fined.connect(_on_fined)


# --- Budowa ------------------------------------------------------------------------

## Cenowka: drobny podpis, a pod nim `value`.
func _tag(caption: String, value: Control, color: Color, pad: Variant) -> PanelContainer:
	var tag := UiKit.sheet(UiKit.paper(color, pad))
	var box := UiKit.vbox(8)
	tag.add_child(box)
	var small := UiKit.label(caption, 15, UiKit.WHITE if color == UiKit.RED else UiKit.BLACK, true)
	small.uppercase = true
	small.add_theme_constant_override("line_spacing", 0)
	box.add_child(small)
	box.add_child(value)
	return tag


## Lewy gorny rog: promile, kac i glod.
func _build_condition() -> void:
	var row := UiKit.hbox(6)
	row.position = Vector2(EDGE, EDGE)
	_content.add_child(row)
	_promile = PriceLabel.new(104, UiKit.BLACK).set_promile(0.0)
	row.add_child(_tag("Promile", _promile, UiKit.YELLOW, [17, 8, 17, 13]))
	var column := UiKit.vbox(6)
	row.add_child(column)
	for entry: Array in [["hangover", "Kac"], ["hunger", "Głód"]]:
		var tag := UiKit.sheet(UiKit.paper(UiKit.WHITE, [14, 0]))
		tag.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(tag)
		var line := UiKit.hbox(8)
		tag.add_child(line)
		var name_text := UiKit.label(entry[1], 15, UiKit.BLACK, true)
		name_text.uppercase = true
		name_text.custom_minimum_size.x = 66
		line.add_child(name_text)
		var code := Barcode.new()
		line.add_child(code)
		var percent := UiKit.head_name("", 27, UiKit.BLACK, false, 1.0)
		percent.custom_minimum_size.x = 50
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(percent)
		_codes[entry[0]] = [code, percent]


## Lewy dolny rog: kasa, puszki, zlom i to, co pojdzie pod klawiszem picia i jedzenia.
func _build_belongings() -> void:
	var row := UiKit.hbox(6)
	row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_left = EDGE
	row.offset_top = -EDGE
	row.offset_bottom = -EDGE
	_content.add_child(row)
	_money = PriceLabel.new(83, UiKit.WHITE).set_money(0)
	row.add_child(_tag("W kieszeni", _money, UiKit.RED, [14, 8, 14, 12]))
	_bag = _count_label()
	_bag_tag = _tag("Reklamówka", _count(_bag), UiKit.WHITE, [14, 8, 14, 12])
	row.add_child(_bag_tag)
	_load = _count_label()
	_load_tag = _tag("Złom", _count(_load), UiKit.WHITE, [14, 8, 14, 12])
	row.add_child(_load_tag)
	_hand = UiKit.vbox(2)
	_hand_tag = _tag("Pod ręką", _hand, UiKit.WHITE, [14, 8, 14, 8])
	row.add_child(_hand_tag)


func _count_label() -> Label:
	return UiKit.head_name("0", 83, UiKit.BLACK, false, 0.72)


## Duza liczba i mniejszy limit obok, na wspolnej linii pisma.
func _count(number: Label) -> Control:
	var row := UiKit.hbox(1)
	row.add_child(number)
	var small := UiKit.head_name("", 42, UiKit.GREY, false, 0.78)
	small.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(small)
	return row


static func _limit(number: Label) -> Label:
	return number.get_parent().get_child(1) as Label


static func _caption(tag: Control) -> Label:
	return tag.get_child(0).get_child(0) as Label


## Prawy gorny rog: dzien, godzina, zdarzenie dnia i flaszka na wieczor. Pod spodem stoi kupon na fuche (QuestHud).
func _build_day() -> void:
	var column := UiKit.vbox(3)
	column.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	column.offset_left = -EDGE
	column.offset_right = -EDGE
	column.offset_top = EDGE
	_content.add_child(column)
	var row := UiKit.hbox(0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(row)
	_day = UiKit.head_name("", 46, UiKit.WHITE, false, 1.0)
	_day.uppercase = true
	row.add_child(UiKit.badge(_day, UiKit.BLACK, [14, 5]))
	_clock = UiKit.head_name("", 46, UiKit.BLACK, false, 1.0)
	row.add_child(UiKit.badge(_clock, UiKit.YELLOW, [14, 5]))
	_event = UiKit.head_name("", 29, UiKit.BLACK, false, 1.0)
	_event.uppercase = true
	_event_tag = UiKit.badge(_event, UiKit.WHITE, [14, 3])
	_event_tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_event_tag)
	_flask = UiKit.name_label("", 18, UiKit.WHITE, true)
	_flask_tag = UiKit.badge(_flask, UiKit.RED, [14, 5])
	_flask_tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_flask_tag)


## Kwestia postaci: imie na czerwonym polu, tekst na bialym.
func _build_subtitle() -> void:
	_subtitle = UiKit.hbox(0)
	_subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_subtitle.offset_top = -176
	_subtitle.offset_bottom = -176
	_subtitle.visible = false
	_content.add_child(_subtitle)
	_speaker = UiKit.name_label("", 22, UiKit.WHITE, true)
	_speech = UiKit.name_label("", 22)
	for entry: Array in [[_speaker, UiKit.RED], [_speech, UiKit.WHITE]]:
		var paper := UiKit.badge(entry[0], entry[1], [16, 9])
		paper.size_flags_vertical = Control.SIZE_FILL
		_subtitle.add_child(paper)


## Gora, na srodku: trzezwienie z malejacym czasem albo mandat.
func _build_warning() -> void:
	_warning = UiKit.sheet(UiKit.paper(UiKit.RED, [20, 7]))
	_warning.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_warning.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_warning.offset_top = EDGE
	_warning.visible = false
	_content.add_child(_warning)
	var row := UiKit.hbox(15)
	_warning.add_child(row)
	_warning_time = UiKit.head_name("", 48, UiKit.WHITE, false, 1.0)
	row.add_child(_warning_time)
	_warning_text = UiKit.name_label("", 22, UiKit.WHITE, true)
	row.add_child(_warning_text)


# --- Zdarzenia -----------------------------------------------------------------------

func _on_fined(amount: int) -> void:
	_fine_text = tr("Mandat: %s") % Catalog.format_money(amount)
	_fine_left = SUBTITLE_SECONDS


func show_subtitle(who: String, text: String) -> void:
	_speaker.text = tr(who)
	(_speaker.get_parent() as Control).visible = not who.is_empty()
	var line := tr(text)
	# Krotka kwestia ma waskie pole, a dluga lamie sie na nastepna linie.
	var width := UiKit.font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width > SUBTITLE_WIDTH else TextServer.AUTOWRAP_OFF
	_speech.custom_minimum_size.x = SUBTITLE_WIDTH if width > SUBTITLE_WIDTH else 0.0
	_speech.text = line
	_subtitle.visible = true
	_subtitle.reset_size()
	UiKit.recenter(_subtitle)
	_subtitle.offset_top = -176
	_subtitle.offset_bottom = -176
	UiKit.pop_in(_subtitle, 0.0, Vector2(0.9, 0.9))
	_subtitle_left = SUBTITLE_SECONDS + line.length() * 0.02


# --- Co klatke -------------------------------------------------------------------------

func _process(delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	_content.visible = zul != null and not Player.menu_open and not JobsBoard.is_open and not FrontPage.is_open
	if zul == null:
		return
	_promile.set_promile(zul.promile)
	for entry: Array in [["hangover", zul.hangover], ["hunger", zul.hunger]]:
		var share := float(entry[1]) / ZulState.MAX_STAT
		var code: Barcode = _codes[entry[0]][0]
		code.value = share
		code.ink = UiKit.RED if share > 0.75 else UiKit.BLACK
		(_codes[entry[0]][1] as Label).text = "%d%%" % roundi(share * 100.0)
	_money.set_money(zul.money)
	# Wozek (Cart) wozi wiecej i puszek, i zlomu.
	_caption(_bag_tag).text = "Wózek" if zul.cart else "Reklamówka"
	_bag.text = str(zul.empties_count())
	_limit(_bag).text = "/%d" % zul.bag_capacity()
	_bag.add_theme_color_override("font_color", UiKit.RED if zul.empties_count() >= zul.bag_capacity() else UiKit.BLACK)
	_load.text = str(zul.scrap_weight())
	_limit(_load).text = "/%d kg" % zul.scrap_capacity()
	_load_tag.visible = zul.scrap_weight() > 0
	_show_hand(zul)
	_day.text = tr("Dzień %d") % life.day
	_clock.text = life.day_cycle.clock_text()
	_event.text = life.events.today.title()
	_event_tag.visible = life.events.today.id != &""
	_show_flask(zul)
	_notice("money", zul.money, _money.get_parent().get_parent())
	_notice("bag", zul.empties_count(), _bag_tag)
	_notice("flask", zul.flask_halves, _flask_tag)

	_subtitle_left -= delta
	_subtitle.visible = _subtitle_left > 0.0
	_fine_left -= delta
	_warning.visible = _fine_left > 0.0 or (zul.sober_seconds > 0.0 and zul.can_act())
	_warning_time.visible = _fine_left <= 0.0
	if _fine_left > 0.0:
		_warning_text.text = _fine_text
	elif _warning.visible:
		var left := ceili(ZulState.SOBER_LIMIT - zul.sober_seconds)
		_warning_time.text = "%d:%02d" % [int(left / 60.0), left % 60]
		_warning_text.text = tr("Trzeźwiejesz! Napij się.")
	if _warning.visible:
		UiKit.recenter(_warning)


## Cenowka mignie, gdy jej liczba sie zmieni.
func _notice(key: String, value: int, tag: Control) -> void:
	if _seen.get(key, value) != value:
		UiKit.bump(tag)
	_seen[key] = value


func _show_flask(zul: ZulState) -> void:
	match zul.flask_halves:
		0:
			_flask.text = tr("Na wieczór: brak flaszki (%s)") % Catalog.format_money(DayRules.flask_price(life.day))
		1:
			_flask.text = tr("Na wieczór: pół flaszki")
		_:
			_flask.text = tr("Na wieczór: cała flaszka")
	(_flask_tag.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiKit.RED if zul.flask_halves == 0 else UiKit.GREEN_DARK


## Pierwsza rzecz do picia i pierwsza do jedzenia, z klawiszem. Reszta kieszeni jest pod Tab (JobsBoard).
func _show_hand(zul: ZulState) -> void:
	var shown := []
	for pair: Array in [["drink", true], ["eat", false]]:
		var product := Life.first_product(zul, pair[1])
		if product != &"":
			shown.append([product, zul.products.get(product, 0), Keybinds.label_of(pair[0])])
	_hand_tag.visible = not shown.is_empty()
	if shown == _seen.get("hand", []):
		return
	_seen["hand"] = shown
	for child in _hand.get_children():
		_hand.remove_child(child)
		child.queue_free()
	for entry: Array in shown:
		var row := UiKit.hbox(7)
		var picture := ProductArt.image(entry[0], 32)
		picture.custom_minimum_size.x = 34
		row.add_child(picture)
		row.add_child(UiKit.head_name("×%d" % entry[1], 32, UiKit.BLACK, false, 1.0))
		row.add_child(UiKit.keycap(entry[2], 16))
		_hand.add_child(row)
	_hand_tag.reset_size()
	UiKit.bump(_hand_tag)
