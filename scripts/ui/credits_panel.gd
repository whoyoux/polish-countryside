class_name CreditsPanel
extends CenterContainer
## Ekran "Twórcy i licencje" z menu glownego: kto zrobil gre, z czyich zasobow korzysta i teksty
## licencji, ktorych wymagaja (Godot i jego komponenty, GodotSteam, czcionka Sofia Sans). Lista zasobow
## jest tez w docs/licencje.md. Nowy zasob dopisz w ENTRIES i tam.

## Gracz kliknal "Gotowe". Panel nie usuwa sie sam, robi to ten, kto go pokazal.
signal closed

const PAGE := Vector2(980, 666)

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
	["Czcionki", [
		["Sofia Sans, Sofia Sans Extra Condensed", "The Sofia Sans Project Authors. SIL Open Font License 1.1, tekst niżej"],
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
	["Sofia Sans", "res://assets/fonts/OFL.txt"],
]

var _content: VBoxContainer
var _scroll: ScrollContainer
var _full_button: Button


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var leaf := Leaf.new("Twórcy i licencje", PAGE)
	add_child(leaf)
	_content = UiKit.vbox(10)
	var padded := UiKit.scroll_padding(_content, 27)
	_scroll = UiKit.scroll_list(padded)
	leaf.body.add_child(_scroll)
	leaf.add_foot(UiKit.spacer())
	leaf.add_main(UiKit.button("Gotowe", func(): closed.emit(), UiSound.Cue.BACK, 56))
	_fill()
	UiKit.pop_in(leaf)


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
	if _content.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 8
		_content.add_child(gap)
	_content.add_child(UiKit.head(text, 37, UiKit.RED, false, 1.0))
	_content.add_child(UiKit.line())


func _entry(name_text: String, about: String) -> void:
	var texts := UiKit.vbox(1)
	texts.add_child(UiKit.wrap(UiKit.label(name_text, 19, UiKit.BLACK, true)))
	if not about.is_empty():
		texts.add_child(UiKit.wrap(UiKit.label(about, 16, UiKit.TEXT)))
	_content.add_child(texts)


func _text(text: String) -> void:
	# Teksty licencji zostaja w oryginale; tlumaczy sie tylko nasze zdanie (dokladny klucz).
	_content.add_child(UiKit.wrap(UiKit.label(text, 15, UiKit.TEXT)))


## Pelne teksty licencji komponentow sa dlugie, wiec budujemy je dopiero na prosbe.
func _show_full_licenses() -> void:
	var index := _full_button.get_index()
	_full_button.queue_free()
	var info := Engine.get_license_info()
	var names := info.keys()
	names.sort()
	var nodes: Array[Control] = []
	for license: String in names:
		var title := UiKit.label(license, 19, UiKit.BLACK, true)
		var body := UiKit.wrap(UiKit.label(String(info[license]).strip_edges(), 14, UiKit.TEXT))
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
