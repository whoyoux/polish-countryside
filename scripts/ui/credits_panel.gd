class_name CreditsPanel
extends CenterContainer
## Ekran "Twórcy i licencje" z menu glownego: kto zrobil gre, z czyich zasobow korzysta i teksty
## licencji, ktorych wymagaja (Godot i jego komponenty, GodotSteam, font Fredoka). Lista zasobow
## jest tez w docs/licencje.md. Nowy zasob dopisz w ENTRIES i tam.

## Gracz kliknal "Gotowe". Panel nie usuwa sie sam, robi to ten, kto go pokazal.
signal closed

const WIDTH := 820.0
const CONTENT_HEIGHT := 440.0

## Sekcje: [tytul, [[nazwa, opis], ...]].
const ENTRIES := [
	["Gra", [
		["Polish Countryside", "whoyoux i Wiktorioos"],
	]],
	["Grafika 3D", [
		["KayKit: Adventurers, Forest Nature Pack", "Kay Lousberg, kaylousberg.com. Licencja CC0"],
	]],
	["Dźwięk", [
		["Interface Sounds, UI Audio, Impact Sounds", "Kenney, kenney.nl. Licencja CC0"],
	]],
	["Czcionka", [
		["Fredoka", "The Fredoka Project Authors. SIL Open Font License 1.1, tekst niżej"],
	]],
	["Technologia", [
		["Godot Engine", "Juan Linietsky, Ariel Manzur i współtwórcy Godota. Licencja MIT, tekst niżej"],
		["GodotSteam", "GP Garcia, Chris Ridenour i współtwórcy. Licencja MIT, tekst niżej"],
		["Steamworks SDK", "Valve Corporation. Steam i logo Steam są znakami towarowymi Valve Corporation"],
	]],
]
## Pliki z pelnymi tekstami licencji (eksportowane, patrz include_filter w export_presets.cfg).
const LICENSE_FILES := [
	["GodotSteam", "res://addons/godotsteam/license.md"],
	["Fredoka", "res://assets/fonts/OFL.txt"],
]

var _content: VBoxContainer
var _scroll: ScrollContainer
var _full_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = WIDTH
	add_child(panel)
	var box := UiKit.vbox(14)
	panel.add_child(box)
	box.add_child(UiKit.label("Twórcy i licencje", 32, UiKit.INK, true))
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.y = CONTENT_HEIGHT
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content = UiKit.vbox(10)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(UiKit.scroll_padding(_content))
	box.add_child(_scroll)
	var buttons := UiKit.hbox(10)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	buttons.add_child(UiKit.primary(UiKit.button("Gotowe", func(): closed.emit(), UiSound.Cue.BACK)))
	box.add_child(buttons)
	_fill()


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _fill() -> void:
	for section: Array in ENTRIES:
		_heading(String(section[0]))
		for entry: Array in section[1]:
			_entry(String(entry[0]), String(entry[1]))
	_heading("Godot Engine")
	_text(Engine.get_license_text())
	for file: Array in LICENSE_FILES:
		var text := FileAccess.get_file_as_string(String(file[1]))
		if not text.is_empty():
			_heading(String(file[0]))
			_text(text.strip_edges())
	_heading("Komponenty silnika")
	_text("Godot zawiera biblioteki innych autorów. Ich noty i licencje:")
	for component: Dictionary in Engine.get_copyright_info():
		var lines := PackedStringArray()
		var licenses := PackedStringArray()
		for part: Dictionary in component.get("parts", []):
			for line: String in part.get("copyright", []):
				lines.append("© " + line)
			var license := String(part.get("license", ""))
			if not license.is_empty() and not licenses.has(license):
				licenses.append(license)
		_entry(String(component.get("name", "")), "\n".join(lines) + ("\n" + tr("Licencja: %s") % ", ".join(licenses) if not licenses.is_empty() else ""))
	_full_button = UiKit.button("Pokaż pełne teksty licencji komponentów", func(): _show_full_licenses())
	_content.add_child(_full_button)


func _heading(text: String) -> void:
	var title := UiKit.label(text, 22, UiKit.INK, true)
	if _content.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		_content.add_child(gap)
	_content.add_child(title)


func _entry(name_text: String, about: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_box())
	var texts := UiKit.vbox(2)
	var title := UiKit.label(name_text, 17, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title)
	if not about.is_empty():
		var small := UiKit.label(about, 14, UiKit.MUTED)
		small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(small)
	panel.add_child(texts)
	_content.add_child(panel)


func _text(text: String) -> void:
	# Teksty licencji zostaja w oryginale; tlumaczy sie tylko nasze zdanie (dokladny klucz).
	var label := UiKit.label(text, 13, UiKit.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(label)


## Pelne teksty licencji komponentow sa dlugie, wiec budujemy je dopiero na prosbe.
func _show_full_licenses() -> void:
	var index := _full_button.get_index()
	_full_button.queue_free()
	var info := Engine.get_license_info()
	var names := info.keys()
	names.sort()
	var nodes: Array[Control] = []
	for license: String in names:
		var title := UiKit.label(license, 17, UiKit.INK, true)
		var body := UiKit.label(String(info[license]).strip_edges(), 12, UiKit.MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nodes.append(title)
		nodes.append(body)
	for node in nodes:
		_content.add_child(node)
		_content.move_child(node, index)
		index += 1


## Test zrzutow (--credits-scroll=0..1): przewija liste do tego ulamka wysokosci.
func scroll_to(fraction: float) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var bar := _scroll.get_v_scroll_bar()
	_scroll.scroll_vertical = int((bar.max_value - bar.page) * clampf(fraction, 0.0, 1.0))
