extends Node3D
## Jak wyglada wiatr: korony, trawa i klosy sie kolysza, a gdy mocno wieje, leca liscie i smieci.
## Wszystko z grupy "leaves" (nature.gd) dostaje jeden wspolny material z ruchem w shaderze.

const LEAVES := preload("res://assets/shaders/leaves.gdshader")
const PALETTE := preload("res://assets/models/palette.png")
## Od tej sily cos leci w powietrzu.
const FLYING_FROM := 0.55
const AREA := 22.0

## Od 0 do 1.
var strength := 0.25

var _material := ShaderMaterial.new()
var _flying: GPUParticles3D


func _ready() -> void:
	_material.shader = LEAVES
	_material.set_shader_parameter("palette", PALETTE)
	for node: Node in get_tree().get_nodes_in_group("leaves"):
		(node as GeometryInstance3D).material_override = _material
	_flying = _make_flying()
	add_child(_flying)


func _process(_delta: float) -> void:
	_material.set_shader_parameter("strength", strength)
	Laundry.wind = strength
	_flying.emitting = strength > FLYING_FROM
	var camera := get_viewport().get_camera_3d()
	if camera != null and _flying.emitting:
		_flying.global_position = camera.global_position + Vector3(-6, 0.5, 0)


func _make_flying() -> GPUParticles3D:
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(AREA / 2.0, 2.0, AREA / 2.0)
	motion.direction = Vector3(1, 0.05, 0.3)
	motion.spread = 12.0
	motion.initial_velocity_min = 5.0
	motion.initial_velocity_max = 9.0
	motion.gravity = Vector3(0, -0.4, 0)
	motion.angular_velocity_min = -500.0
	motion.angular_velocity_max = 500.0
	motion.particle_flag_rotate_y = true
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 1.6
	motion.turbulence_noise_scale = 3.0
	motion.scale_min = 0.6
	motion.scale_max = 1.3
	var colors := Gradient.new()
	colors.colors = PackedColorArray([Color("7f9a3c"), Color("c98f3a"), Color("8a5a33"), Color("e8e2d0")])
	colors.offsets = PackedFloat32Array([0.0, 0.4, 0.75, 1.0])
	var choice := GradientTexture1D.new()
	choice.gradient = colors
	motion.color_initial_ramp = choice
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	var leaf := PrismMesh.new()
	leaf.size = Vector3(0.1, 0.13, 0.006)
	leaf.material = material
	var flying := GPUParticles3D.new()
	flying.amount = 46
	flying.lifetime = 3.0
	flying.process_material = motion
	flying.draw_pass_1 = leaf
	flying.emitting = false
	flying.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flying.visibility_aabb = AABB(Vector3(-30, -10, -30), Vector3(80, 20, 60))
	return flying
