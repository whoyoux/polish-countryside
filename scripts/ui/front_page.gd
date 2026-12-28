class_name FrontPage
extends CanvasLayer
## Wielkie chwile na caly ekran: nowy dzien jako kolejne wydanie gazetki, urwany film i koniec gry.
## Druga strona gazetki to kronika: rano z minionego dnia, a po koncu gry z calej.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const NIGHT_SECONDS := 5.0
## Ze zdarzeniem dnia jest wiecej do czytania.
const EVENT_SECONDS := 7.5
const CHRONICLE_SECONDS := 14.0
## Wczesniej klawisz jeszcze nie zamyka kroniki, zeby nie zniknela od nacisniecia sprzed chwili.
const SKIP_AFTER := 0.6
## Po tylu sekundach od konca gry gazetka przewraca sie na kronike.
const OVER_SECONDS := 5.0
const PAGE := Vector2(944, 560)
## Ze zdjeciem z wczoraj strona jest szersza.
const PHOTO_PAGE := Vector2(1130, 560)
const PHOTO_WIDTH := 420.0
## Naglowek i zdanie pod nim, zaleznie od liczby wypitych polowek flaszki.
const NIGHTS: Array[Array] = [
	["Noc\nna sucho!", "Budzisz się trzeźwy. Masz 5 minut na ratunek!"],
	["Poszło\npół flaszki", "Poranek jest taki sobie."],
	["Cała flaszka\nposzła!", "Piękny poranek!"],
]

## Czy kartka albo napis zakrywa ekran. Cenowki wtedy znikaja.
static var is_open := false
## Poranna gazetka z kronika jeszcze lezy na ekranie. Wyniki wyborow i kwestie o lawce na nia czekaja.
static var is_morning := false

var life: Life

var _content: Control
var _shade: ColorRect
## Kartka na srodku; stoi krzywo, wiec nie lezy w kontenerze.
var _page: PanelContainer
var _issue: Label
var _forecast: Label
var _headline: Label
## Wynik nocy: naglowek, a przy zdarzeniu dnia takze zdanie i cena flaszki, zeby dol kartki byl wolny.
var _night_text: VBoxContainer
var _night_row: HBoxContainer
var _last: HBoxContainer
var _about: Label
var _event: Control
var _event_title: Label
var _event_about: Label
var _price: PriceLabel
var _price_tag: Control
## Prawa kolumna: zdjecie, podpis i cena flaszki.
var _photo_side: VBoxContainer
var _photo: TextureRect
var _photo_text: Label
var _film: Control
var _wake: Label
var _night_left := 0.0
var _over_shown := false
var _over_left := 0.0
var _chronicle: ChroniclePage
## Strona, ktora czeka, az gracz przeczyta pierwsza: argumenty ChroniclePage.show_rows().
var _next_page: Array = []
var _chronicle_left := 0.0


func _ready() -> void:
	# Nad cenowkami, a pod pauza.
	layer = 5
	_content = Control.new()
	_content.theme = UiKit.theme()
	UiKit.full_rect(_content)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_shade = UiKit.shade(1.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_shade)
	_build_page()
	_chronicle = ChroniclePage.new()
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(center)
	center.add_child(_chronicle)
	_chronicle.visible = false
	_build_film()
	life.day_cycle.night_passed.connect(show_night)
	life.events.changed.connect(_on_event_changed)
	life.chronicle.published.connect(show_chronicle)


func _exit_tree() -> void:
	is_open = false
	is_morning = false


