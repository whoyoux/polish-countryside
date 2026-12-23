class_name Mug
extends Item
## Drewniany kufel. Model pochodzi z postaci barbarzyncy KayKit (tam trzyma go w rece),
## bo paczki KayKit nie maja osobnego kufla.

const SOURCE := "res://assets/characters/Barbarian.glb"
const SCALE := 0.6
## Wymiary samego kufla (bez ucha) w jednostkach modelu, odczytane z siatki.
const BODY_RADIUS := 0.198
const BODY_HEIGHT := 0.548
const BODY_CENTER_Y := 0.035

static var _mesh: Mesh


static func mesh() -> Mesh:
	if _mesh == null:
		var model := (load(SOURCE) as PackedScene).instantiate()
		var found := model.find_child("Mug", true, false) as MeshInstance3D
		_mesh = found.mesh
		model.free()
	return _mesh


func _init() -> void:
	super()
	display_name = "kufel"
	bottom = (BODY_HEIGHT / 2.0 - BODY_CENTER_Y) * SCALE
	var visual := MeshInstance3D.new()
	visual.mesh = mesh()
	visual.scale = Vector3.ONE * SCALE
	add_child(visual)
	var shape := CylinderShape3D.new()
	shape.radius = BODY_RADIUS * SCALE
	shape.height = BODY_HEIGHT * SCALE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = BODY_CENTER_Y * SCALE
	add_child(collision)
