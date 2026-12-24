class_name MainScreen
extends Control
## Okladka gazetki: logo, naklejka z haslem i przyciski jak oferty.

const EDGE := 48.0
const CARDS_HEIGHT := 190.0
## Hasla na naklejce: [drobny druk, duzy napis]. Przy kazdym starcie gry inne.
const SLOGANS: Array[Array] = [
	["do każdej flaszki", "KAC\nGRATIS"],
	["tylko dzisiaj", "PUSZKA\n50 GR"],
	["na zeszyt", "NIE\nDAJEMY"],
	["druga połowa", "GDZIEŚ\nZGINĘŁA"],
	["świeża dostawa", "BUŁKI\nWCZORAJ"],
]
static var _slogan := -1

var _menu: MainMenu
var _create: Button


func _init(menu: MainMenu) -> void:
	_menu = menu


func _ready() -> void:
	_build_logo()
	_build_strip()
	_build_burst()
	_build_cards()
	_build_message()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not event.is_echo() and _create != null:
		get_viewport().set_input_as_handled()
		_create.pressed.emit()


## Zolty pasek na gorze: tytul gazetki, wersja i konto.
func _build_strip() -> void:
	var strip := UiKit.sheet(UiKit.paper(UiKit.YELLOW, [EDGE, 0]))
	strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	strip.custom_minimum_size.y = 43
	add_child(strip)
	var row := UiKit.hbox(27)
	strip.add_child(row)
	row.add_child(UiKit.head("GAZETKA WIEJSKA", 27, UiKit.BLACK, false, 1.0))
	row.add_child(UiKit.label("nr 1", 19))
	row.add_child(UiKit.label("ważna od 8:00 do urwania filmu", 19))
	row.add_child(UiKit.spacer())
	row.add_child(UiKit.name_label(tr("wersja %s") % ProjectSettings.get_setting("application/config/version", "dev"), 19))
	if SteamService.active:
		var account := UiKit.hbox(9)
		account.add_child(_menu.avatar(SteamService.steam_id, 30, SteamService.persona_name))
		account.add_child(UiKit.name_label(SteamService.persona_name, 19, UiKit.BLACK, true))
		row.add_child(account)
	else:
		row.add_child(UiKit.label("Steam wyłączony", 19, UiKit.BLACK, true))


## Nazwa gry na dwoch krzywych paskach. Pierwszy wyraz jest na czerwonym, reszta na zoltym.
func _build_logo() -> void:
	var words := String(ProjectSettings.get_setting("application/config/name")).to_upper().split(" ", false, 1)
	var logo := Control.new()
	# Pod komunikatem logo schodzi troche nizej.
	logo.position = Vector2(35, 78 if _menu.message.is_empty() else 100)
	logo.rotation_degrees = -3
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	var bands := [[words[0], UiKit.RED, UiKit.WHITE, 200, [24, 26, 40, 24], Vector2.ZERO]]
	if words.size() > 1:
		bands.append([words[1], UiKit.YELLOW, UiKit.BLACK, 165, [24, 20, 38, 20], Vector2(32, 199)])
	for i in bands.size():
		var band: Array = bands[i]
		var paper := UiKit.sheet(UiKit.tilted_paper(band[1], band[4]))
		paper.add_child(UiKit.head_name(band[0], band[3], band[2], true))
		paper.position = band[5]
		logo.add_child(paper)
		UiKit.pop_in(paper, 0.06 * i, Vector2(0.8, 0.8))


func _build_burst() -> void:
	if _slogan < 0:
		_slogan = randi() % SLOGANS.size() if not OS.get_cmdline_user_args().has("--lang=pl") else 0
	var burst := Burst.new(264)
	burst.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	burst.offset_left = -333
	burst.offset_right = -69
	burst.offset_top = 96
	burst.offset_bottom = 360
	burst.rotation_degrees = 11
	add_child(burst)
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.add_child(center)
	var box := UiKit.vbox(6)
	center.add_child(box)
	# Dluzsze haslo (na przyklad angielskie) musi zmiescic sie w gwiezdzie.
	var width := 0.0
	for line in tr(SLOGANS[_slogan][1]).split("\n"):
		width = maxf(width, UiKit.head_font(66).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x)
	var size_of_head := mini(66, int(66 * 190.0 / width))
	for part: Label in [UiKit.label(SLOGANS[_slogan][0], 18, UiKit.YELLOW, true), UiKit.head(SLOGANS[_slogan][1], size_of_head, UiKit.WHITE)]:
		part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(part)
	UiKit.pop_in(burst, 0.15, Vector2(0.3, 0.3))


