class_name Ball
extends Item
## Pilka do kopania (Slapstick) i rzucania. Mozna nia tez kogos trafic.

const B := preload("res://scripts/village/builder.gd")
const RADIUS := 0.16


func _init() -> void:
	super()
	display_name = "piłkę"
	mass = 0.45
	bottom = RADIUS
	angular_damp = 2.2
	linear_damp = 0.4
	physics_material_override.bounce = 0.6
	B.model(self, "props/ball", Vector3.DOWN * RADIUS)
	var shape := SphereShape3D.new()
	shape.radius = RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)


func held_pose(local: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.2, -0.08, -0.1)) if local else Transform3D.IDENTITY


func aim_bonus() -> float:
	return 0.1
