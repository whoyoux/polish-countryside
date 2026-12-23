class_name Crate
extends Item
## Drewniana skrzynka. Prosty wzor nowego przedmiotu: wyglad, ksztalt kolizji, nazwa i wysokosc spodu.

const SIZE := Vector3(0.36, 0.3, 0.36)
const WOOD := Color("b07a45")
const WOOD_DARK := Color("7d5230")


func _init() -> void:
	super()
	display_name = "skrzynkę"
	mass = 1.5
	bottom = SIZE.y / 2.0
	_box(SIZE * Vector3(0.94, 0.94, 0.94), Vector3.ZERO, WOOD)
	# Listwy na krawedziach, zeby bylo widac obrot skrzynki.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(SIZE.x, 0.05, SIZE.z), Vector3(0, side * (SIZE.y - 0.05) / 2.0, 0), WOOD_DARK)
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = at
	add_child(visual)


func held_pose(local: bool) -> Transform3D:
	# Skrzynka jest spora: w widoku z oczu nizej i dalej, zeby nie zaslaniala celownika.
	return Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.05, -0.12, -0.15)) if local else Transform3D.IDENTITY
