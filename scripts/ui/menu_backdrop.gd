class_name MenuBackdrop
extends Node3D
## Zywe tlo menu: srodek tej samej wsi co w grze i kamera, ktora powoli plynie.

const VILLAGE := preload("res://scenes/village/village.tscn")
const CAMERA_BASE := Vector3(0, 1.75, 6)
const CAMERA_TARGET := Vector3(0, 1.35, -3.0)
const SWAY := Vector3(0.5, 0.08, 0.3)
const SWAY_SPEED := 0.08
const COVER := "shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float strength;
void fragment() { COLOR = vec4(mix(textureLod(screen, SCREEN_UV, 0.0).rgb, textureLod(screen, SCREEN_UV, 3.5).rgb * 0.45, strength), 1.0); }"

var _camera: Camera3D
var _time := 0.0
var _cover: ColorRect
var _covered := false


func _ready() -> void:
	# Scena w tle jest lekka, wiec rysujemy ja w pelnej rozdzielczosci.
	Settings.force_native = true
	add_child(VILLAGE.instantiate())
	_camera = Camera3D.new()
	_camera.fov = 70
	# Rusza sie w _process, wiec interpolacja fizyki by jej tylko przeszkadzala.
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.current = true
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	_cover = ColorRect.new()
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_cover)
	var shader := Shader.new()
	shader.code = COVER
	var material := ShaderMaterial.new()
	material.shader = shader
	_cover.material = material
	_cover.visible = false
	layer.add_child(_cover)
	_process(0.0)


func _exit_tree() -> void:
	Settings.force_native = false


## Rozmywa i przyciemnia wies pod kartkami menu (lobby, ustawienia).
func set_covered(yes: bool) -> void:
	if yes == _covered:
		return
	_covered = yes
	_cover.visible = true
	var material := _cover.material as ShaderMaterial
	var tween := create_tween()
	tween.tween_method(func(value: float): material.set_shader_parameter("strength", value), 0.0 if yes else 1.0, 1.0 if yes else 0.0, 0.15)
	if not yes:
		tween.tween_callback(func(): _cover.visible = _covered)


func _process(delta: float) -> void:
	_time += delta
	var t := _time * SWAY_SPEED * TAU
	_camera.position = CAMERA_BASE + Vector3(sin(t) * SWAY.x, sin(t * 0.7) * SWAY.y, cos(t * 0.5) * SWAY.z)
	_camera.look_at(CAMERA_TARGET)