# --- Przyciski ---------------------------------------------------------------------

func _build_cards() -> void:
	var row := UiKit.hbox(18)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = EDGE
	row.offset_right = -EDGE
	row.offset_top = -38 - CARDS_HEIGHT
	row.offset_bottom = -38
	add_child(row)
	if SteamService.active:
		_create = OfferCard.new("Stwórz grę", "2–4 osoby. Reklamówki we własnym zakresie.", 112, true)
		_create.pressed.connect(_menu.host_steam)
		row.add_child(_wide(_create, 1.65))
		var join := OfferCard.new("Dołącz", "do publicznej gry", 90, false)
		join.pressed.connect(func(): _menu._show(MainMenu.Screen.BROWSER))
		row.add_child(_wide(join, 1.0))
		if OS.is_debug_build():
			_build_debug_ip()
	else:
		row.add_child(_wide(_ip_card(), 1.0))
	var more := UiKit.vbox(6)
	more.custom_minimum_size.x = 240
	row.add_child(more)
	for entry: Array in [["Szafa", func(): _menu._show(MainMenu.Screen.WARDROBE)], ["Rekordy", _menu.show_records], ["Ustawienia", _menu.show_settings], ["Twórcy", _menu.show_credits], ["Wyjdź", func(): get_tree().quit()]]:
		var b := OfferCard.new(entry[0], "", 27, false)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(entry[1])
		more.add_child(b)


func _wide(card: Control, share: float) -> Control:
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = share
	return card


## Gra po IP. Bez Steama to jedyna droga, wiec stoi w miejscu "Stwórz grę" i "Dołącz".
func _ip_card() -> Control:
	var card := UiKit.sheet(UiKit.paper(UiKit.WHITE, [24, 18]))
	var row := UiKit.hbox(28)
	card.add_child(row)
	var texts := UiKit.vbox(12)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(UiKit.head("GRA PO IP", 74, UiKit.BLACK))
	texts.add_child(UiKit.wrap(UiKit.label("Do testów na jednym komputerze albo w sieci lokalnej.", 18, UiKit.TEXT), 220))
	row.add_child(texts)
	var fields := UiKit.vbox(10)
	fields.alignment = BoxContainer.ALIGNMENT_CENTER
	fields.custom_minimum_size.x = 400
	row.add_child(fields)
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Twój nick"
	name_edit.text = Settings.player_value("name", tr("Gracz"))
	name_edit.max_length = 24
	name_edit.text_changed.connect(func(text: String): Settings.set_player_value("name", text.strip_edges()))
	fields.add_child(name_edit)
	fields.add_child(_ip_row())
	return card


func _ip_row() -> Control:
	var row := UiKit.hbox(10)
	var address := LineEdit.new()
	address.text = "127.0.0.1"
	address.custom_minimum_size.x = 130
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(address)
	row.add_child(UiKit.button("Dołącz", func(): _menu.join_ip(address.text.strip_edges())))
	row.add_child(UiKit.primary(UiKit.button("Hostuj", func(): _menu.host_ip())))
	return row


## Ze Steamem gra po IP jest tylko w wersji do testow, pod malym przyciskiem.
func _build_debug_ip() -> void:
	var corner := UiKit.sheet(UiKit.paper(UiKit.WHITE, 10))
	corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -EDGE
	corner.offset_bottom = -48 - CARDS_HEIGHT
	corner.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := UiKit.hbox(10)
	corner.add_child(row)
	var fields := _ip_row()
	fields.visible = false
	row.add_child(fields)
	row.add_child(UiKit.button("Gra po IP", func(): fields.visible = not fields.visible, UiSound.Cue.PRESS, 20))
	add_child(corner)


## Komunikat, np. o utraconym polaczeniu: czerwony pasek pod zoltym.
func _build_message() -> void:
	if _menu.message.is_empty():
		return
	UiSound.play(UiSound.Cue.ERROR)
	var bar := UiKit.sheet(UiKit.paper(UiKit.RED, [EDGE, 9]))
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_top = 43
	var text := UiKit.wrap(UiKit.label(_menu.message, 21, UiKit.WHITE, true))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(text)
	add_child(bar)
