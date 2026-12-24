class_name CarryPose
extends SkeletonModifier3D
## Rece wysuniete przed brzuch, jak przy niesieniu czegos oburacz. Nakladane na biezaca animacje
## (stanie, chodzenie), wiec nogi i tulow dalej sie ruszaja. Uzywa jej kukielka gracza
## z przedmiotem w rekach, a z uniesionymi ramionami takze ta, ktora pcha wozek.

## Klatka z paczki KayKit, z ktorej bierzemy ulozenie rak: obie dlonie przed soba na wysokosci pasa.
const SOURCE := "2H_Melee_Idle"
## Punkt miedzy dlonmi w tej pozie, wzgledem stop postaci (przod to -Z).
const HANDS := Vector3(0.0, 0.57, -0.34)
## Dlonie na raczce wozka (Cart), w tym samym ukladzie. X to polowa odstepu miedzy nimi.
const HANDLE := Vector3(0.2, 0.99, -0.35)
## Jak szybko rece wchodza w poze i z niej wychodza (na sekunde).
const BLEND_SPEED := 6.0

## Czy rece maja trzymac poze. Przejscie jest plynne (influence).
var holding := false
## Czy trzymane jest cos wysoko przed soba, czyli raczka wozka.
var pushing := false
var _lift := 0.0
## Kosc -> obrot z pozy.
var _pose := {}


## Dodaje poze do modelu postaci. Zwraca null, gdy model nie ma szkieletu albo animacji.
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
	_lift = move_toward(_lift, 1.0 if pushing else 0.0, delta * BLEND_SPEED)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for bone: int in _pose:
		skeleton.set_bone_pose_rotation(bone, _pose[bone])
	if _lift > 0.0:
		# Model patrzy w +Z i jest wiekszy niz w grze.
		var handle := Vector3(HANDLE.x, HANDLE.y, -HANDLE.z) / CharacterModel.SCALE
		aim_arm(skeleton, "l", handle, _lift)
		aim_arm(skeleton, "r", handle * Vector3(-1, 1, 1), _lift)


## Obraca cala reke w barku tak, zeby dlon trafila w `target` (uklad szkieletu). Dziala tez, gdy tulow buja sie w chodzie.
static func aim_arm(skeleton: Skeleton3D, side: String, target: Vector3, weight: float) -> void:
	var arm := skeleton.find_bone("upperarm." + side)
	var shoulder := skeleton.get_bone_global_pose(arm)
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("handslot." + side)).origin
	var turn := Quaternion((hand - shoulder.origin).normalized(), (target - shoulder.origin).normalized())
	shoulder.basis = Basis(Quaternion.IDENTITY.slerp(turn, weight)) * shoulder.basis
	skeleton.set_bone_global_pose(arm, shoulder)
