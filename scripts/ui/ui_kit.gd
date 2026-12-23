class_name UiKit
extends RefCounted
## Wspolny wyglad menu w stylu KayKit: kremowe karty z grubym ciemnym obrysem, przyciski
## z "podloga" pod spodem jak klocek, font Fredoka. Wszystkie ekrany biora style stad.

const INK := Color("2b1a10")
const CREAM := Color("fbf1dc")
const CREAM_DARK := Color("ead9b8")
const MUTED := Color("7a5d45")
const AMBER := Color("f5b54a")
const AMBER_DARK := Color("b9761f")
const GOOD := Color("4f9a3a")
const BAD := Color("c8432b")
const SHADOW := Color(0.08, 0.04, 0.02, 0.55)
const OUTLINE := 4
const RADIUS := 16
## Wysokosc "podlogi" przycisku. Wcisniety przycisk opada o tyle.
const LIFT := 6

static var _font: FontVariation
static var _font_bold: FontVariation


static func font(bold := false) -> Font:
	if _font == null:
		var base := load("res://assets/fonts/Fredoka.ttf") as FontFile
		_font = FontVariation.new()
		_font.base_font = base
		var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
		_font.variation_opentype = { weight: 500 }
		_font_bold = FontVariation.new()
		_font_bold.base_font = base
		_font_bold.variation_opentype = { weight: 700 }
	return _font_bold if bold else _font


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 18
	t.set_color("font_color", "Label", INK)
	_button_styles(t, "Button", CREAM, CREAM_DARK)
	t.set_font("font", "Button", font(true))
	t.set_font_size("font_size", "Button", 20)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.35))

	var field := _flat(Color.WHITE, 12, OUTLINE)
	field.set_content_margin_all(10)
	field.content_margin_left = 14
	t.set_stylebox("normal", "LineEdit", field)
	var field_focus := field.duplicate() as StyleBoxFlat
	field_focus.border_color = AMBER_DARK
	t.set_stylebox("focus", "LineEdit", field_focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(MUTED, 0.75))
	t.set_color("selection_color", "LineEdit", Color(AMBER, 0.5))

	t.set_stylebox("panel", "PanelContainer", card())
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_hover_color", "CheckButton", INK)
	t.set_color("font_pressed_color", "CheckButton", INK)
	t.set_stylebox("grabber", "VScrollBar", _flat(MUTED, 6, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", _flat(INK, 6, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", _flat(INK, 6, 0))
	t.set_stylebox("scroll", "VScrollBar", _flat(Color(INK, 0.08), 6, 0))

	# Suwak: kremowy tor z obrysem, bursztynowe wypelnienie i okragla galka.
	var track := _flat(CREAM_DARK, 8, 3)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	var fill := _flat(AMBER, 8, 3)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _knob(CREAM))
	t.set_icon("grabber_highlight", "HSlider", _knob(Color.WHITE))

	# Rozwijana lista wyglada jak przycisk, a jej menu jak karta.
	t.set_icon("arrow", "OptionButton", _arrow())
	t.set_constant("arrow_margin", "OptionButton", 14)
	var popup := _flat(CREAM, 12, 3)
	popup.set_content_margin_all(6)
	t.set_stylebox("panel", "PopupMenu", popup)
	var popup_hover := _flat(AMBER, 8, 0)
	t.set_stylebox("hover", "PopupMenu", popup_hover)
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_font("font", "PopupMenu", font(true))
	t.set_font_size("font_size", "PopupMenu", 17)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_icon("radio_unchecked", "PopupMenu", ImageTexture.new())
	t.set_icon("radio_checked", "PopupMenu", ImageTexture.new())
	return t


## Galka suwaka z SVG, ostra w kazdej rozdzielczosci (26 px rysowane piksel po pikselu bylo rozmyte).
static func _knob(face: Color) -> Texture2D:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="26" height="26" viewBox="0 0 26 26">' \
		+ '<circle cx="13" cy="13" r="11" fill="#%s" stroke="#%s" stroke-width="3.6"/></svg>' % [face.to_html(false), INK.to_html(false)]
	return DPITexture.create_from_string(svg)


