class_name Laundry
extends Node3D
## Pranie, ktorym rusza wiatr. Kazda rzecz buja sie po swojemu.

const MODEL := "res://assets/models/props/laundry.glb"

## Sila wiatru jak w Weather, w zwykly dzien 0.25.
static var wind := 0.25

var _cloths: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	var model := (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	for node: Node in model.find_children("Cloth*", "MeshInstance3D", true, false):
		_cloths.append(node as Node3D)
	_time = position.x * 3.1


func _process(delta: float) -> void:
	_time += delta
	# Podmuchy: raz mocniej, raz slabiej.
	var gust := lerpf(0.75, 1.9, wind) * (0.55 + 0.45 * sin(_time * 0.43) * sin(_time * 0.17 + 1.0))
	for i in _cloths.size():
		_cloths[i].rotation.x = gust * (0.24 + 0.2 * sin(_time * 2.3 + i * 0.8) + 0.06 * sin(_time * 5.1 + i * 2.0))
