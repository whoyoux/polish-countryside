class_name Field
extends Node3D
## Testowa polana: laka z plotem, podest, stol, belka do przejscia w kucki i las dookola.
## Sluzy do sprawdzania ruchu i przedmiotow, dopoki nie powstanie prawdziwa mapa. Tej samej polany
## uzywa tlo menu (MenuBackdrop).
##
## Wszystko powstaje w kodzie ze stalym ziarnem losowania, wiec u kazdego gracza jest identyczne.

const B := preload("res://scripts/village/builder.gd")
const TREES: Array[String] = ["nature/pine_a", "nature/birch_a", "nature/spruce_a"]
const SEED := 4207

## Polowa boku ogrodzonej laki (metry). Dalej jest las, do ktorego nie da sie wejsc.
const HALF := 16.0
const FENCE_HEIGHT := 1.1
## Niewidzialna sciana nad plotem, zeby nikt go nie przeskoczyl. Przedmioty tez sie od niej odbijaja.
const WALL_HEIGHT := 12.0
const GROUND_HALF := 120.0

const TABLE := Vector3(0.0, 0.85, -3.0)
const TABLE_SIZE := Vector2(3.4, 1.2)
const DECK := Vector3(-7.0, 0.4, -5.0)
const DECK_SIZE := Vector2(5.0, 4.0)
## Belka na dwoch slupach. Pod spodem przejdzie sie tylko w kucki.
const BEAM := Vector3(7.0, 1.35, -5.0)

const SPAWNS: Array[Vector3] = [
	Vector3(-1.5, 0.05, 3.0), Vector3(1.5, 0.05, 3.0), Vector3(-1.5, 0.05, 5.0), Vector3(1.5, 0.05, 5.0),
]

## Przedmioty na start gry: [typ z Items.make(), punkt na powierzchni, na ktorej przedmiot stoi].
const ITEMS: Array = [
	["crate", Vector3(-1.3, 0.85, -3.0)],
	["crate", Vector3(-0.5, 0.85, -3.1)],
	["crate", Vector3(0.3, 0.85, -3.0)],
	["crate", Vector3(1.1, 0.85, -3.1)],
	["crate", Vector3(3.0, 0.0, -1.5)],
	["crate", Vector3(3.6, 0.0, -1.3)],
	["crate", Vector3(-7.0, 0.4, -5.0)],
	["crate", Vector3(-6.0, 0.4, -5.6)],
]

const GRASS := Color("6fa544")
const GRASS_DARK := Color("5b8f3a")
const WOOD := Color("a9794a")
const WOOD_DARK := Color("7d5230")
const SKY_TOP := Color("6fa6d6")
const SKY_HORIZON := Color("e6e4cf")

var _environment: Environment
var _materials := {}


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_fence()
	_build_table()
	_build_deck()
	_build_beam()
	_build_forest()
	Settings.changed.connect(_apply_graphics)


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = SKY_TOP
	sky_material.sky_horizon_color = SKY_HORIZON
	sky_material.ground_horizon_color = SKY_HORIZON
	sky_material.ground_bottom_color = GRASS_DARK
	var sky := Sky.new()
	sky.sky_material = sky_material
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("b9b49a")
	_environment.ambient_light_energy = 0.55
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.fog_enabled = true
	_environment.fog_light_color = SKY_HORIZON
	_environment.fog_density = 0.006
	_environment.fog_sky_affect = 0.0
	_apply_graphics()
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff0cf")
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-48, -40, 0)
	sun.shadow_enabled = SettingsOptions.sun_shadows(Settings)
	sun.directional_shadow_max_distance = 70.0
	sun.add_to_group(SettingsOptions.SUN_GROUP)
	add_child(sun)


## Jakosc grafiki mozna zmienic w trakcie gry, w pauzie.
func _apply_graphics() -> void:
	_environment.ssao_enabled = Settings.level("ssao")
	_environment.glow_enabled = Settings.level("glow")


# --- Teren i budowle ------------------------------------------------------------

func _build_ground() -> void:
	# Kolizja jest gruba, zeby szybko rzucony przedmiot nie przelecial przez ziemie.
	_box(Vector3(GROUND_HALF * 2.0, 2.0, GROUND_HALF * 2.0), Vector3(0, -1.0, 0), GRASS)
	for wall: Array in [
		[Vector3(HALF * 2.0, WALL_HEIGHT, 0.5), Vector3(0, WALL_HEIGHT / 2.0, HALF + 0.25)],
		[Vector3(HALF * 2.0, WALL_HEIGHT, 0.5), Vector3(0, WALL_HEIGHT / 2.0, -HALF - 0.25)],
		[Vector3(0.5, WALL_HEIGHT, HALF * 2.0), Vector3(HALF + 0.25, WALL_HEIGHT / 2.0, 0)],
		[Vector3(0.5, WALL_HEIGHT, HALF * 2.0), Vector3(-HALF - 0.25, WALL_HEIGHT / 2.0, 0)],
	]:
		_solid(wall[0], wall[1])