## Strzalka listy rozwijanej: gladki szewron z SVG (piksele recznie dawaly poszarpana krawedz).
static func _arrow() -> Texture2D:
	var ink := INK.to_html(false)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="12" viewBox="0 0 18 12">' \
		+ '<path d="M3 3 L9 9 L15 3" fill="none" stroke="#%s" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/></svg>' % ink
	# DPITexture rysuje SVG od nowa przy skalowaniu okna, wiec strzalka jest ostra w kazdej rozdzielczosci.
	return DPITexture.create_from_string(svg)


## Przycisk glowny (bursztynowy). Pozostale sa kremowe.
static func primary(button: Button) -> Button:
	if not button.has_meta("cue"):
		button.set_meta("cue", UiSound.Cue.CONFIRM)
	var t := Theme.new()
	_button_styles(t, "Button", AMBER, AMBER_DARK)
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(state, t.get_stylebox(state, "Button"))
	return button


static func _button_styles(t: Theme, type: String, face: Color, _base: Color) -> void:
	t.set_stylebox("normal", type, _button_box(face, LIFT, 0))
	# Pod kursorem przycisk unosi sie o 2 px i jasnieje, a wcisniety opada na podloge.
	t.set_stylebox("hover", type, _button_box(face.lightened(0.18), LIFT + 2, 2))
	t.set_stylebox("pressed", type, _button_box(face.darkened(0.06), 0, -LIFT))
	t.set_stylebox("hover_pressed", type, _button_box(face.darkened(0.06), 0, -LIFT))
	t.set_stylebox("disabled", type, _button_box(face.lerp(Color("bfae94"), 0.6), LIFT, 0))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())


## Kloc: twarz przycisku, a pod nia "podloga" z grubszej dolnej krawedzi obrysu. Dol podlogi stoi
## zawsze na dolnej krawedzi kontrolki, a twarz przesuwa sie o `rise` w gore (ujemne: w dol).
## Marginesy tresci licza sie od twarzy, wiec tekst jest zawsze na srodku twarzy w pionie.
static func _button_box(face: Color, lift: int, rise: int) -> StyleBoxFlat:
	var box := _flat(face, 14, OUTLINE)
	box.border_width_bottom = OUTLINE + lift
	box.expand_margin_top = rise
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = OUTLINE + 6 - rise
	box.content_margin_bottom = OUTLINE + lift + 6
	return box


static func card(color := CREAM) -> StyleBoxFlat:
	var box := _flat(color, RADIUS + 4, OUTLINE)
	box.set_content_margin_all(24)
	box.shadow_color = SHADOW
	box.shadow_size = 0
	box.shadow_offset = Vector2(0, 8)
	box.shadow_size = 2
	return box


static func row_box(highlight := false) -> StyleBoxFlat:
	var box := _flat(Color("fffaf0") if not highlight else Color("fde7b8"), 14, 3)
	box.set_content_margin_all(10)
	box.content_margin_left = 12
	box.content_margin_right = 14
	return box


## Odstep miedzy okraglym awatarem a krawedzia pigulki. Promien pigulki = promien awatara + odstep,
## dzieki czemu oba luki sa wspolsrodkowe.
const CHIP_PAD := 6


## Ciemna, polprzezroczysta pigulka na tle sceny (konto, komunikaty). `inner` to wysokosc tresci.
static func chip(inner := 36) -> StyleBoxFlat:
	var box := _flat(Color(0.1, 0.06, 0.04, 0.72), inner / 2 + CHIP_PAD, 0)
	box.content_margin_left = CHIP_PAD
	box.content_margin_right = 18
	box.content_margin_top = CHIP_PAD
	box.content_margin_bottom = CHIP_PAD
	return box


static func _flat(color: Color, radius: int, border: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border)
	box.border_color = INK
	box.anti_aliasing = true
	return box


