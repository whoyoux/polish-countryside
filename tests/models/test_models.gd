extends SceneTree
## Sprawdza każdy model z assets/models: czy się wczytuje, stoi na ziemi, mieści się w limicie trójkątów
## i bierze kolory ze wspólnej palety. Ludzie muszą też mieć wszystkie kości, którymi ruszają wspólne animacje.
## godot --headless --path . --script res://tests/models/test_models.gd

const ROOT := "res://assets/models"
const PALETTE := ROOT + "/palette.png"
## Najwięcej trójkątów na model w danym folderze.
const LIMITS := {"characters": 4500, "buildings": 3000, "props": 800, "vehicles": 1300, "nature": 300}
## Zwierzęta mają własny szkielet, więc te animacje muszą być w ich plikach.
const ANIMALS := {
	"dog": ["Idle", "Walking_A", "Running_A", "Bark", "Bite", "Eat", "Scratch", "Dig", "Lie_Idle"],
	"hen": ["Idle", "Peck", "Walking_A", "Running_A", "Carried"],
	"cat": ["Idle", "Wash", "Walking_A", "Running_A", "Purr", "Lie_Idle"],
	"goat": ["Idle", "Walking_A", "Running_A", "Bleat", "Eat", "Lie_Idle"],
	"stork": ["Idle", "Clatter", "Walking_A", "Peck", "Fly"],
}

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
	if path.begins_with("characters/"):
		_check_character(path, model)
	model.free()


func _check_character(path: String, model: Node3D) -> void:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	_check(skeletons.size() == 1, "%s has one skeleton" % path)
	if skeletons.is_empty():
		return
	if (skeletons[0] as Skeleton3D).find_bone("upperarm.l") < 0:
		_check_animal(path)
		return
	var person := CharacterModel.make(path.get_file())
	var player := person.get_node("AnimationPlayer") as AnimationPlayer
	var skeleton := person.get_node_or_null("Rig/Skeleton3D") as Skeleton3D
	_check(skeleton != null, "%s has Rig/Skeleton3D" % path)
	if skeleton != null:
		for animation in player.get_animation_list():
			var tracks := player.get_animation(animation)
			for track in tracks.get_track_count():
				var target := tracks.track_get_path(track)
				_check(String(target).begins_with("Rig/Skeleton3D:") and skeleton.find_bone(target.get_concatenated_subnames()) >= 0,
					"%s: %s moves %s" % [path, animation, target])
		_check(CarryPose.attach(person) != null, "%s can carry things" % path)
		_check(SipPose.attach(person) != null, "%s can drink" % path)
	person.free()


func _check_animal(path: String) -> void:
	var animal := CharacterModel.make(path.get_file())
	var player := animal.get_node_or_null("AnimationPlayer") as AnimationPlayer
	_check(player != null and ANIMALS.has(path.get_file()), "%s is a person or an animal from the list" % path)
	if player != null:
		for animation: String in ANIMALS.get(path.get_file(), []):
			_check(player.has_animation(animation), "%s has the animation %s" % [path, animation])
	animal.free()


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
