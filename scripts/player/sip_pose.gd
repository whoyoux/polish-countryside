class_name SipPose
extends SkeletonModifier3D
## Lyk albo kes: prawa dlon idzie do ust, glowa odchyla sie do tylu, a nogi dalej chodza.
## Nakladane na biezaca animacje, jak CarryPose.

## Modele towaru: stoja na zerze, szyjka do gory. Piwa sa w osobnych puszkach.
const PROPS: Array[String] = ["res://assets/models/props/%s.glb", "res://assets/models/props/can_%s.glb"]
## Postac jest zmniejszona, a rzecz w dloni ma byc widoczna z daleka.
const PROP_SCALE := 1.6
## Stad bierzemy zgiecie prawej reki.
const SOURCE := "2H_Melee_Idle"
const SECONDS := 1.4
## Tyle trwa podniesienie reki i tyle samo opuszczenie.
const BLEND_SECONDS := 0.25
const HEAD_TILT := 0.2
## W skali modelu, ktory patrzy w +Z: usta, dlon przy ustach i kierunek, w ktorym sterczy dno butelki.
const MOUTH := Vector3(0.0, 1.36, 0.47)
const HAND := Vector3(-0.13, 1.3, 0.5)
const BOTTLE := Vector3(-0.25, 0.35, 1.0)

## Kosc prawej reki -> obrot z pozy.
var _arm := {}
var _time := INF
var _slot: BoneAttachment3D
var _prop: Node3D
var _prop_height := 0.0


## Zwraca null, gdy model nie ma szkieletu albo animacji.
static func attach(model: Node3D) -> SipPose:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var player := model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if skeletons.is_empty() or player == null or not player.has_animation(SOURCE):
		return null
	var skeleton := skeletons[0] as Skeleton3D
	var animation := player.get_animation(SOURCE)
	var pose := SipPose.new()
	for bone_name: String in ["upperarm.r", "lowerarm.r", "wrist.r", "hand.r"]:
		for track in animation.get_track_count():
			if animation.track_get_type(track) == Animation.TYPE_ROTATION_3D and animation.track_get_path(track).get_concatenated_subnames() == bone_name:
				pose._arm[skeleton.find_bone(bone_name)] = animation.rotation_track_interpolate(track, 0.0)
	pose.influence = 0.0
	skeleton.add_child(pose)
	pose._slot = BoneAttachment3D.new()
	pose._slot.bone_name = "handslot.r"
	skeleton.add_child(pose._slot)
	return pose


## Zwraca null, gdy towar nie ma modelu.
static func make_prop(product: StringName) -> Node3D:
	for path in PROPS:
		if ResourceLoader.exists(path % product):
			return (load(path % product) as PackedScene).instantiate() as Node3D
	return null


## `prop` moze byc null, wtedy dlon jest pusta.
func start(prop: Node3D) -> void:
	_clear()
	_time = 0.0
	_prop = prop
	if prop == null:
		return
	_prop_height = 0.0
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		_prop_height = maxf(_prop_height, mesh.get_aabb().end.y)
	_slot.add_child(prop)


func _process(delta: float) -> void:
	if _time == INF:
		return
	_time += delta
	influence = smoothstep(0.0, 1.0, minf(_time, SECONDS - _time) / BLEND_SECONDS)
	if _time >= SECONDS:
		_time = INF
		influence = 0.0
		_clear()


func _process_modification_with_delta(_delta: float) -> void:
	if _time == INF:
		return
	var skeleton := get_skeleton()
	var head := skeleton.find_bone("head")
	skeleton.set_bone_pose_rotation(head, skeleton.get_bone_pose_rotation(head) * Quaternion(Vector3.RIGHT, -HEAD_TILT))
	for bone: int in _arm:
		skeleton.set_bone_pose_rotation(bone, _arm[bone])
	# Punkty przy twarzy ida za glowa.
	var face := skeleton.get_bone_global_pose(head) * skeleton.get_bone_global_rest(head).affine_inverse()
	CarryPose.aim_arm(skeleton, "r", face * HAND, 1.0)
	if _prop != null:
		var up := -(face.basis * BOTTLE).normalized()
		var side := up.cross(Vector3.UP).normalized()
		var bottle := Transform3D(Basis(side, up, side.cross(up)) * PROP_SCALE, face * MOUTH)
		bottle.origin -= bottle.basis.y * _prop_height
		var hand := skeleton.get_bone_global_pose(skeleton.find_bone("handslot.r"))
		_prop.transform = hand.affine_inverse() * bottle


func _clear() -> void:
	if _prop != null:
		_prop.queue_free()
		_prop = null