static func label(text: String, size := 18, color := INK, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font(true))
	return l


## Napis, ktorego nie tlumaczymy (nick gracza, nazwa gry, liczby).
static func name_label(text: String, size := 18, color := INK, bold := false) -> Label:
	var l := label(text, size, color, bold)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## Duzy napis na tle sceny: kremowy z grubym obrysem, jak logo.
static func title(text: String, size := 72) -> Label:
	var l := label(text, size, CREAM, true)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(8, size / 6))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_y", maxi(4, size / 14))
	l.add_theme_constant_override("shadow_offset_x", 0)
	return l


## `on_pressed` moze przyjac sam przycisk (func(b: Button)), gdy akcja go zmienia (np. cooldown).
## Nie lapcie przycisku w lambdzie przed przypisaniem: lambda bierze wartosc z chwili utworzenia
## (null), a w eksporcie release wywolanie metody na null wywala gre.
static func button(text: String, on_pressed: Callable, cue := UiSound.Cue.PRESS) -> Button:
	var b := Button.new()
	b.text = text
	if on_pressed.get_argument_count() == 1:
		b.pressed.connect(on_pressed.bind(b))
	else:
		b.pressed.connect(on_pressed)
	return feel(b, cue)


## Zycie przycisku: raczka, dzwiek i sprezynowanie pod kursorem, ugniecenie przy wcisnieciu
## i odbicie po kliknieciu. Styl "hover" dodatkowo unosi i rozjasnia twarz przycisku.
## `cue` to dzwiek klikniecia (np. potwierdzenie dla glownych akcji, powrot dla "Wroc").
static func feel(b: BaseButton, cue := UiSound.Cue.PRESS) -> BaseButton:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		UiSound.play(UiSound.Cue.HOVER)
		_spring(b, Vector2.ONE * float(b.get_meta("hover_scale", HOVER_SCALE)), 0.0))
	b.mouse_exited.connect(func(): _spring(b, Vector2.ONE, 0.0))
	b.button_down.connect(func():
		if not b.disabled:
			_spring(b, PRESS_SQUASH, 0.0, 0.08))
	b.button_up.connect(func(): _spring(b, Vector2.ONE * (float(b.get_meta("hover_scale", HOVER_SCALE)) if b.is_hovered() else 1.0), 0.0))
	b.pressed.connect(func():
		# Przycisk glowny (UiKit.primary) brzmi jak potwierdzenie. Ruch tylko
		# przy zmianie stanu, wiec wystarczy sprezyste wcisniecie.
		UiSound.play(b.get_meta("cue", cue)))
	return b


const HOVER_SCALE := 1.04
## Przy wcisnieciu przycisk jest nizszy i szerszy, jak gumowy.
const PRESS_SQUASH := Vector2(1.04, 0.9)


## Sprezyste przejscie skali i lekkiego przechylenia (stopnie).
static func _spring(c: Control, target: Vector2, tilt: float, time := 0.35) -> void:
	if not c.is_inside_tree():
		return
	if c.has_meta("_spring"):
		var old: Tween = c.get_meta("_spring")
		if old != null and old.is_valid():
			old.kill()
	var tween := c.create_tween().set_parallel().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if time < 0.15:
		tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(c, "scale", target, time)
	tween.tween_property(c, "rotation_degrees", tilt, time)
	c.set_meta("_spring", tween)


## Wejscie elementu: lekko sie powieksza i pojawia. `delay` pozwala ustawic kilka w kolejce.
## Krotko (0,15 s), zeby nie kazac graczowi czekac na menu.
static func pop_in(c: Control, delay := 0.0, from := Vector2(0.96, 0.96)) -> void:
	c.modulate.a = 0.0
	c.scale = from
	c.resized.connect(func(): c.pivot_offset = c.size / 2.0)
	var tween := c.create_tween().set_parallel()
	tween.tween_property(c, "modulate:a", 1.0, 0.1).set_delay(delay)
	tween.tween_property(c, "scale", Vector2.ONE, 0.15).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Przelacznik segmentowy: jedna wglebiona szyna, a na niej opcje. Wybrana opcja to uniesiona
