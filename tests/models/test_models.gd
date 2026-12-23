extends SceneTree
## Sprawdza każdy model z assets/models: czy się wczytuje, stoi na ziemi, mieści się w limicie trójkątów
## i bierze kolory ze wspólnej palety.
## godot --headless --path . --script res://tests/models/test_models.gd

const ROOT := "res://assets/models"
const PALETTE := ROOT + "/palette.png"
## Najwięcej trójkątów na model w danym folderze.
const LIMITS := {"characters": 4500, "buildings": 3000, "props": 800, "nature": 300}

var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_check(ResourceLoader.exists(PALETTE), "there is a palette")
	var count := 0
	for folder in DirAccess.get_directories_at(ROOT):
		_check(LIMITS.has(folder), "unknown folder %s, use one of %s" % [folder, LIMITS.keys()])
		for file in DirAccess.get_files_at(ROOT.path_join(folder)):
			if file.ends_with(".glb"):
				_check_model("%s/%s" % [folder, file.get_basename()], LIMITS.get(folder, 0))
				count += 1
	_check(count > 0, "there are models")
	print("models: %s" % ("OK (%d)" % count if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check_model(path: String, limit: int) -> void:
	_check(FileAccess.file_exists("res://tools/models/%s.py" % path), "%s has a script in tools/models" % path)
	var scene := load("%s/%s.glb" % [ROOT, path]) as PackedScene
	_check(scene != null, "%s loads" % path)
	if scene == null:
		return
	var model := scene.instantiate() as Node3D
	root.add_child(model)
	var triangles := 0
	var lowest := INF
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		var place := (node as MeshInstance3D).global_transform
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			@warning_ignore("integer_division")
			triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			for vertex in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				lowest = minf(lowest, (place * vertex).y)
			_check_material(path, mesh.surface_get_material(surface) as BaseMaterial3D)
	_check(triangles > 0 and triangles <= limit, "%s has %d triangles, the limit is %d" % [path, triangles, limit])
	_check(absf(lowest) < 0.02, "%s stands on the ground (lowest point %.3f)" % [path, lowest])
	model.free()


func _check_material(path: String, material: BaseMaterial3D) -> void:
	if material != null and material.resource_name == "Glass":
		_check(material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED, "%s: glass is transparent" % path)
		return
	var texture := material.albedo_texture if material != null else null
	_check(texture != null and texture.resource_path == PALETTE, "%s uses the shared palette" % path)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
