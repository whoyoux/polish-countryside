class_name UiKit
extends RefCounted
## Wspolny wyglad interfejsu: gazetka promocyjna z wiejskiego sklepu (docs/interfejs.md). Plaski papier,
## czarne linie, wielkie liczby. Wszystkie ekrany biora stad kolory, pismo i czesci.

const RED := Color("e3121d")
## Drobne czerwone napisy na bialym.
const RED_DARK := Color("c10f19")
const YELLOW := Color("ffd900")
const BLACK := Color("111111")
const WHITE := Color("ffffff")
const GREEN := Color("19b34a")
const GREEN_DARK := Color("19803a")
## Rzeczy niedostepne. Jasniejszy bylby na bialym nieczytelny.
const GREY := Color("767676")
const TEXT := Color("444444")
const LINE := Color("dddddd")
## Wlasny wiersz albo pole na liscie.
const PALE := Color("fff7c2")
const BORDER := 4

const _BODY := preload("res://assets/fonts/SofiaSans.ttf")
const _HEAD := preload("res://assets/fonts/SofiaSansExtraCondensed.ttf")
const _HEAD_ITALIC := preload("res://assets/fonts/SofiaSansExtraCondensed-Italic.ttf")
## Naturalna wysokosc linii tych czcionek wzgledem rozmiaru pisma.
const _LINE_HEIGHT := 1.2

static var _fonts := {}


# --- Pismo ----------------------------------------------------------------------

static func _weight(base: Font, weight: int) -> FontVariation:
	var font_node := FontVariation.new()
	font_node.base_font = base
	font_node.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): weight }
	return font_node


## Zwykle pismo do zdan i podpisow.
static func font(bold := false) -> Font:
	if not _fonts.has(bold):
		_fonts[bold] = _weight(_BODY, 800 if bold else 500)
	return _fonts[bold]


## Waskie, najgrubsze pismo naglowkow i liczb. Wielkie litery potrzebuja ciasnych linii, a Godot przycina
## linie o piksele, a nie o czesc rozmiaru, wiec kazdy rozmiar ma wlasna odmiane. `line` jak line-height w CSS.
static func head_font(size: int, italic := false, line := 0.8) -> Font:
	var key := [size, italic, line]
	if not _fonts.has(key):
		var tight := _weight(_HEAD_ITALIC if italic else _HEAD, 900)
		var cut := roundi((_LINE_HEIGHT - line) / 2.0 * size)
		tight.spacing_top = -cut
		tight.spacing_bottom = -cut
		tight.spacing_glyph = -roundi(size * 0.01)
		_fonts[key] = tight
	return _fonts[key]


