extends Node3D
## Deszcz dookola kamery: krople i kaluze na drodze. Pod dachem nie pada.
## Dzwiek i grzmoty dojda osobno.

const B := preload("res://scripts/village/builder.gd")

## Krople leca z tej wysokosci nad kamera, w kwadracie o takim boku.
const HEIGHT := 8.0
const AREA := 26.0
const DROPS := 4200
const FALL_SPEED := 19.0
const PUDDLES := 26

var _drops: GPUParticles3D


func _ready() -> void:
	# Mapa wysokosci pod kamera zatrzymuje krople na dachach i na ziemi.
	var roofs := GPUParticlesCollisionHeightField3D.new()
	roofs.size = Vector3(AREA + 6.0, 24.0, AREA + 6.0)
	roofs.position.y = 11.0
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	roofs.follow_camera_enabled = true
	add_child(roofs)
	_drops = _make_drops()
	add_child(_drops)
	_add_puddles()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		# Troche przed kamera, bo za plecami i tak nikt deszczu nie widzi.
		var ahead := -camera.global_basis.z * Vector3(1, 0, 1)
		_drops.global_position = camera.global_position + ahead.normalized() * AREA * 0.25 + Vector3.UP * HEIGHT


## 0-1: ile kropel leci. Kaluze zostaja, dopoki jest ta scena.
func set_strength(strength: float) -> void:
	_drops.emitting = strength > 0.02
	_drops.amount_ratio = clampf(strength, 0.05, 1.0)


func _make_drops() -> GPUParticles3D:
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(AREA / 2.0, 2.0, AREA / 2.0)
	motion.direction = Vector3(0.12, -1, 0.05)
	motion.spread = 1.5
	motion.initial_velocity_min = FALL_SPEED * 0.9
	motion.initial_velocity_max = FALL_SPEED * 1.1
	motion.gravity = Vector3.ZERO
	motion.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.86, 0.91, 0.97, 0.42)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Kropla tuz przed okiem wyglada jak kij, wiec z bliska znika.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 0.8
	material.distance_fade_max_distance = 3.0
	var streak := QuadMesh.new()
	streak.size = Vector2(0.013, 0.5)
	streak.material = material
	var drops := GPUParticles3D.new()
	drops.amount = DROPS
	drops.lifetime = 0.7
	drops.preprocess = 0.7
	drops.process_material = motion
	drops.draw_pass_1 = streak
	drops.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	return drops


## Na asfalcie i na bocznych drogach. Stale ziarno, zeby kazdy widzial te same.
func _add_puddles() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color("5b6a76")
	wet.metallic = 0.6
	wet.roughness = 0.06
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 14
	disc.rings = 0
	disc.material = wet
	var places: Array[Transform3D] = []
	for i in PUDDLES:
		var on_road := i % 4 != 0
		var spot := Vector3(random.randf_range(-58, 58), 0.021, random.randf_range(-2.4, 2.4)) if on_road else Vector3(random.randf_range(1.2, 2.8), 0.017, random.randf_range(-40, 26))
		# Kaluza to kilka zachodzacych na siebie plam.
		for k in 3:
			var size := Vector3(random.randf_range(0.35, 1.0), 1, random.randf_range(0.2, 0.5))
			var offset := Vector3(random.randf_range(-0.6, 0.6), k * 0.0007, random.randf_range(-0.2, 0.2))
			places.append(Transform3D(Basis(Vector3.UP, random.randf_range(-0.4, 0.4)).scaled(size), spot + offset))
	B.many(self, disc, places)