## bursztynowa pigulka, pozostale sa plaskim tekstem na szynie. Dzieki temu wyglada jak wybor,
## a nie jak rzad osobnych przyciskow. `options` to tablica par [wartosc, napis].
static func segmented(options: Array, selected: Variant, on_select: Callable, font_size := 17) -> Control:
	var track := PanelContainer.new()
	var track_style := _flat(Color("e2cca3"), 14, 3)
	track_style.set_content_margin_all(4)
	track.add_theme_stylebox_override("panel", track_style)
	var row := hbox(4)
	track.add_child(row)
	for option in options:
		var b := Button.new()
		b.text = option[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", font_size)
		b.set_meta("cue", UiSound.Cue.TOGGLE)
		# Na waskiej szynie przycisk ledwo sie powieksza.
		b.set_meta("hover_scale", 1.03)
		var chosen: bool = option[0] == selected
		_segment_styles(b, chosen)
		var value: Variant = option[0]
		b.pressed.connect(func(): if not chosen: on_select.call(value))
		row.add_child(feel(b, UiSound.Cue.TOGGLE))
	return track


## Style jednego segmentu. Marginesy tresci sa takie same w obu wariantach, wiec napisy
## wybranej i niewybranej opcji stoja w jednej linii.
static func _segment_styles(b: Button, chosen: bool) -> void:
	const BORDER := 3
	const SEGMENT_LIFT := 3
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box: StyleBoxFlat
		if chosen:
			var face := AMBER.lightened(0.12) if state == "hover" else AMBER
			box = _flat(face, 10, BORDER)
			box.border_width_bottom = BORDER + SEGMENT_LIFT
		else:
			var tint := 0.0
			if state == "hover":
				tint = 0.08
			elif state == "pressed" or state == "hover_pressed":
				tint = 0.14
			box = _flat(Color(INK, tint), 10, 0)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = BORDER + 5
		box.content_margin_bottom = BORDER + SEGMENT_LIFT + 5
		b.add_theme_stylebox_override(state, box)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if chosen:
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
	else:
		b.add_theme_color_override("font_color", MUTED)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)


static func vbox(gap := 12) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	return box


static func hbox(gap := 12) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	return box


## Awatar w ramce. `round` daje kolo (np. w pigulce), inaczej zaokraglony kwadrat.
## Obrazek jest pierwszym dzieckiem ramki: avatar_rect(...).get_child(0) as TextureRect.
static func avatar_rect(texture: Texture2D, size := 40, round := false, border := 3) -> Control:
	var frame := PanelContainer.new()
	var box := _flat(CREAM_DARK, size / 2 if round else 10, border)
	box.set_content_margin_all(0)
	frame.add_theme_stylebox_override("panel", box)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var rect := TextureRect.new()
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.texture = texture
	frame.add_child(rect)
	return frame


## Karta na srodku ekranu o stalej szerokosci.
static func centered_panel(parent: Control, width: float) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	center.add_child(panel)
	var content := vbox(14)
	panel.add_child(content)
	return content


## Tresc przewijanej listy z marginesem: przycisk powiekszony na najechaniu (HOVER_SCALE) nie jest
## wtedy uciety przez krawedz ScrollContainera.
static func scroll_padding(content: Control, pad := 12) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, pad)
	margin.add_child(content)
	return margin


