class_name Hud
extends CanvasLayer
## To, co widac na ekranie w trakcie gry: celownik, podpowiedzi klawiszy, pasek sprintu i znacznik mikrofonu.

var world: World
## Znacznik "Mówisz" widoczny zawsze (zrzuty ekranu).
var force_mic := false

var _content: Control
var _hint_row: HBoxContainer
var _shown_hints: Array = []
var _stamina_box: Control
var _stamina_bar: ProgressBar
var _stamina_fill: StyleBoxFlat
var _mic_chip: Control


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_build_crosshair()
	_build_hints()
	_build_stamina()
	_build_mic()


func _build_crosshair() -> void:
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.9)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -2
	dot.offset_top = -2
	dot.offset_right = 2
	dot.offset_bottom = 2
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(dot)


## Podpowiedzi na dole ekranu: klawisz w jasnym kwadracie i co zrobi.
func _build_hints() -> void:
	_hint_row = UiKit.hbox(18)
	_hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hint_row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_row.offset_top = -90
	_hint_row.offset_bottom = -90
	_hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_hint_row)


## Pasek sprintu w lewym dolnym rogu. Pelny jest niewidoczny, bo nic wtedy nie mowi.
func _build_stamina() -> void:
	var row := UiKit.hbox(10)
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = 20
	row.offset_top = -46
	row.offset_bottom = -22
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text := UiKit.label("Sprint", 16, UiKit.CREAM, true)
	text.add_theme_color_override("font_outline_color", UiKit.INK)
	text.add_theme_constant_override("outline_size", 6)
	row.add_child(text)
	_stamina_bar = _bar(UiKit.AMBER, 220, 14)
	_stamina_bar.max_value = Player.STAMINA_MAX
	_stamina_fill = _stamina_bar.get_theme_stylebox("fill") as StyleBoxFlat
	row.add_child(_stamina_bar)
	_stamina_box = row
	_content.add_child(row)


## Znacznik nadawania, zeby bylo widac, ze mikrofon jest wlaczony.
func _build_mic() -> void:
	var chip := PanelContainer.new()
	var style := UiKit.chip(24)
	style.bg_color = Color(UiKit.GOOD, 0.85)
	style.content_margin_left = 14
	chip.add_theme_stylebox_override("panel", style)
	var text := UiKit.label("Mówisz", 17, UiKit.CREAM, true)
	text.custom_minimum_size.y = 24
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(text)
	chip.anchor_top = 1.0
	chip.anchor_bottom = 1.0
	chip.offset_left = 20
	chip.offset_top = -92
	chip.offset_bottom = -56
	chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.visible = false
	_mic_chip = chip
	_content.add_child(chip)


## Gruby pasek w stylu UI: ciemna szyna z obrysem, kolorowe wypelnienie.
static func _bar(color: Color, width: float, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, height)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [["background", Color(0.1, 0.06, 0.04, 0.75)], ["fill", color]]:
		var box := UiKit.card(part[1])
		box.set_corner_radius_all(int(height / 2.0))
		box.set_border_width_all(3)
		box.set_content_margin_all(0)
		box.shadow_size = 0
		bar.add_theme_stylebox_override(part[0], box)
	return bar


func _process(_delta: float) -> void:
	var player := world.local_player() if is_instance_valid(world) else null
	# Pod pauza HUD znika, zeby nic nie wystawalo spod okien.
	_content.visible = player != null and not Player.menu_open
	_mic_chip.visible = (Voice.transmitting and not Voice.loopback) or force_mic
	if player == null:
		return
	_stamina_box.visible = player.stamina < Player.STAMINA_MAX
	_stamina_bar.value = player.stamina
	_stamina_fill.bg_color = UiKit.BAD if player.exhausted else UiKit.AMBER
	if player.hints != _shown_hints:
		_show_hints(player.hints)


func _show_hints(hints: Array) -> void:
	var fresh := _shown_hints.is_empty()
	_shown_hints = hints.duplicate(true)
	for child in _hint_row.get_children():
		# Od razu z rzedu, bo do konca klatki stare i nowe podpowiedzi staly by obok siebie.
		_hint_row.remove_child(child)
		child.queue_free()
	for hint: Array in hints:
		var row := UiKit.hbox(8)
		row.add_child(UiKit.keycap(String(hint[0]), 18))
		var text := UiKit.label(String(hint[1]), 20, UiKit.CREAM, true)
		text.add_theme_color_override("font_outline_color", UiKit.INK)
		text.add_theme_constant_override("outline_size", 8)
		row.add_child(text)
		_hint_row.add_child(row)
		if fresh:
			UiKit.pop_in(row, 0.0, Vector2(0.8, 0.8))
