class_name Intro
extends Node3D
## Poczatek gry: lot nad wsia, ktory konczy sie w oczach gracza. Dowolny klawisz go pomija.
## Gra juz trwa, tylko ten gracz patrzy na nia z gory.

signal finished

const SECONDS := 7.0
const START := Vector3(38, 25, 44)
const OVER := Vector3(2, 15, 30)
const LOOK_FIRST := Vector3(-4, 0, -30)
const LOOK_SHOP := Vector3(-14, 2, -12)
const FIRST_FOV := 58.0
## Blizej wlasnej glowy cialo znika, zeby nie obejrzec go od srodka.
const BODY_FROM := 1.5

var player: Player
## Do zrzutow: zatrzymuje lot w tej sekundzie.
var hold := -1.0

var _camera: Camera3D
var _time := 0.0
var _card: Control


func _ready() -> void:
	Player.menu_open = true
	_camera = Camera3D.new()
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	player.show_body(true)
	_build_card()
	_fly()


func _build_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(root)
	layer.add_child(root)
	_card = UiKit.vbox(0)
	_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_left = 48
	_card.offset_bottom = -48
	_card.offset_top = -48
	root.add_child(_card)
	var date := UiKit.badge(UiKit.label("Sobota, 12 czerwca 2004", 24, UiKit.BLACK, true), UiKit.YELLOW, [18, 7])
	date.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card.add_child(date)
	var place := UiKit.head("Błotnica Kaucyjna", 112, UiKit.WHITE, true, 1.0)
	place.uppercase = true
	var sign_board := UiKit.sheet(UiKit.paper(UiKit.RED, [26, 0]))
	sign_board.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sign_board.add_child(place)
	_card.add_child(sign_board)
	var facts := UiKit.badge(UiKit.label("Mieszkańców: 47. Sklepów: 1. Trzeźwych: brak danych.", 21, UiKit.BLACK, true), UiKit.WHITE, [18, 9])
	facts.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card.add_child(facts)
	var skip := UiKit.badge(UiKit.label("Dowolny klawisz pomija", 17, UiKit.WHITE, true), UiKit.BLACK, [12, 6])
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for side: String in ["left", "right", "top", "bottom"]:
		skip.set("offset_" + side, -48)
	root.add_child(skip)


func _input(event: InputEvent) -> void:
	var press := event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	if press and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_finish()


func _process(delta: float) -> void:
	_time = hold if hold >= 0.0 else _time + delta
	_fly()
	if _time >= SECONDS:
		_finish()


func _fly() -> void:
	if not is_instance_valid(player):
		return
	var eye := player.camera.global_transform
	var part := clampf(_time / SECONDS, 0.0, 1.0)
	var along := part * part * (3.0 - 2.0 * part)
	# Na koniec kamera schodzi zza plecow gracza.
	var behind := eye.origin + eye.basis.z * 7.0 + Vector3.UP * 2.6
	var place := START.bezier_interpolate(OVER, behind, eye.origin, along)
	var goal := LOOK_FIRST.lerp(LOOK_SHOP, smoothstep(0.0, 0.5, part)).lerp(eye.origin - eye.basis.z * 14.0, smoothstep(0.45, 0.85, part))
	var turn := Transform3D(Basis.IDENTITY, place).looking_at(goal).basis.get_rotation_quaternion()
	_camera.global_transform = Transform3D(Basis(turn.slerp(eye.basis.get_rotation_quaternion(), smoothstep(0.8, 1.0, part))), place)
	_camera.fov = lerpf(FIRST_FOV, player.camera.fov, along)
	player.show_body(place.distance_to(eye.origin) > BODY_FROM)
	_card.modulate.a = 1.0 - smoothstep(0.62, 0.74, part)


func _finish() -> void:
	if is_queued_for_deletion():
		return
	Player.menu_open = false
	if is_instance_valid(player):
		player.show_body(false)
		player.camera.make_current()
	finished.emit()
	queue_free()


## Koniec sesji w trakcie lotu.
func _exit_tree() -> void:
	if not is_queued_for_deletion():
		Player.menu_open = false
