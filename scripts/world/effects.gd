class_name Effects
extends RefCounted
## Drobinki: kurz, monety, wiory, piora. Kazdy wybuch to jeden wezel, ktory sam znika.
## Liczy je procesor, bo sa male, a pierwszy raz na karcie graficznej potrafi przyciac gre.

enum Kind { DUST, SPARK, COINS, CHIPS, FEATHERS, STARS, FOAM, SNORE, DROPS, HEARTS, FOIL }

const COLORS := {
	Kind.DUST: [Color("cdb48c"), Color("a98f69")],
	Kind.SPARK: [Color("fff3b0"), Color("ffd400")],
	Kind.COINS: [Color("ffd75a"), Color("c9973a")],
	Kind.CHIPS: [Color("e8c48c"), Color("a87642")],
	Kind.FEATHERS: [Color("b5622f"), Color("f0dcc0")],
	Kind.STARS: [Color("ffe14a"), Color("ff9d2e")],
	Kind.FOAM: [Color("ffffff"), Color("f7e7b5")],
	Kind.SNORE: [Color("ffffff"), Color("cfe3ff")],
	Kind.DROPS: [Color("b9e2f2"), Color("7fb6d1")],
	Kind.HEARTS: [Color("ff5a78"), Color("ff9db0")],
	Kind.FOIL: [Color("c9d0d5"), Color("8f989e")],
}
## Ile, jak dlugo, z jaka predkoscia, w jakim stozku i jak mocno ciagnie w dol.
const SHAPES := {
	Kind.DUST: [7, 0.7, 0.9, 80.0, 0.6],
	Kind.SPARK: [8, 0.4, 1.9, 180.0, 0.0],
	Kind.COINS: [9, 0.8, 2.9, 28.0, -9.0],
	Kind.CHIPS: [14, 0.8, 3.4, 55.0, -9.0],
	Kind.FEATHERS: [12, 1.9, 1.7, 90.0, -1.1],
	Kind.STARS: [9, 0.7, 2.4, 120.0, -2.0],
	Kind.FOAM: [10, 0.45, 1.6, 40.0, -6.0],
	Kind.SNORE: [3, 2.2, 0.45, 12.0, 0.15],
	Kind.DROPS: [16, 0.7, 3.2, 40.0, -9.0],
	Kind.HEARTS: [5, 1.6, 0.8, 26.0, 0.25],
	Kind.FOIL: [5, 0.6, 1.0, 60.0, -5.0],
}

## Dalej od kamery drobinek i tak nie widac, wiec nie powstaja.
const SEEN_FROM := 60.0

static var _meshes := {}
static var _ramps := {}
static var _fade: Curve
static var _puff: Curve
static var _smoke: Mesh


## Jeden wybuch w tym miejscu. Dziala tylko tam, gdzie jest obraz.
static func burst(kind: Kind, parent: Node, at: Vector3, strength := 1.0) -> void:
	if DisplayServer.get_name() == "headless" or not parent.is_inside_tree():
		return
	var camera := parent.get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(at) > SEEN_FROM * SEEN_FROM:
		return
	var shape: Array = SHAPES[kind]
	var dots := CPUParticles3D.new()
	dots.mesh = _mesh_of(kind)
	dots.amount = maxi(1, roundi(int(shape[0]) * strength))
	dots.lifetime = shape[1]
	dots.one_shot = true
	dots.explosiveness = 0.35 if kind == Kind.SNORE else 0.95
	dots.direction = Vector3.UP
	dots.spread = shape[3]
	dots.initial_velocity_min = float(shape[2]) * 0.45
	dots.initial_velocity_max = shape[2]
	dots.gravity = Vector3.UP * float(shape[4])
	dots.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dots.emission_sphere_radius = 0.12
	dots.scale_amount_min = 0.6
	dots.scale_amount_max = 1.2
	dots.scale_amount_curve = _curve(kind == Kind.DUST or kind == Kind.SNORE)
	dots.color_initial_ramp = _ramp(kind)
	if kind in [Kind.DUST, Kind.FEATHERS, Kind.SPARK]:
		dots.damping_min = 1.0
		dots.damping_max = 2.5
	if kind in [Kind.COINS, Kind.CHIPS, Kind.FEATHERS, Kind.FOIL]:
		dots.particle_flag_rotate_y = true
		dots.angle_min = -180.0
		dots.angle_max = 180.0
		dots.angular_velocity_min = -500.0 if kind != Kind.FEATHERS else -90.0
		dots.angular_velocity_max = 500.0 if kind != Kind.FEATHERS else 90.0
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dots.top_level = true
	# Miejsce musi byc znane od razu, bo inaczej czesc drobinek wylatuje w srodku mapy.
	dots.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	dots.position = at
	dots.finished.connect(dots.queue_free)
	parent.add_child(dots)
	dots.emitting = true


