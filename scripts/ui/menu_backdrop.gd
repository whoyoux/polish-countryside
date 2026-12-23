class_name MenuBackdrop
extends Node3D
## Zywe tlo menu: ta sama polana co w grze, postaci przy stole i kamera, ktora powoli plynie.

## Kamera kolysze sie wokol tego punktu. Stol jest po prawej, bo po lewej stoi menu.
const CAMERA_BASE := Vector3(-1.6, 1.9, 2.6)
const CAMERA_TARGET := Vector3(-1.7, 1.0, -3.0)
const SWAY := Vector3(0.4, 0.1, 0.2)
const SWAY_SPEED := 0.1

var _camera: Camera3D
var _time := 0.0


func _ready() -> void:
	# Scena w tle jest lekka, wiec rysujemy ja w pelnej rozdzielczosci.
	Settings.force_native = true
	add_child(Field.new())
	for entry: Array in Field.ITEMS:
		var item := Items.make(entry[0])
		item.position = (entry[1] as Vector3) + Vector3.UP * (item.bottom + 0.01)
		add_child(item)
	_person(0, Vector3(0.2, 0, -4.3), Vector3(0.4, 0, 0), "Idle", 0.2)
	_person(1, Vector3(2.0, 0, -2.6), Vector3(0, 0, -3), "Cheer", 0.6)
	_person(2, Vector3(-1.9, 0, -3.3), Vector3(0.4, 0, -2.6), "Idle", 1.3)
	_person(3, Vector3(1.2, 0, -4.4), Vector3(0.2, 0, -3.4), "Interact", 0.4)
	_camera = Camera3D.new()
	_camera.fov = 58
	# Rusza sie w _process, wiec interpolacja fizyki by jej tylko przeszkadzala.
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.current = true
	_process(0.0)


func _exit_tree() -> void:
	Settings.force_native = false


func _process(delta: float) -> void:
	_time += delta
	var t := _time * SWAY_SPEED * TAU
	_camera.position = CAMERA_BASE + Vector3(sin(t) * SWAY.x, sin(t * 0.7) * SWAY.y, cos(t * 0.5) * SWAY.z)
	_camera.look_at(CAMERA_TARGET)


func _person(character: int, at: Vector3, look_at_point: Vector3, animation: String, offset: float) -> void:
	var node := (load(Player.CHARACTERS[character]) as PackedScene).instantiate() as Node3D
	add_child(node)
	node.position = at
	node.look_at(Vector3(look_at_point.x, at.y, look_at_point.z), Vector3.UP, true)
	node.scale = Vector3.ONE * Player.CHARACTER_SCALE
	Player.hide_gear(node)
	var player := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null and player.has_animation(animation):
		player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
		player.play(animation)
		player.seek(offset, true)