func _build_fence() -> void:
	const STEP := 4.0
	var count := int(HALF * 2.0 / STEP)
	for i in count + 1:
		var along := -HALF + i * STEP
		for side: float in [-HALF, HALF]:
			_visual(Vector3(0.16, FENCE_HEIGHT, 0.16), Vector3(along, FENCE_HEIGHT / 2.0, side), WOOD_DARK)
			_visual(Vector3(0.16, FENCE_HEIGHT, 0.16), Vector3(side, FENCE_HEIGHT / 2.0, along), WOOD_DARK)
	for height: float in [0.45, 0.85]:
		for side: float in [-HALF, HALF]:
			_visual(Vector3(HALF * 2.0, 0.12, 0.07), Vector3(0, height, side), WOOD)
			_visual(Vector3(0.07, 0.12, HALF * 2.0), Vector3(side, height, 0), WOOD)


func _build_table() -> void:
	const TOP := 0.1
	_box(Vector3(TABLE_SIZE.x, TOP, TABLE_SIZE.y), TABLE - Vector3(0, TOP / 2.0, 0), WOOD, true)
	var leg := Vector3(0.12, TABLE.y - TOP, 0.12)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(leg, Vector3(TABLE.x + x * (TABLE_SIZE.x / 2.0 - 0.15), leg.y / 2.0, TABLE.z + z * (TABLE_SIZE.y / 2.0 - 0.15)), WOOD_DARK, true)


func _build_deck() -> void:
	_box(Vector3(DECK_SIZE.x, DECK.y, DECK_SIZE.y), Vector3(DECK.x, DECK.y / 2.0, DECK.z), WOOD, true)
	# Schodek z przodu: na sam podest trzeba by skakac.
	_box(Vector3(1.6, DECK.y / 2.0, 0.6), Vector3(DECK.x, DECK.y / 4.0, DECK.z + DECK_SIZE.y / 2.0 + 0.3), WOOD_DARK, true)


func _build_beam() -> void:
	const LENGTH := 4.0
	const THICKNESS := 1.0
	_box(Vector3(LENGTH, THICKNESS, 1.2), BEAM + Vector3(0, THICKNESS / 2.0, 0), WOOD, true)
	for x: float in [-1.0, 1.0]:
		_box(Vector3(0.3, BEAM.y, 1.2), Vector3(BEAM.x + x * (LENGTH / 2.0 - 0.15), BEAM.y / 2.0, BEAM.z), WOOD_DARK, true)


func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var places := {}
	for i in 150:
		var angle := rng.randf() * TAU
		var distance := rng.randf_range(HALF * 1.5, HALF * 3.6)
		var at := Vector3(cos(angle), 0, sin(angle)) * distance
		if absf(at.x) < HALF + 2.0 and absf(at.z) < HALF + 2.0:
			continue
		var kind := rng.randf()
		if kind < 0.7:
			_place(places, TREES[rng.randi() % TREES.size()], at, rng.randf_range(0.9, 1.4), rng.randf() * TAU)
		elif kind < 0.9:
			_place(places, "nature/bush_a", at, rng.randf_range(0.8, 1.4), rng.randf() * TAU)
		else:
			_place(places, "nature/stone_a", at, rng.randf_range(1.0, 1.8), rng.randf() * TAU)
	# Kepki trawy na lace: tylko wyglad, bez kolizji, z dala od miejsc startu i stolu.
	for i in 90:
		var at := Vector3(rng.randf_range(-HALF, HALF), 0, rng.randf_range(-HALF, HALF)) * 0.95
		var on_deck := Rect2(DECK.x, DECK.z, 0, 0).grow_individual(DECK_SIZE.x / 2.0, DECK_SIZE.y / 2.0, DECK_SIZE.x / 2.0, DECK_SIZE.y / 2.0 + 1.0).has_point(Vector2(at.x, at.z))
		if at.length() > 6.0 and not on_deck:
			_place(places, "nature/grass_a", at, rng.randf_range(0.9, 1.6), rng.randf() * TAU)
	for path: String in places:
		B.many_models(self, path, places[path])


static func _place(places: Dictionary, path: String, at: Vector3, size: float, turn: float) -> void:
	var list: Array[Transform3D] = places.get_or_add(path, [] as Array[Transform3D])
	list.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at))


# --- Klocki ---------------------------------------------------------------------

## Klocek z kolizja. `wood` ustawia odglos krokow.
func _box(size: Vector3, center: Vector3, color: Color, wood := false) -> void:
	_visual(size, center, color)
	var body := _solid(size, center)
	if wood:
		body.add_to_group(Player.WOOD_GROUP)


func _visual(size: Vector3, center: Vector3, color: Color) -> void:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 1.0
		_materials[color] = material
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _materials[color]
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = center
	add_child(visual)


func _solid(size: Vector3, center: Vector3) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.collision_layer = Item.LAYER_WORLD
	body.collision_mask = 0
	body.position = center
	body.add_child(collision)
	add_child(body)
	return body