## Dym z komina, leci caly czas.
static func smoke(parent: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var dots := CPUParticles3D.new()
	if _smoke == null:
		_smoke = _ball(0.34, _material(false, true))
	dots.mesh = _smoke
	dots.amount = 9
	dots.lifetime = 6.0
	dots.preprocess = 6.0
	dots.direction = Vector3(0.25, 1.0, 0.1)
	dots.spread = 9.0
	dots.initial_velocity_min = 0.5
	dots.initial_velocity_max = 0.8
	dots.gravity = Vector3(0.09, 0.02, 0.04)
	dots.scale_amount_min = 0.8
	dots.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.9))
	dots.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.93, 0.92, 0.9, 0.55))
	fade.set_color(1, Color(0.95, 0.95, 0.95, 0.0))
	dots.color_ramp = fade
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dots.visibility_range_end = 90.0
	parent.add_child(dots)


## Dym ma wlasny kolor bez cieni, wiec wieczorem trzeba go przyciemnic (Daylight).
static func tint_smoke(color: Color) -> void:
	if _smoke != null:
		(_smoke.surface_get_material(0) as BaseMaterial3D).albedo_color = color


## Zebrana rzecz leci do reklamowki zbieracza i maleje. `carrier` moze sie w tym czasie ruszac.
static func fly_to(model: Node3D, carrier: Node3D, offset: Vector3, seconds := 0.28) -> void:
	var from := model.global_position
	var turn := model.rotation
	var tween := model.create_tween()
	tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(carrier):
			return
		var goal := carrier.global_position + offset
		model.global_position = from.lerp(goal, t * t) + Vector3.UP * sin(t * PI) * 0.35
		model.rotation = turn + Vector3(5.0, 3.0, 4.0) * t
		model.scale = Vector3.ONE * lerpf(1.0, 0.35, t), 0.0, 1.0, seconds)
	tween.tween_callback(model.queue_free)


static func _ramp(kind: Kind) -> Gradient:
	if not _ramps.has(kind):
		var ramp := Gradient.new()
		ramp.set_color(0, COLORS[kind][0])
		ramp.set_color(1, COLORS[kind][1])
		_ramps[kind] = ramp
	return _ramps[kind]


## Drobinki nie blakna, tylko maleja, jak wszystko w tej grze maja twarde brzegi.
static func _curve(puff: bool) -> Curve:
	if _fade == null:
		_fade = Curve.new()
		_fade.add_point(Vector2(0.0, 1.0))
		_fade.add_point(Vector2(0.6, 0.9))
		_fade.add_point(Vector2(1.0, 0.0))
		_puff = Curve.new()
		_puff.add_point(Vector2(0.0, 0.25))
		_puff.add_point(Vector2(0.3, 1.0))
		_puff.add_point(Vector2(1.0, 0.0))
	return _puff if puff else _fade


static func _mesh_of(kind: Kind) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var mesh: Mesh
	match kind:
		Kind.DUST:
			mesh = _ball(0.11, _material(false))
		Kind.FOAM, Kind.DROPS:
			mesh = _ball(0.022 if kind == Kind.FOAM else 0.04, _material(false))
		Kind.COINS:
			var coin := CylinderMesh.new()
			coin.top_radius = 0.055
			coin.bottom_radius = 0.055
			coin.height = 0.016
			coin.radial_segments = 10
			coin.rings = 0
			coin.material = _material(false)
			mesh = coin
		Kind.CHIPS, Kind.FEATHERS, Kind.FOIL:
			var chip := BoxMesh.new()
			chip.size = { Kind.CHIPS: Vector3(0.11, 0.026, 0.045), Kind.FEATHERS: Vector3(0.13, 0.008, 0.045), Kind.FOIL: Vector3(0.022, 0.004, 0.012) }[kind]
			chip.material = _material(false)
			mesh = chip
		Kind.SPARK, Kind.STARS:
			mesh = _star(0.035 if kind == Kind.SPARK else 0.07)
		Kind.HEARTS:
			mesh = _heart(0.085)
		Kind.SNORE:
			var letter := TextMesh.new()
			letter.text = "Z"
			letter.font_size = 24
			letter.pixel_size = 0.009
			letter.depth = 0.0
			letter.material = _material(true)
			mesh = letter
	_meshes[kind] = mesh
	return mesh


static func _ball(radius: float, material: Material) -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 7
	ball.rings = 4
	ball.material = material
	return ball


## Plaska gwiazdka obrocona zawsze do kamery.
static func _star(radius: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_material(true))
	for i in 10:
		tool.add_vertex(Vector3.ZERO)
		for k: int in [i, i + 1]:
			var angle := PI / 2.0 - k * PI / 5.0
			tool.add_vertex(Vector3(cos(angle), sin(angle), 0.0) * (radius if k % 2 == 0 else radius * 0.45))
	return tool.commit()


static func _heart(size: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_material(true))
	for i in 14:
		tool.add_vertex(Vector3.ZERO)
		for k: int in [i, i + 1]:
			var t := k * TAU / 14.0
			tool.add_vertex(Vector3(pow(sin(t), 3.0) * 16.0, 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t), 0.0) / 16.0 * size)
	return tool.commit()


static func _material(flat: bool, soft := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	if flat:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.billboard_keep_scale = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if soft:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