## Krotki komunikat na gorze ekranu, nad kartami menu, ze akcja sie udala (albo nie). Dziala w menu i w grze.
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
		var column := VBoxContainer.new()
		column.name = "Lista"
		# Na samej gorze, w pasku 0-28 px, ktory zostaje wolny nad kartami menu i ustawien.
		column.set_anchors_preset(Control.PRESET_CENTER_TOP)
		column.grow_horizontal = Control.GROW_DIRECTION_BOTH
		column.offset_top = 6
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", 8)
		layer.add_child(column)
	var list := layer.get_node("Lista") as VBoxContainer
	var card_node := PanelContainer.new()
	var style := plank(6)
	style.content_margin_left = 16
	style.content_margin_right = 16
	card_node.add_theme_stylebox_override("panel", style)
	card_node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label_node := label(text, 15, CREAM if good else Color("ff8f78"), true)
	label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card_node.add_child(label_node)
	list.add_child(card_node)
	pop_in(card_node)
	UiSound.play(UiSound.Cue.CONFIRM if good else UiSound.Cue.ERROR)
	var tween := card_node.create_tween()
	tween.tween_interval(2.2)
	tween.tween_property(card_node, "modulate:a", 0.0, 0.35)
	tween.tween_callback(card_node.queue_free)


## Blokuje przycisk na chwile po kliknieciu, zeby nie dalo sie spamowac akcji.
static func cooldown(button: BaseButton, seconds := 2.0) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree():
		return
	button.disabled = true
	# Slaba referencja: przycisk moze zniknac (przebudowa panelu), zanim minie czas.
	var ref: WeakRef = weakref(button)
	button.get_tree().create_timer(seconds).timeout.connect(func():
		var alive: BaseButton = ref.get_ref() as BaseButton
		if alive != null:
			alive.disabled = false)


## Tabliczka: ciemne drewno pod HUD-em na tle sceny. Jedna na grupe informacji.
const PLANK := Color(0.16, 0.1, 0.06, 0.82)


static func plank(pad := 12) -> StyleBoxFlat:
	var box := _flat(PLANK, 14, 0)
	box.set_content_margin_all(pad)
	return box


## Kafelek klawisza: jasny kwadrat z obrysem i nazwa klawisza (E, LPM, Tab).
static func keycap(text: String, size := 16) -> PanelContainer:
	var key := PanelContainer.new()
	var style := _flat(CREAM, 6, 2)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 0
	style.content_margin_bottom = 1
	style.border_width_bottom = 3
	key.add_theme_stylebox_override("panel", style)
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label_node := label(text, size, INK, true)
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.add_child(label_node)
	return key


## Tekst z klawiszami: "[E]" w zdaniu zamienia sie w podswietlony kafelek klawisza. Zawija sie
## do szerokosci `width` (0 = bez zawijania).
static func rich_label(text: String, size := 16, color := CREAM, bold := true, width := 0.0) -> RichTextLabel:
	var rich := RichTextLabel.new()
	rich.bbcode_enabled = true
	rich.fit_content = true
	rich.scroll_active = false
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.add_theme_font_override("normal_font", font(bold))
	rich.add_theme_font_override("bold_font", font(true))
	rich.add_theme_font_size_override("normal_font_size", size)
	rich.add_theme_font_size_override("bold_font_size", size)
	rich.add_theme_color_override("default_color", color)
	if width > 0.0:
		rich.custom_minimum_size.x = width
		rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		rich.autowrap_mode = TextServer.AUTOWRAP_OFF
	# Na jasnej karcie (ciemny tekst) klawisz jest ciemny, na tabliczce jasny.
	rich.text = keys_bbcode(text, color.get_luminance() < 0.5)
	return rich


static func keys_bbcode(text: String, on_light := false) -> String:
	var key_bg := INK if on_light else CREAM
	var key_fg := CREAM if on_light else INK
	var out := ""
	var i := 0
	while i < text.length():
		var open := text.find("[", i)
		if open < 0:
			out += text.substr(i)
			break
		var close := text.find("]", open)
		if close < 0:
			out += text.substr(i)
			break
		out += text.substr(i, open - i)
		var key := text.substr(open + 1, close - open - 1)
		# Waskie odstepy po obu stronach, zeby podswietlenie nie sklejalo sie z sasiednim slowem.
		out += "\u2009[bgcolor=#%s][color=#%s][b]\u2009%s\u2009[/b][/color][/bgcolor]\u2009" % [key_bg.to_html(false), key_fg.to_html(false), key]
		i = close + 1
	return out
