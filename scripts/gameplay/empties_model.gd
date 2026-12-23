extends RefCounted
## Wyglad pustych opakowan lezacych na ziemi. Sa troche wieksze niz w zyciu, zeby bylo je widac.

const B := preload("res://scripts/village/builder.gd")

const CAN_COLORS: Array[Color] = [Color("d9762b"), Color("3d6b3a"), Color("a3262a"), Color("d8b23c"), Color("2f6f8f")]


## `variant` wybiera kolor puszki i obrot, zeby u kazdego gracza bylo tak samo.
static func make(kind: StringName, variant: int) -> Node3D:
	var root := Node3D.new()
	var body := B.group(root, "Body", Vector3.ZERO, variant * 47.0)
	match kind:
		&"can":
			_lying(body, 0.07, 0.26, CAN_COLORS[variant % CAN_COLORS.size()])
			_lying(body, 0.062, 0.275, Color("c9ced2"))
		&"crushed_can":
			B.cylinder(body, 0.085, 0.05, Vector3.ZERO, CAN_COLORS[variant % CAN_COLORS.size()], false)
			B.cylinder(body, 0.07, 0.065, Vector3.ZERO, Color("c9ced2"), false)
		&"plastic_bottle":
			_lying(body, 0.075, 0.34, Color(0.62, 0.8, 0.9, 0.6))
			_lying(body, 0.03, 0.46, Color("2f5fa8"))
		&"glass_bottle":
			_lying(body, 0.08, 0.3, Color("5a3a1c"))
			_lying(body, 0.032, 0.5, Color("6d4823"))
	return root


static func _lying(parent: Node3D, radius: float, length: float, color: Color) -> void:
	var holder := Node3D.new()
	holder.rotation.z = PI / 2.0
	holder.position = Vector3(length / 2.0, 0.08, 0)
	parent.add_child(holder)
	B.cylinder(holder, radius, length, Vector3.ZERO, color, false)
