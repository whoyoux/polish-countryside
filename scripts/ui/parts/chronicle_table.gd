class_name ChronicleTable
extends VBoxContainer
## Wpisy kroniki jeden pod drugim: tytul, kto go nosi i za co, a po prawej liczby. Wpisy sa z ChronicleRules.rows().

const Rules := preload("res://scripts/gameplay/chronicle_rules.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")

## Uczynki w kolumnach i ich podpisy.
const COLUMNS := { "cans": "Puszki", "drinks": "Kolejki", "ditch": "Rowy", "stolen": "Cudze" }
const COLUMN_WIDTH := 86.0


func _init() -> void:
	add_theme_constant_override("separation", 9)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func fill(rows: Array) -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var captions := UiKit.hbox(0)
	captions.add_child(UiKit.spacer())
	for deed: String in COLUMNS:
		captions.add_child(_cell(UiKit.label(COLUMNS[deed], 18, UiKit.TEXT, true)))
	add_child(captions)
	for row: Dictionary in rows:
		add_child(UiKit.line())
		add_child(_entry(row))


func _entry(row: Dictionary) -> Control:
	var entry := UiKit.hbox(0)
	var texts := UiKit.vbox(3)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_child(texts)
	var title := UiKit.head(Rules.title_of(row.t), 50, UiKit.RED, true, 0.9)
	title.uppercase = true
	texts.add_child(title)
	var who := UiKit.hbox(12)
	who.add_child(_nick(String(row.n), 22))
	who.add_child(UiKit.ellipsis(UiKit.name_label(reason_of(row), 19, UiKit.TEXT)))
	texts.add_child(who)
	var victims := Rules.victims_of(row.s)
	if not victims.is_empty():
		var names := ", ".join(victims.map(func(victim: Array) -> String: return "%s (%d)" % victim))
		texts.add_child(UiKit.ellipsis(UiKit.name_label(tr("Czyje puszki: %s") % names, 17, UiKit.TEXT)))
	for deed: String in COLUMNS:
		var amount := int(row.s.get(deed, 0))
		entry.add_child(_cell(UiKit.head_name(str(amount), 54, UiKit.BLACK if amount > 0 else UiKit.GREY, false, 1.0)))
	return entry


## Bardzo dlugi nick nie moze zabrac calego miejsca.
static func _nick(text: String, size: int) -> Label:
	var nick := UiKit.name_label(text, size, UiKit.BLACK, true)
	var width := UiKit.font(true).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if width > 230.0:
		UiKit.ellipsis(nick)
		nick.size_flags_horizontal = Control.SIZE_FILL
		nick.custom_minimum_size.x = 230.0
	return nick


## Za co jest ten tytul, juz przetlumaczone.
static func reason_of(row: Dictionary) -> String:
	if not Rules.TITLES.has(row.t):
		return _translated(Rules.IDLE[row.t][1])
	var amount := int(row.s.get(row.t, 0))
	return _translated(Rules.TITLES[row.t][1]) % (Catalog.format_money(amount) if row.t in Rules.MONEY else amount)


static func _translated(text: String) -> String:
	return String(TranslationServer.translate(text))


static func _cell(label: Label) -> Label:
	label.custom_minimum_size.x = COLUMN_WIDTH
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label