func _build_page() -> void:
	_page = UiKit.sheet(UiKit.tilted_paper(UiKit.WHITE, 0))
	_page.set_anchors_preset(Control.PRESET_CENTER)
	_set_page_size(PAGE)
	# Z wiadomoscia dnia kartka bywa wyzsza i ma rosnac w obie strony.
	_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	_page.rotation_degrees = -1.6
	_page.visible = false
	_content.add_child(_page)
	var box := UiKit.vbox(0)
	_page.add_child(box)
	var strip := UiKit.sheet(UiKit.tilted_paper(UiKit.YELLOW, [29, 0]))
	strip.custom_minimum_size.y = 74
	box.add_child(strip)
	var row := UiKit.hbox(24)
	strip.add_child(row)
	row.add_child(UiKit.head("GAZETKA WIEJSKA", 45, UiKit.BLACK, false, 1.0))
	_issue = UiKit.name_label("", 20)
	row.add_child(_issue)
	_forecast = UiKit.label("", 20)
	row.add_child(_forecast)
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 29], ["right", 29], ["top", 36], ["bottom", 29]]:
		margin.add_theme_constant_override("margin_" + side[0], side[1])
	box.add_child(margin)
	var story := UiKit.vbox(26)
	story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var columns := UiKit.hbox(28)
	margin.add_child(columns)
	columns.add_child(story)
	columns.add_child(_build_photo())
	_night_row = UiKit.hbox(20)
	story.add_child(_night_row)
	_night_text = UiKit.vbox(14)
	_night_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_night_row.add_child(_night_text)
	_headline = UiKit.head("", 170, UiKit.RED, true, 0.86)
	_headline.uppercase = true
	_night_text.add_child(_headline)
	story.add_child(UiKit.spacer())
	_build_event(story)
	_last = UiKit.hbox(20)
	story.add_child(_last)
	_about = UiKit.wrap(UiKit.label("", 30))
	_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_last.add_child(_about)
	_price_tag = UiKit.sheet(UiKit.tilted_paper(UiKit.BLACK, [24, 16]))
	_last.add_child(_price_tag)
	var price_row := UiKit.hbox(22)
	_price_tag.add_child(price_row)
	price_row.add_child(UiKit.label("Flaszka na dziś", 24, UiKit.WHITE, true))
	_price = PriceLabel.new(90, UiKit.YELLOW)
	price_row.add_child(_price)


func _set_page_size(to: Vector2) -> void:
	_page.custom_minimum_size = to
	_page.offset_left = -to.x / 2.0
	_page.offset_top = -to.y / 2.0
	_page.offset_right = to.x / 2.0
	_page.offset_bottom = to.y / 2.0
	_page.pivot_offset = to / 2.0


func _build_photo() -> Control:
	_photo_side = UiKit.vbox(12)
	_photo_side.custom_minimum_size.x = PHOTO_WIDTH
	_photo_side.visible = false
	var frame := UiKit.sheet(UiKit.tilted_paper(UiKit.BLACK, 3))
	_photo_side.add_child(frame)
	_photo = TextureRect.new()
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.custom_minimum_size = Vector2(PHOTO_WIDTH - 6.0, (PHOTO_WIDTH - 6.0) * 2.0 / 3.0)
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_photo)
	_photo_text = UiKit.wrap(UiKit.name_label("", 19, UiKit.BLACK, true), PHOTO_WIDTH)
	_photo_side.add_child(_photo_text)
	_photo_side.add_child(UiKit.spacer())
	return _photo_side


## Zdjecie z wczoraj, o ile wczoraj dzialo sie cos smiesznego.
func _show_photo(photo: Dictionary) -> void:
	_photo_side.visible = not photo.is_empty()
	_photo.texture = photo.get("texture")
	_photo_text.text = photo.get("text", "")
	_set_page_size(PAGE if photo.is_empty() else PHOTO_PAGE)


## Wiadomosc dnia na zoltym polu: co sie dzieje i co to zmienia.
func _build_event(story: Control) -> void:
	_event = UiKit.sheet(UiKit.tilted_paper(UiKit.YELLOW, [26, 18]))
	_event.visible = false
	story.add_child(_event)
	var box := UiKit.vbox(8)
	_event.add_child(box)
	var caption := UiKit.label("Dziś we wsi", 19, UiKit.WHITE, true)
	caption.uppercase = true
	box.add_child(UiKit.badge(caption, UiKit.BLACK, [10, 3]))
	_event_title = UiKit.head_name("", 88, UiKit.BLACK, true, 1.0)
	_event_title.uppercase = true
	box.add_child(_event_title)
	_event_about = UiKit.wrap(UiKit.name_label("", 25, UiKit.BLACK, true))
	box.add_child(_event_about)


## Bez zdarzenia wynik nocy zajmuje cala kartke, a z nim ustepuje miejsca wiadomosci dnia.
func _arrange(with_event: bool) -> void:
	_event.visible = with_event
	_last.visible = not with_event
	var with_photo := _photo_side.visible
	var headline_size := 96 if with_event else (118 if with_photo else 170)
	_headline.add_theme_font_size_override("font_size", headline_size)
	_headline.add_theme_font_override("font", UiKit.head_font(headline_size, true, 0.86))
	_about.add_theme_font_size_override("font_size", 25 if with_event else 30)
	var price_place: Control = _photo_side if with_photo else (_night_row if with_event else _last)
	for part: Array in [[_about, _night_text if with_event else _last], [_price_tag, price_place]]:
		(part[0] as Control).reparent(part[1], false)
	_price_tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if with_event or with_photo else Control.SIZE_FILL


