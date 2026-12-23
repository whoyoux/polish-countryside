class_name CarryPose
extends SkeletonModifier3D
## Rece wysuniete przed brzuch, jak przy niesieniu czegos oburacz. Nakladane na biezaca animacje
## (stanie, chodzenie), wiec nogi i tulow dalej sie ruszaja. Uzywa jej kukielka gracza
## z przedmiotem w rekach.

## Klatka z paczki KayKit, z ktorej bierzemy ulozenie rak: obie dlonie przed soba na wysokosci pasa.
const SOURCE := "2H_Melee_Idle"
## Punkt miedzy dlonmi w tej pozie, wzgledem stop postaci (przod to -Z).
const HANDS := Vector3(0.0, 0.57, -0.34)
## Jak szybko rece wchodza w poze i z niej wychodza (na sekunde).
const BLEND_SPEED := 6.0

## Czy rece maja trzymac poze. Przejscie jest plynne (influence).
var holding := false
## Kosc -> obrot z pozy.
var _pose := {}


## Dodaje poze do modelu KayKit. Zwraca null, gdy model nie ma szkieletu albo animacji.
static func attach(model: Node3D, on := false) -> CarryPose:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if skeletons.is_empty() or player == null or not player.has_animation(SOURCE):
		return null
	var skeleton := skeletons[0] as Skeleton3D
	var pose := CarryPose.new()
	pose._read(player.get_animation(SOURCE), skeleton)
	pose.holding = on
	pose.influence = 1.0 if on else 0.0
	skeleton.add_child(pose)
	return pose


func _read(animation: Animation, skeleton: Skeleton3D) -> void:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone_name := String(animation.track_get_path(track).get_concatenated_subnames())
		if not ("arm" in bone_name or "wrist" in bone_name or "hand" in bone_name):
			continue
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			_pose[bone] = animation.rotation_track_interpolate(track, 0.0)


# Wplyw zmieniamy tutaj, a nie w modyfikacji: przy zerowym wplywie szkielet moze ja pomijac.
func _process(delta: float) -> void:
	influence = move_toward(influence, 1.0 if holding else 0.0, delta * BLEND_SPEED)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for bone: int in _pose:
		skeleton.set_bone_pose_rotation(bone, _pose[bone])
