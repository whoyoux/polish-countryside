class_name CharacterModel
## Postać z assets/models/characters połączona ze wspólnymi animacjami ludzi.

const FOLDER := "res://assets/models/characters/%s.glb"
## Modele są w skali szkieletu KayKit, a w grze człowiek ma około 1,65 m.
const SCALE := 0.75
const ANIMATIONS := "res://assets/animations/people.glb"
## Import glTF nie zapętla animacji, a te muszą się powtarzać.
const LOOPED: Array[StringName] = [&"Idle", &"Unarmed_Idle", &"Walking_A", &"Walking_B", &"Walking_C", &"Walking_Backwards",
	&"Running_A", &"Running_B", &"Jump_Idle", &"Lie_Idle", &"Sit_Chair_Idle", &"Sit_Floor_Idle", &"Cheer",
	&"Bark", &"Eat", &"Dig", &"Peck", &"Carried"]


static func exists(id: String) -> bool:
	return ResourceLoader.exists(FOLDER % id)


## Model z odtwarzaczem o nazwie "AnimationPlayer", tak jak w paczce KayKit. Patrzy w +Z.
## Zwierzę ma inny szkielet, więc swoje animacje przynosi w pliku modelu, pod tymi samymi nazwami.
static func make(id: String) -> Node3D:
	var model := (load(FOLDER % id) as PackedScene).instantiate() as Node3D
	var player := model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if player == null:
		player = AnimationPlayer.new()
		player.name = "AnimationPlayer"
		player.add_animation_library(&"", load(ANIMATIONS) as AnimationLibrary)
		model.add_child(player)
	for animation in LOOPED:
		if player.has_animation(animation):
			player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	return model
