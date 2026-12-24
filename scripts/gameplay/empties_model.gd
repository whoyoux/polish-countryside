extends RefCounted
## Wyglad pustych opakowan lezacych na ziemi. Sa troche wieksze niz w zyciu, zeby bylo je widac.

const B := preload("res://scripts/village/builder.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")

const SCALE := 1.15
## Model lezy na boku etykieta do gory: jego Y idzie w bok, a Z w gore.
const LYING := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
## Najwiekszy promien lezacego modelu, zeby nie zapadal sie w ziemie.
const RADIUS := {&"can": 0.075, &"plastic_bottle": 0.074, &"glass_bottle": 0.076}


## `variant` wybiera gatunek piwa i obrot, zeby u kazdego gracza bylo tak samo.
static func make(kind: StringName, variant: int) -> Node3D:
	var root := Node3D.new()
	var body := B.group(root, "Body", Vector3.ZERO, variant * 47.0)
	var beer := _beer(variant)
	if kind == &"crushed_can":
		B.model(body, "props/crushed_%s" % beer, Vector3.ZERO).scale = Vector3.ONE * SCALE
		return root
	var path := _path(kind, beer)
	var model := B.model(body, path, Vector3(0, RADIUS[kind] * SCALE, 0))
	# Kazda sztuka potoczyla sie troche inaczej, ale etykiete zawsze widac.
	var roll := deg_to_rad((variant * 37) % 80 - 40)
	model.basis = (Basis(Vector3.RIGHT, roll) * LYING).scaled(Vector3.ONE * SCALE)
	return root


## To samo opakowanie, ale stojace, np. w reklamowce. Srodek podstawy jest w zerze.
static func standing(kind: StringName, variant: int) -> Node3D:
	var root := Node3D.new()
	B.model(root, "props/crushed_%s" % _beer(variant) if kind == &"crushed_can" else _path(kind, _beer(variant)), Vector3.ZERO)
	return root


static func _beer(variant: int) -> StringName:
	return Catalog.BEERS[variant % Catalog.BEERS.size()]


static func _path(kind: StringName, beer: StringName) -> String:
	return "props/can_%s" % beer if kind == &"can" else "props/%s" % kind
