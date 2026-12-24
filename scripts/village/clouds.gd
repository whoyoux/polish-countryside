class_name Clouds
extends MultiMeshInstance3D
## Kreskowkowe chmury z paru kul, ktore powoli plyna nad wsia. Kolor bierze z pory dnia.

const COUNT := 13
const SPEED := 1.6
const HALF := 260.0
## Przesuniecie i wielkosc kul jednej chmury.
const PUFFS: Array[Array] = [
	[Vector3(0, 0, 0), Vector3(13, 7, 9)], [Vector3(-10, -1.2, 1), Vector3(9, 4.6, 7)], [Vector3(10, -1.0, -1), Vector3(10, 5.2, 7)],
	[Vector3(4, 2.6, 0), Vector3(8, 5.4, 7)], [Vector3(-18, -2.2, 0), Vector3(6, 2.6, 5)], [Vector3(18, -2.2, 0), Vector3(6, 2.8, 5)],
]

var daylight: Daylight
## Ile razy szybciej plyna w wietrzny dzien.
var speed := 1.0

## [polozenie, skala, obrot]
var _clouds: Array[Array] = []
var _material := StandardMaterial3D.new()
var _shift := 0.0
var _show_in := 0.0


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	_material.roughness = 1.0
	_material.emission_enabled = true
	# Mgla przy ziemi jest gesta, a chmury sa nad nia.
	_material.disable_fog = true
	ball.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ball
	multimesh.instance_count = COUNT * PUFFS.size()
	multimesh.custom_aabb = AABB(Vector3(-300, 40, -300), Vector3(600, 80, 600))
	var random := RandomNumberGenerator.new()
	random.seed = 2004
	for i in COUNT:
		var at := Vector3(-HALF + (i + random.randf()) * HALF * 2.0 / COUNT, random.randf_range(62, 92), random.randf_range(-230, 230))
		_clouds.append([at, random.randf_range(0.7, 1.5), random.randf_range(-0.5, 0.5)])
	_place()


func _process(delta: float) -> void:
	_shift += delta * SPEED * speed
	_show_in -= delta
	if _show_in <= 0.0:
		# Plyna tak wolno, ze przesuwac je mozna rzadziej niz co klatke.
		_show_in = 0.05
		_place()


func _place() -> void:
	var color := daylight.cloud_color
	_material.albedo_color = color
	_material.emission = color
	_material.emission_energy_multiplier = lerpf(0.42, 0.12, daylight.night)
	for i in COUNT:
		var cloud := _clouds[i]
		var x := wrapf(cloud[0].x + _shift, -HALF, HALF)
		# Na brzegach rosna i maleja, zamiast sie pojawiac.
		var size: float = cloud[1] * smoothstep(HALF, HALF - 45.0, absf(x))
		var turn := Basis(Vector3.UP, cloud[2])
		for k in PUFFS.size():
			var at: Vector3 = Vector3(x, cloud[0].y, cloud[0].z) + turn * (PUFFS[k][0] as Vector3) * size
			multimesh.set_instance_transform(i * PUFFS.size() + k, Transform3D(turn.scaled(PUFFS[k][1] as Vector3 * maxf(size, 0.001)), at))
