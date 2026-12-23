class_name SettingsPanel
extends CenterContainer
## Ustawienia w czterech zakladkach: grafika, dzwiek, sterowanie, klawisze. Kazda zmiana od razu
## trafia do Settings (i jest zapisywana), wiec nie ma przycisku "Zapisz". Uzywane w menu i w pauzie.

enum Tab { GRAPHICS, AUDIO, CONTROLS, KEYS }

const WIDTH := 760.0
const CONTENT_HEIGHT := 400.0
const CONTROL_WIDTH := 330.0

## Gracz kliknal "Gotowe". Panel nie usuwa sie sam, robi to ten, kto go pokazal.
signal closed

## Zakladka otwierana na starcie (testy zrzutow: --settings-tab=N).
static var start_tab := Tab.GRAPHICS
var _tab := start_tab
## Test zrzutow (--settings-scroll): zakladka przewinieta do konca.
static var start_scrolled := false
var _content: VBoxContainer
var _tabs_row: Control
var _status: Label
## Akcja czekajaca na nowy klawisz albo pusty tekst.
var _capturing := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = WIDTH
	add_child(panel)
	var box := UiKit.vbox(14)
	panel.add_child(box)
	box.add_child(UiKit.label("Ustawienia", 32, UiKit.INK, true))
	_tabs_row = Control.new()
	_tabs_row.custom_minimum_size.y = 52
	box.add_child(_tabs_row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = CONTENT_HEIGHT
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content = UiKit.vbox(10)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(UiKit.scroll_padding(_content))
	box.add_child(scroll)
	_status = UiKit.label("", 15, UiKit.MUTED)
	box.add_child(_status)
	var buttons := UiKit.hbox(10)
	buttons.add_child(UiKit.button("Przywróć domyślne", func():
		_reset_tab()
		UiKit.toast(self, "Przywrócono domyślne ustawienia tej zakładki")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	buttons.add_child(UiKit.primary(UiKit.button("Gotowe", close)))
	box.add_child(buttons)
	_rebuild()
	if start_scrolled:
		_scroll_to_end.call_deferred(scroll)


func close() -> void:
	_capturing = ""
	Voice.loopback = false
	closed.emit()


func _rebuild() -> void:
	for child in _tabs_row.get_children():
		child.queue_free()
	var tabs := UiKit.segmented([[Tab.GRAPHICS, "Grafika"], [Tab.AUDIO, "Dźwięk"], [Tab.CONTROLS, "Sterowanie"], [Tab.KEYS, "Klawisze"]],
		_tab, func(value):
			_tab = value
			_status.text = ""
			_rebuild())
	tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tabs_row.add_child(tabs)
	for child in _content.get_children():
		child.queue_free()
	match _tab:
		Tab.GRAPHICS: _build_graphics()
		Tab.AUDIO: _build_audio()
		Tab.CONTROLS: _build_controls()
		Tab.KEYS: _build_keys()
	_build_options()


# --- Wiersze ------------------------------------------------------------------

func _row(title: String, control: Control, hint := "") -> void:
	var line := UiKit.hbox(16)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var texts := UiKit.vbox(0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_child(UiKit.label(title, 18, UiKit.INK, true))
	if not hint.is_empty():
		var small := UiKit.label(hint, 14, UiKit.MUTED)
		small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(small)
	line.add_child(texts)
	control.custom_minimum_size.x = CONTROL_WIDTH
	line.add_child(control)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_box())
	panel.add_child(line)
	_content.add_child(panel)


## Wybor jednej z kilku wartosci ustawienia.
func _choice(key: String, options: Array, font_size := 16) -> Control:
	return UiKit.segmented(options, Settings.value(key), func(value):
		Settings.set_value(key, value)
		_rebuild(), font_size)


func _toggle(key: String, on_text := "Wł.", off_text := "Wył.") -> Control:
	return _choice(key, [[true, on_text], [false, off_text]])


func _list(key: String, names: Array) -> Control:
	var option := OptionButton.new()
	for i in names.size():
		option.add_item(names[i], i)
	option.select(clampi(int(Settings.value(key)), 0, names.size() - 1))
	option.item_selected.connect(func(index: int): Settings.set_value(key, index))
	UiKit.feel(option)
	return option


## Suwak z wartoscia obok. `format` zamienia wartosc na napis, np. procenty.
func _slider(key: String, min_value: float, max_value: float, step: float, format: Callable, disabled := false) -> Control:
	var line := UiKit.hbox(12)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = float(Settings.value(key))
	slider.editable = not disabled
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var shown := UiKit.label(format.call(slider.value), 17, UiKit.INK, true)
	shown.custom_minimum_size.x = 64
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(value: float):
		shown.text = format.call(value)
		# Tykniecie rosnie z wartoscia, wiec slychac, w ktora strone idzie suwak.
		UiSound.play(UiSound.Cue.SLIDER, lerpf(0.8, 1.5, inverse_lerp(min_value, max_value, value)))
		Settings.set_value(key, value))
	if disabled:
		line.modulate.a = 0.45
	line.add_child(slider)
	line.add_child(shown)
	return line


static func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


# --- Zakladki -------------------------------------------------------------------

func _build_graphics() -> void:
	_row("Jakość", _choice("graphics", [[Settings.Graphics.LOW, "Niska"], [Settings.Graphics.MEDIUM, "Średnia"], [Settings.Graphics.HIGH, "Wysoka"]]),
		"Cienie, wygładzanie krawędzi i efekty światła.")
	_row("Tryb okna", _choice("window_mode", [[Settings.WindowMode.WINDOWED, "Okno"], [Settings.WindowMode.BORDERLESS, "Bez ramki"], [Settings.WindowMode.EXCLUSIVE, "Pełny"]], 15))
	var sizes := ["Bez zmian"]
	for size in Settings.WINDOW_SIZES.slice(1):
		sizes.append("%d × %d" % [size.x, size.y])
	_row("Rozmiar okna", _list("window_size", sizes), "Działa tylko w trybie okna.")
	_row("Synchronizacja pionowa", _toggle("vsync"), "Usuwa rwanie obrazu kosztem odrobiny opóźnienia.")
	var limits := []
	for limit in Settings.FPS_LIMITS:
		limits.append("Bez limitu" if limit == 0 else tr("%d kl./s") % limit)
	_row("Limit klatek", _list("fps_limit", limits))
	_row("Automatyczna rozdzielczość", _toggle("render_auto"), "Obniża rozdzielczość 3D, gdy karta graficzna nie nadąża.")
	_row("Rozdzielczość 3D", _slider("render_scale", 0.5, 1.0, 0.05, _percent, bool(Settings.value("render_auto"))),
		"Ręcznie, gdy automat jest wyłączony.")
	_row("Rozmiar interfejsu", _slider("ui_size", Settings.UI_SIZE_MIN, Settings.UI_SIZE_MAX, 0.05, _percent))


func _build_audio() -> void:
	_row("Głośność", _slider("volume", 0.0, 1.0, 0.01, _percent), "Wszystkie dźwięki gry.")
	_row("Głośność głosów", _slider("voice_volume", 0.0, 2.0, 0.05, _percent), "Jak głośno słychać innych graczy.")
	_row("Mikrofon", _choice("voice_mode", [[Voice.Mode.PUSH_TO_TALK, "Pod klawiszem"], [Voice.Mode.OPEN, "Otwarty"], [Voice.Mode.OFF, "Wyłączony"]], 15),
		tr("Pod klawiszem mówisz, trzymając %s. Urządzenie wybierasz w Steam → Ustawienia → Głos.") % Keybinds.label_of("voice"))
	_row("Głośność mikrofonu", _slider("mic_volume", 0.0, 2.0, 0.05, _percent), "Jak głośno słyszą Cię inni gracze.")
	if Voice.is_available():
		var test := UiKit.button("Zakończ test" if Voice.loopback else "Usłysz siebie", func():
			Voice.loopback = not Voice.loopback
			_rebuild())
		if Voice.loopback:
			UiKit.primary(test)
		_row("Test mikrofonu", test, "Twój głos wraca do słuchawek, tak jak usłyszą go inni.")
	else:
		_row("Test mikrofonu", UiKit.label("Wymaga Steama", 16, UiKit.MUTED), "Czat głosowy działa przez Steam.")


func _build_controls() -> void:
	_row("Czułość myszy", _slider("sensitivity", 0.2, 3.0, 0.05, func(v: float): return "%.2f" % v))
	_row("Odwróć oś Y", _toggle("invert_y", "Tak", "Nie"))
	_row("Pole widzenia", _slider("fov", 60.0, 110.0, 1.0, func(v: float): return "%d°" % roundi(v)))
	_row("Wstrząsy kamery", _slider("camera_shake", 0.0, 1.0, 0.05, _percent), "Np. przy lądowaniu po skoku.")
	_row("Kucanie", _choice("toggle_crouch", [[false, "Przytrzymaj"], [true, "Przełącz"]]))


func _build_keys() -> void:
	for entry: Dictionary in Keybinds.ACTIONS:
		var action: String = entry.action
		var key := UiKit.button("Naciśnij klawisz…" if _capturing == action else Keybinds.label_of(action), func():
			_capturing = action
			_status.text = tr("Naciśnij nowy klawisz albo przycisk myszy dla: %s. Esc anuluje.") % tr(entry.label)
			_rebuild())
		if _capturing == action:
			UiKit.primary(key)
		_row(entry.label, key)


func _input(event: InputEvent) -> void:
	if _capturing.is_empty() or not is_visible_in_tree():
		return
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	if key == null and mouse == null:
		return
	if not event.pressed or (key != null and key.echo):
		return
	get_viewport().set_input_as_handled()
	var action := _capturing
	_capturing = ""
	if key != null and key.physical_keycode == KEY_ESCAPE and action != "pause":
		_status.text = "Anulowano."
	else:
		var swapped := Settings.assign_keybind(action, event)
		_status.text = tr("Klawisz zamieniony z akcją: %s.") % tr(swapped) if not swapped.is_empty() else "Zapisano."
	# Klikniecie, ktore przypisalo przycisk myszy, nie moze od razu wcisnac innego przycisku.
	_rebuild.call_deferred()


func _reset_tab() -> void:
	match _tab:
		Tab.KEYS:
			Settings.reset_keybinds()
		_:
			var keys := {
				Tab.GRAPHICS: ["graphics", "window_mode", "window_size", "vsync", "fps_limit", "render_auto", "render_scale", "ui_size"],
				Tab.AUDIO: ["volume", "voice_volume", "voice_mode", "mic_volume"],
				Tab.CONTROLS: ["sensitivity", "invert_y", "fov", "camera_shake", "toggle_crouch"],
			}
			for key: String in keys[_tab]:
				Settings.set_value(key, Settings.default_of(key))
			for option: Dictionary in SettingsOptions.for_tab(_tab):
				Settings.set_value(option.key, Settings.default_of(option.key))
	_status.text = "Przywrócono domyślne."
	_rebuild()


## Wiersze z danych SettingsOptions.OPTIONS, na koncu zakladki.
func _build_options() -> void:
	for option: Dictionary in SettingsOptions.for_tab(_tab):
		var key: String = option.key
		var control: Control
		match String(option.type):
			"toggle":
				control = _toggle(key, option.get("on", "Wł."), option.get("off", "Wył."))
			"choice":
				control = _choice(key, option.options, int(option.get("font", 16)))
			"list":
				control = _list(key, option.names)
			"slider":
				control = _slider(key, float(option.min), float(option.max), float(option.step), _option_format(String(option.get("format", "percent"))))
		if control != null:
			_row(String(option.title), control, String(option.get("hint", "")))


static func _option_format(format: String) -> Callable:
	match format:
		"int":
			return func(v: float): return "%d" % roundi(v)
		"float":
			return func(v: float): return "%.2f" % v
		"degrees":
			return func(v: float): return "%d°" % roundi(v)
	return _percent


func _scroll_to_end(scroll: ScrollContainer) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