func _show_event() -> void:
	var today := life.events.today
	_arrange(today.id != &"")
	_event_title.text = today.title()
	_event_about.text = today.about()
	_forecast.text = life.weather.forecast()
	if _forecast.text.is_empty():
		_forecast.text = "ważna od 8:00 do urwania filmu"


## U gosci zdarzenie przychodzi zaraz po nocy, gdy kartka juz wiruje.
func _on_event_changed() -> void:
	if _night_left > 0.0:
		_show_event()
		if life.events.today.id != &"":
			_night_left = maxf(_night_left, EVENT_SECONDS)


func _build_film() -> void:
	_film = CenterContainer.new()
	UiKit.full_rect(_film)
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film.visible = false
	_content.add_child(_film)
	var box := UiKit.vbox(36)
	_film.add_child(box)
	var title := UiKit.head("Urwał ci się film", 168, UiKit.WHITE, true)
	title.uppercase = true
	box.add_child(title)
	_wake = UiKit.name_label("", 29, UiKit.BLACK, true)
	var tag := UiKit.badge(_wake, UiKit.YELLOW, [21, 11])
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(tag)


func show_night(new_day: int, halves: int) -> void:
	var story: Array = NIGHTS[clampi(halves, 0, 2)]
	_show_photo(life.photos.best_of(new_day - 1))
	_open_page(new_day, story[0], story[1])
	_price.set_money(DayRules.flask_price(new_day))
	_price_tag.visible = true
	_night_left = NIGHT_SECONDS if life.events.today.id == &"" and not _photo_side.visible else EVENT_SECONDS
	_show_event()
	_shade.color.a = 1.0


## Kronika czeka na swoja kolej, az zniknie pierwsza strona.
func show_chronicle(rows: Array, day: int, whole_game: bool) -> void:
	_next_page = [rows, day, whole_game, "Dalej"]


func _open_page(issue: int, headline: String, about: String) -> void:
	_issue.text = tr("nr %d") % issue
	_headline.text = headline
	_about.text = about
	_page.visible = true
	UiKit.pop_in(_page, 0.1, Vector2(0.2, 0.2))
	# Gazetka wiruje i laduje na srodku.
	_page.create_tween().tween_property(_page, "rotation_degrees", -1.6, 0.35).from(-200.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	_content.visible = zul != null and not Player.menu_open
	if zul == null:
		return
	_night_left -= delta
	_chronicle_left -= delta
	var night := _night_left > 0.0
	var over: bool = zul.is_out() and not night
	if over:
		_turn_over_page(delta)
	elif not night:
		_turn_morning_page()
	var reading := not over and not night and _chronicle_left > 0.0
	if over and not _over_shown:
		_show_photo({})
		_open_page(life.day, "Wytrzeźwiał\nna dobre!", "Koniec z tym życiem. Wieś w szoku.")
		_arrange(false)
		_price_tag.visible = false
		_over_left = OVER_SECONDS
	_over_shown = over
	_chronicle.visible = reading or (over and _over_left <= 0.0)
	_page.visible = night or (over and not _chronicle.visible)
	_film.visible = not night and not over and not reading and zul.is_passed_out()
	if _film.visible:
		_wake.text = tr("Pobudka za %d s") % ceili(zul.blackout_left)
	is_open = _page.visible or _chronicle.visible or _film.visible
	is_morning = night or reading
	var dark := 0.95 if night else (0.85 if zul.is_down() or reading else 0.0)
	_shade.color.a = move_toward(_shade.color.a, dark, delta * 1.5)


func _turn_morning_page() -> void:
	if not _next_page.is_empty():
		_chronicle_left = CHRONICLE_SECONDS
		_chronicle.show_rows.callv(_next_page)
		_next_page = []
		UiSound.play(UiSound.Cue.OPEN)
	elif _chronicle_left < CHRONICLE_SECONDS - SKIP_AFTER and not Player.menu_open and Input.is_action_just_pressed("interact"):
		_chronicle_left = 0.0


## Kto wytrzezwial na dobre, oglada kronike calej gry, dopoki nie zacznie od nowa.
func _turn_over_page(delta: float) -> void:
	_next_page = []
	var before := _over_left
	_over_left -= delta
	if _over_shown and before > 0.0 and _over_left <= 0.0:
		_chronicle.show_rows(life.chronicle.game_rows, life.day, true, "Zacznij od nowa")
		UiSound.play(UiSound.Cue.OPEN)
