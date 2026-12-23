class_name CharacterModel
## Postać z assets/models/characters połączona ze wspólnymi animacjami ludzi.

const FOLDER := "res://assets/models/characters/%s.glb"
const ANIMATIONS := "res://assets/animations/people.glb"
## Import glTF nie zapętla animacji, a te muszą się powtarzać.
const LOOPED: Array[StringName] = [&"Idle", &"Unarmed_Idle", &"Walking_A", &"Walking_B", &"Walking_C", &"Walking_Backwards",
	&"Running_A", &"Running_B", &"Jump_Idle", &"Lie_Idle", &"Sit_Chair_Idle", &"Sit_Floor_Idle", &"Cheer"]


## Model z odtwarzaczem o nazwie "AnimationPlayer", tak jak w paczce KayKit. Patrzy w +Z.
static func make(id: String) -> Node3D:
	var model := (load(FOLDER % id) as PackedScene).instantiate() as Node3D
	var library := load(ANIMATIONS) as AnimationLibrary
	for animation in LOOPED:
		library.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	player.add_animation_library(&"", library)
	model.add_child(player)
	return model