static func label(text: String, size := 18, color := BLACK, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", font(bold))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Napis, ktorego nie tlumaczymy (nick gracza, nazwa gry, liczby).
static func name_label(text: String, size := 18, color := BLACK, bold := false) -> Label:
	var l := label(text, size, color, bold)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## Naglowek albo liczba: waskie, grube pismo.
static func head(text: String, size: int, color := BLACK, italic := false, line := 0.8) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", head_font(size, italic, line))
	l.add_theme_constant_override("line_spacing", 0)
	return l


static func head_name(text: String, size: int, color := BLACK, italic := false, line := 0.8) -> Label:
	var l := head(text, size, color, italic, line)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## Dlugi tekst: uciety wielokropkiem (nicki, nazwy gier) zajmuje tyle miejsca, ile dostanie.
static func ellipsis(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func wrap(l: Label, width := 0.0) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


# --- Papier i kontenery -----------------------------------------------------------

## Plaska kartka. `pad`: jeden margines albo [poziomo, pionowo], albo [lewo, gora, prawo, dol].
static func paper(color := WHITE, pad: Variant = 0, border := 0, border_color := BLACK) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_border_width_all(border)
	box.border_color = border_color
	var sides: Array = pad if pad is Array else [pad]
	if sides.size() == 4:
		box.content_margin_left = sides[0]
		box.content_margin_top = sides[1]
		box.content_margin_right = sides[2]
		box.content_margin_bottom = sides[3]
	else:
		box.content_margin_left = sides[0]
		box.content_margin_right = sides[0]
		box.content_margin_top = sides[-1]
		box.content_margin_bottom = sides[-1]
	return box


## Kartka, ktora stoi krzywo. Zaokraglenie o piksel wlacza wygladzanie krawedzi.
static func tilted_paper(color: Color, pad: Variant, border := 0, border_color := BLACK) -> StyleBoxFlat:
	var box := paper(color, pad, border, border_color)
	box.set_corner_radius_all(1)
	box.anti_aliasing = true
	box.anti_aliasing_size = 1.2
	return box


static func sheet(style: StyleBox) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


## Kolorowe pole z krotkim napisem: "Gotowy", "OFERTA DNIA 1".
static func badge(text: Label, color: Color, pad: Variant = [11, 5]) -> PanelContainer:
	var box := sheet(paper(color, pad))
	box.add_child(text)
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return box


static func vbox(gap := 12) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func hbox(gap := 12) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func spacer() -> Control:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


static func line(color := BLACK, thickness := 2, vertical := false) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = color
	rule.custom_minimum_size = Vector2(thickness, 0) if vertical else Vector2(0, thickness)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


static func full_rect(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## Przyciemnienie calego ekranu pod kartka.
static func shade(alpha: float) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, alpha)
	full_rect(rect)
	return rect


## Tresc przewijanej listy z marginesem.
static func scroll_padding(content: Control, pad := 12) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, pad)
	margin.add_child(content)
	return margin


static func scroll_list(content: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return scroll


# --- Klawisze i awatary --------------------------------------------------------------

## Klawisz: czarny prostokat z jasnym napisem (E, LPM, Tab).
static func keycap(text: String, size := 19, inverted := false) -> PanelContainer:
	var key := badge(head_name(text, size, BLACK if inverted else WHITE, false, 1.0), YELLOW if inverted else BLACK,
		[roundi(size * 0.42), roundi(size * 0.2)])
	(key.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return key


## Kwadratowy awatar. Obrazek jest pierwszym dzieckiem: avatar_rect(...).get_child(0) as TextureRect.
## Bez obrazka widac pierwsza litere nicku na kolorze, ktory zalezy od nicku.
static func avatar_rect(texture: Texture2D, size := 40, nick := "") -> Control:
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(size, size)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.texture = texture
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(rect)
	var letter := head_name(nick.left(1).to_upper(), roundi(size * 0.7), WHITE, false, 1.0)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	full_rect(letter)
	letter.show_behind_parent = true
	var back := ColorRect.new()
	back.color = AVATAR_COLORS[absi(nick.hash()) % AVATAR_COLORS.size()]
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.show_behind_parent = true
	full_rect(back)
	frame.add_child(rect)
	rect.add_child(back)
	back.add_child(letter)
	letter.show_behind_parent = false
	# Litera znika, gdy Steam dosle obrazek.
	rect.draw.connect(func(): back.visible = rect.texture == null)
	back.visible = texture == null
	return frame


const AVATAR_COLORS: Array[Color] = [Color("2f74c0"), Color("3f9a4c"), Color("d9691d"), Color("6b1f3a"), Color("a8452e"), Color("444444")]


# --- Przyciski ----------------------------------------------------------------------

## `on_pressed` moze przyjac sam przycisk (func(b: Button)), gdy akcja go zmienia (np. cooldown).
## Nie lapcie przycisku w lambdzie przed przypisaniem: lambda bierze wartosc z chwili utworzenia
## (null), a w eksporcie release wywolanie metody na null wywala gre.
static func button(text: String, on_pressed: Callable, cue := UiSound.Cue.PRESS, size := 30) -> Button:
	var b := LeafButton.new(text, size)
	if on_pressed.get_argument_count() == 1:
		b.pressed.connect(on_pressed.bind(b))
	else:
		b.pressed.connect(on_pressed)
	return feel(b, cue)


## Najwazniejszy przycisk na ekranie: czerwony. Powinien byc jeden.
static func primary(b: Button) -> Button:
	if not b.has_meta("cue"):
		b.set_meta("cue", UiSound.Cue.CONFIRM)
	if b is LeafButton:
		(b as LeafButton).set_primary()
	return b


## Dzwiek, raczka i krotkie wcisniecie. Pod kursorem przycisk zmienia kolor, to robi jego styl.
## `cue` to dzwiek klikniecia (np. potwierdzenie dla glownych akcji, powrot dla "Wroc").
static func feel(b: BaseButton, cue := UiSound.Cue.PRESS) -> BaseButton:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func():
		if not b.disabled:
			UiSound.play(UiSound.Cue.HOVER))
	b.button_down.connect(func(): _push(b, PRESS_SCALE))
	b.button_up.connect(func(): _push(b, 1.0))
	# Przycisk glowny (UiKit.primary) brzmi jak potwierdzenie.
	b.pressed.connect(func(): UiSound.play(b.get_meta("cue", cue)))
	return b


const PRESS_SCALE := 0.96


static func _push(c: Control, to: float) -> void:
	if c.is_inside_tree():
		c.pivot_offset = c.size / 2.0
		c.create_tween().tween_property(c, "scale", Vector2.ONE * to, 0.06)


## Wejscie elementu: wskakuje na miejsce. `delay` pozwala ustawic kilka w kolejce.
## Krotko (0,15 s), zeby nie kazac graczowi czekac na menu.
static func recenter(control: Control) -> void:
	control.offset_left = 0.0
	control.offset_right = 0.0


static func pop_in(c: Control, delay := 0.0, from := Vector2(0.94, 0.94)) -> void:
	c.modulate.a = 0.0
	c.scale = from
	c.pivot_offset = c.size / 2.0
	c.resized.connect(func(): c.pivot_offset = c.size / 2.0)
	var tween := c.create_tween().set_parallel()
	tween.tween_property(c, "modulate:a", 1.0, 0.08).set_delay(delay)
	tween.tween_property(c, "scale", Vector2.ONE, 0.15).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Mignięcie, gdy liczba sie zmieni: element na chwile rosnie.
static func bump(c: Control, by := 1.12) -> void:
	if not c.is_inside_tree():
		return
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2.ONE * by
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Przelacznik: czarna ramka, a w niej opcje. Wybrana jest zolta. `options` to pary [wartosc, napis].
static func segmented(options: Array, selected: Variant, on_select: Callable, font_size := 18) -> Control:
	var track := sheet(paper(BLACK, 3))
	var row := hbox(3)
	track.add_child(row)
	for option in options:
		var b := Button.new()
		b.text = option[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", font_size)
		var chosen: bool = option[0] == selected
		b.add_theme_font_override("font", font(chosen))
		var faces := { "normal": YELLOW if chosen else WHITE, "hover": YELLOW if chosen else PALE, "pressed": YELLOW }
		faces["hover_pressed"] = faces.pressed
		faces["disabled"] = faces.normal
		for state: String in faces:
			b.add_theme_stylebox_override(state, paper(faces[state], [12, 7]))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var value: Variant = option[0]
		b.pressed.connect(func(): if not chosen: on_select.call(value))
		row.add_child(feel(b, UiSound.Cue.TOGGLE))
	return track


## Krotki komunikat na gorze ekranu, ze akcja sie udala (albo nie). Dziala w menu i w grze.
static func toast(from: Node, text: String, good := true) -> void:
	var root := from.get_tree().root
	var layer := root.get_node_or_null("Toasty") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "Toasty"
		layer.layer = 30
		# Komunikat znika tez wtedy, gdy gra stoi w pauzie.
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child(layer)
		var column := vbox(6)
		column.name = "Lista"
		column.set_anchors_preset(Control.PRESET_CENTER_TOP)
		column.grow_horizontal = Control.GROW_DIRECTION_BOTH
		column.offset_top = 8
		layer.add_child(column)
	var list := layer.get_node("Lista") as VBoxContainer
	var card_node := badge(label(text, 18, BLACK if good else WHITE, true), YELLOW if good else RED, [18, 8])
	(card_node.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(3)
	card_node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	list.add_child(card_node)
	pop_in(card_node)
	UiSound.play(UiSound.Cue.CONFIRM if good else UiSound.Cue.ERROR)
	var tween := card_node.create_tween()
	tween.tween_interval(2.2)
	tween.tween_property(card_node, "modulate:a", 0.0, 0.25)
	tween.tween_callback(card_node.queue_free)


## Blokuje przycisk na chwile po kliknieciu, zeby nie dalo sie spamowac akcji.
static func cooldown(b: BaseButton, seconds := 2.0) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.disabled = true
	# Slaba referencja: przycisk moze zniknac (przebudowa panelu), zanim minie czas.
	var ref: WeakRef = weakref(b)
	b.get_tree().create_timer(seconds).timeout.connect(func():
		var alive: BaseButton = ref.get_ref() as BaseButton
		if alive != null:
			alive.disabled = false)


# --- Motyw zwyklych kontrolek ----------------------------------------------------------

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 18
	t.set_color("font_color", "Label", BLACK)
	t.set_constant("line_spacing", "Label", 0)
	t.set_font("font", "Button", font(true))
	t.set_font_size("font_size", "Button", 18)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, "Button", BLACK)
	t.set_color("font_disabled_color", "Button", GREY)
	t.set_stylebox("normal", "Button", paper(WHITE, [13, 8], 3))
	t.set_stylebox("hover", "Button", paper(YELLOW, [13, 8], 3))
	t.set_stylebox("pressed", "Button", paper(YELLOW, [13, 8], 3))
	t.set_stylebox("disabled", "Button", paper(WHITE, [13, 8], 3, Color("bbbbbb")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	t.set_stylebox("normal", "LineEdit", paper(WHITE, [13, 9], 3))
	t.set_stylebox("focus", "LineEdit", paper(PALE, [13, 9], 3))
	t.set_font_size("font_size", "LineEdit", 18)
	for key in ["font_color", "caret_color", "font_selected_color", "clear_button_color", "clear_button_color_pressed"]:
		t.set_color(key, "LineEdit", BLACK)
	t.set_color("font_placeholder_color", "LineEdit", GREY)
	t.set_color("selection_color", "LineEdit", YELLOW)

	t.set_stylebox("panel", "PanelContainer", paper(WHITE, 24))
	for part: Array in [["grabber", BLACK], ["grabber_highlight", RED], ["grabber_pressed", RED]]:
		t.set_stylebox(part[0], "VScrollBar", paper(part[1], 5))
	t.set_stylebox("scroll", "VScrollBar", paper(LINE, 5))

	# Suwak: czarny tor, zolte wypelnienie i czerwony uchwyt.
	t.set_stylebox("slider", "HSlider", paper(BLACK, [0, 7]))
	var fill := paper(YELLOW, [0, 7], 3)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _block(RED))
	t.set_icon("grabber_highlight", "HSlider", _block(RED_DARK))
	t.set_icon("grabber_disabled", "HSlider", _block(GREY))

	t.set_icon("arrow", "OptionButton", _arrow())
	t.set_constant("arrow_margin", "OptionButton", 14)
	t.set_font("font", "OptionButton", font())
	t.set_stylebox("panel", "PopupMenu", paper(WHITE, 3, 3))
	t.set_stylebox("hover", "PopupMenu", paper(YELLOW))
	t.set_color("font_color", "PopupMenu", BLACK)
	t.set_color("font_hover_color", "PopupMenu", BLACK)
	t.set_font_size("font_size", "PopupMenu", 18)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_icon("radio_unchecked", "PopupMenu", ImageTexture.new())
	t.set_icon("radio_checked", "PopupMenu", ImageTexture.new())
	return t


## DPITexture rysuje SVG od nowa przy skalowaniu okna, wiec ksztalt jest ostry w kazdej rozdzielczosci.
static func _block(color: Color) -> Texture2D:
	return DPITexture.create_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="14" height="35"><rect width="14" height="35" fill="#%s"/></svg>' % color.to_html(false))


static func _arrow() -> Texture2D:
	return DPITexture.create_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="18" height="14"><path d="M1 1h16L9 13z" fill="#%s"/></svg>' % BLACK.to_html(false))
