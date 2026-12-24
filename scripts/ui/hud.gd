class_name Hud
extends CanvasLayer
## To, co mowi graczowi, co moze teraz zrobic: celownik, podpowiedzi klawiszy, pasek sprintu i znacznik mikrofonu.

## Nad cenowkami z lewego dolnego rogu (LifeHud).
const SPRINT_BOTTOM := 146.0
const MIC_BOTTOM := 184.0

var world: World
## Znacznik "Mówisz" widoczny zawsze (zrzuty ekranu).
var force_mic := false

var _content: Control
var _hint_strip: PanelContainer
var _hint_row: HBoxContainer
var _shown_hints: Array = []
var _sprint: PanelContainer
var _sprint_text: Label
var _sprint_fill: ColorRect
var _mic: Control


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_content = Control.new()
	_content.theme = UiKit.theme()
	UiKit.full_rect(_content)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_build_crosshair()
	_build_hints()
	_build_sprint()
	_build_mic()


## Bialy punkt w czarnej ramce: widac go na niebie, trawie i w cieniu.
func _build_crosshair() -> void:
	for part: Array in [[UiKit.BLACK, 3.5], [UiKit.WHITE, 2.0]]:
		var dot := ColorRect.new()
		dot.color = Color(part[0], 0.9)
		dot.set_anchors_preset(Control.PRESET_CENTER)
		dot.offset_left = -part[1]
		dot.offset_top = -part[1]
		dot.offset_right = part[1]
		dot.offset_bottom = part[1]
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(dot)


## Podpowiedzi na zoltym pasku na dole: klawisz i co zrobi.
func _build_hints() -> void:
	_hint_strip = UiKit.sheet(UiKit.paper(UiKit.YELLOW, [14, 7]))
	_hint_strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_strip.offset_top = -124
	_hint_strip.offset_bottom = -124
	_hint_strip.visible = false
	_hint_row = UiKit.hbox(22)
	_hint_strip.add_child(_hint_row)
	_content.add_child(_hint_strip)


func _bottom_left(control: Control, bottom: float) -> void:
	control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	control.grow_vertical = Control.GROW_DIRECTION_BEGIN
	control.offset_left = 22
	control.offset_top = -bottom
	control.offset_bottom = -bottom
	_content.add_child(control)


## Pelny pasek sprintu jest niewidoczny, bo nic wtedy nie mowi.
func _build_sprint() -> void:
	const WIDTH := 200.0
	_sprint = UiKit.sheet(UiKit.paper(UiKit.WHITE, [11, 5]))
	var row := UiKit.hbox(11)
	_sprint.add_child(row)
	_sprint_text = UiKit.label("Sprint", 15, UiKit.BLACK, true)
	_sprint_text.uppercase = true
	row.add_child(_sprint_text)
	var track := ColorRect.new()
	track.color = Color("d8d8d8")
	track.custom_minimum_size = Vector2(WIDTH, 12)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(track)
	_sprint_fill = ColorRect.new()
	_sprint_fill.size = track.custom_minimum_size
	track.add_child(_sprint_fill)
	_bottom_left(_sprint, SPRINT_BOTTOM)


## Znacznik nadawania, zeby bylo widac, ze mikrofon jest wlaczony.
func _build_mic() -> void:
	_mic = UiKit.badge(UiKit.label("Mówisz", 19, UiKit.WHITE, true), UiKit.GREEN_DARK, [14, 6])
	_mic.visible = false
	_bottom_left(_mic, MIC_BOTTOM)


func _process(_delta: float) -> void:
	var player := world.local_player() if is_instance_valid(world) else null
	# Pod pauza HUD znika, zeby nic nie wystawalo spod okien.
	_content.visible = player != null and not Player.menu_open
	_mic.visible = (Voice.transmitting and not Voice.loopback) or force_mic
	if player == null:
		return
	_sprint.visible = player.stamina < Player.STAMINA_MAX
	_sprint_fill.size.x = 200.0 * player.stamina / Player.STAMINA_MAX
	_sprint_fill.color = UiKit.RED if player.exhausted else UiKit.BLACK
	_sprint_text.text = "Zadyszka" if player.exhausted else "Sprint"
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
		row.add_child(UiKit.keycap(String(hint[0])))
		row.add_child(UiKit.label(String(hint[1]), 21, UiKit.BLACK, true))
		_hint_row.add_child(row)
	_hint_strip.visible = not hints.is_empty()
	# Kontener sam rosnie, ale sam sie nie kurczy.
	_hint_strip.reset_size()
	UiKit.recenter(_hint_strip)
	_hint_strip.offset_top = -124
	_hint_strip.offset_bottom = -124
	if fresh and not hints.is_empty():
		UiKit.pop_in(_hint_strip, 0.0, Vector2(0.85, 0.85))
