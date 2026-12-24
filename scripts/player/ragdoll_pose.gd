class_name RagdollPose
extends SkeletonModifier3D
## Szmaciana lalka: przewrocona postac leci bezwladnie, konczyny lataja, a potem lezy tak, jak upadla.
## Nie uzywa fizyki Godota, tylko kilkunastu punktow polaczonych patykami (metoda Verleta), liczonych stalym
## krokiem. Dzieki temu nie moze sie rozpasc, a z tych samych danych wychodzi u kazdego gracza to samo.
## Samym polozeniem gracza dalej rzadzi Player: lalka tylko trzyma sie w jego poblizu.

enum { HIPS, NECK, HEAD, SHOULDER_L, SHOULDER_R, HIP_L, HIP_R, ELBOW_L, ELBOW_R, HAND_L, HAND_R, KNEE_L, KNEE_R, FOOT_L, FOOT_R }

const STEP := 1.0 / 60.0
const ITERATIONS := 10
const GRAVITY := 13.0
const DRAG := 0.992
const BOUNCE := 0.4
## Tyle ruchu po ziemi zostaje po kazdym kroku.
const GROUND_SLIDE := 0.72
## Jak mocno lalka trzyma sie miejsca, w ktorym jest gracz.
const LEASH := 0.1
## Dalej od gracza znaczy, ze ktos go przeniosl w inne miejsce.
const LEASH_LIMIT := 2.5
const WALL_REACH := 2.2
const FADE_IN := 0.06

## Punkt: kosc, przesuniecie w skali modelu i promien w metrach.
const POINTS: Array[Array] = [
	["hips", Vector3.ZERO, 0.2], ["head", Vector3.ZERO, 0.17], ["head", Vector3(0, 0.42, 0), 0.33],
	["upperarm.l", Vector3.ZERO, 0.13], ["upperarm.r", Vector3.ZERO, 0.13], ["upperleg.l", Vector3.ZERO, 0.13], ["upperleg.r", Vector3.ZERO, 0.13],
	["lowerarm.l", Vector3.ZERO, 0.07], ["lowerarm.r", Vector3.ZERO, 0.07], ["hand.l", Vector3.ZERO, 0.08], ["hand.r", Vector3.ZERO, 0.08],
	["lowerleg.l", Vector3.ZERO, 0.08], ["lowerleg.r", Vector3.ZERO, 0.08], ["foot.l", Vector3.ZERO, 0.09], ["foot.r", Vector3.ZERO, 0.09],
]
## Patyki: miedzy czym a czym i jak sztywno.
const STICKS: Array[Array] = [
	[HIPS, NECK, 1.0], [HIPS, HIP_L, 1.0], [HIPS, HIP_R, 1.0], [HIP_L, HIP_R, 1.0], [NECK, SHOULDER_L, 1.0], [NECK, SHOULDER_R, 1.0],
	[SHOULDER_L, SHOULDER_R, 1.0], [SHOULDER_L, HIP_L, 0.5], [SHOULDER_R, HIP_R, 0.5], [SHOULDER_L, HIP_R, 0.5], [SHOULDER_R, HIP_L, 0.5],
	[NECK, HIP_L, 0.5], [NECK, HIP_R, 0.5], [HIPS, SHOULDER_L, 0.5], [HIPS, SHOULDER_R, 0.5],
	[NECK, HEAD, 1.0], [HEAD, SHOULDER_L, 0.12], [HEAD, SHOULDER_R, 0.12], [HEAD, HIPS, 0.06],
	[SHOULDER_L, ELBOW_L, 1.0], [SHOULDER_R, ELBOW_R, 1.0], [ELBOW_L, HAND_L, 1.0], [ELBOW_R, HAND_R, 1.0],
	[HIP_L, KNEE_L, 1.0], [HIP_R, KNEE_R, 1.0], [KNEE_L, FOOT_L, 1.0], [KNEE_R, FOOT_R, 1.0],
]
## Czego nie da sie do siebie zblizyc bardziej niz na tyle metrow, zeby rece nie wchodzily w brzuch.
const GAPS: Array[Array] = [
	[HAND_L, HIPS, 0.26], [HAND_R, HIPS, 0.26], [HAND_L, NECK, 0.26], [HAND_R, NECK, 0.26], [ELBOW_L, HIPS, 0.24], [ELBOW_R, HIPS, 0.24],
	[HAND_L, HEAD, 0.38], [HAND_R, HEAD, 0.38], [KNEE_L, KNEE_R, 0.17], [FOOT_L, FOOT_R, 0.17],
	[KNEE_L, NECK, 0.34], [KNEE_R, NECK, 0.34], [FOOT_L, HEAD, 0.5], [FOOT_R, HEAD, 0.5], [FOOT_L, HIPS, 0.2], [FOOT_R, HIPS, 0.2],
]
## Konczyny: [poczatek, zgiecie, koniec, kosc gorna, kosc dolna, w ktora strone zgiecie moze wystawac].
const LIMBS: Array[Array] = [
	[SHOULDER_L, ELBOW_L, HAND_L, "upperarm.l", "lowerarm.l", -1.0], [SHOULDER_R, ELBOW_R, HAND_R, "upperarm.r", "lowerarm.r", -1.0],
	[HIP_L, KNEE_L, FOOT_L, "upperleg.l", "lowerleg.l", 1.0], [HIP_R, KNEE_R, FOOT_R, "upperleg.r", "lowerleg.r", 1.0],
]

## Czyja to lalka. Cialo wskazuje, gdzie jest gracz, a swiat wokol niego, gdzie jest ziemia i sciany.
var body: CharacterBody3D

var _at := PackedVector3Array()
var _was := PackedVector3Array()
var _lengths: PackedFloat32Array
var _walls: Array[Plane] = []
var _floor := 0.0
var _left_over := 0.0
var _limp := false
var _fresh := false
var _push := Vector3.ZERO
var _low := false
var _seed := 0
var _fade_out := 0.4


## Zwraca null, gdy model nie ma szkieletu czlowieka.
static func attach(model: Node3D, owner_body: CharacterBody3D) -> RagdollPose:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty() or (skeletons[0] as Skeleton3D).find_bone("upperarm.l") < 0:
		return null
	var pose := RagdollPose.new()
	pose.body = owner_body
	pose.influence = 0.0
	(skeletons[0] as Skeleton3D).add_child(pose)
	return pose


## Cialo wiotczeje. `push` to predkosc w metrach na sekunde. `low` znaczy, ze pchnelo je od dolu (kopniak),
## wiec nogi leca pierwsze, a przy potknieciu nogi zostaja i pierwsza leci glowa.
func start(push: Vector3, low: bool, chance: int) -> void:
	_push = push
	_low = low
	_seed = chance
	_limp = true
	_fresh = true
	influence = 0.01


## Cialo wraca do zwyklej animacji w tyle sekund.
func stop(seconds := 0.4) -> void:
	_limp = false
	_fade_out = seconds


func is_limp() -> bool:
	return _limp


func head_position() -> Vector3:
	return _at[HEAD] if not _at.is_empty() else body.global_position + Vector3.UP


## W ktora strone sterczy czubek glowy.
func head_up() -> Vector3:
	return (_at[HEAD] - _at[NECK]).normalized() if not _at.is_empty() else Vector3.UP


# Wplyw zmieniamy tutaj, bo przy zerowym szkielet moze pomijac modyfikacje.
func _process(delta: float) -> void:
	influence = move_toward(influence, 1.0 if _limp else 0.0, delta / (FADE_IN if _limp else _fade_out))


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if _fresh:
		_fresh = false
		_take_over(skeleton)
	if _at.is_empty():
		return
	if _flat(_at[HIPS] - body.global_position).length() > LEASH_LIMIT:
		_shift(_flat(body.global_position - _at[HIPS]))
	_floor = _find_floor()
	_left_over = minf(_left_over + delta, STEP * 6.0)
	while _left_over >= STEP:
		_left_over -= STEP
		_step()
	_pose(skeleton)


# --- Ruch punktow -------------------------------------------------------------------

## Punkty zaczynaja tam, gdzie sa stawy w tej klatce animacji.
func _take_over(skeleton: Skeleton3D) -> void:
	var place := skeleton.global_transform
	_at.resize(POINTS.size())
	_was.resize(POINTS.size())
	var rest := PackedVector3Array()
	for i in POINTS.size():
		var bone := skeleton.find_bone(POINTS[i][0])
		var home := skeleton.get_bone_global_rest(bone)
		rest.append(home.origin + POINTS[i][1])
		_at[i] = place * (skeleton.get_bone_global_pose(bone) * home.affine_inverse() * rest[i])
	_lengths.resize(STICKS.size())
	for i in STICKS.size():
		_lengths[i] = rest[STICKS[i][0]].distance_to(rest[STICKS[i][1]]) * place.basis.get_scale().x
	var random := RandomNumberGenerator.new()
	random.seed = _seed
	var side := _push.cross(Vector3.UP).normalized() * random.randf_range(-1.6, 1.6)
	for i in POINTS.size():
		# 0 przy stopach, 1 przy glowie.
		var height := clampf((_at[i].y - body.global_position.y) / 1.3, 0.0, 1.0)
		var speed := _push * (lerpf(1.35, 0.35, height) if _low else lerpf(0.1, 1.35, height))
		speed += Vector3.UP * (lerpf(4.2, 1.2, height) if _low else 1.2 * height) + side * (height - 0.4)
		if i >= ELBOW_L and i <= HAND_R:
			speed += Vector3(random.randf_range(-3, 3), random.randf_range(0, 4), random.randf_range(-3, 3))
		_was[i] = _at[i] - speed * STEP
	_left_over = 0.0
	_find_walls()


func _step() -> void:
	for i in _at.size():
		var now := _at[i]
		_at[i] = now + (now - _was[i]) * DRAG + Vector3.DOWN * GRAVITY * STEP * STEP
		_was[i] = now
	_shift(_flat(body.global_position - _at[HIPS]) * LEASH)
	for round_number in ITERATIONS:
		for i in STICKS.size():
			_stretch(STICKS[i][0], STICKS[i][1], _lengths[i], STICKS[i][2])
		for gap: Array in GAPS:
			if _at[gap[0]].distance_to(_at[gap[1]]) < float(gap[2]):
				_stretch(gap[0], gap[1], gap[2], 0.5)
		_bend_right()
		_stay_outside()


func _shift(by: Vector3) -> void:
	for i in _at.size():
		_at[i] += by
		_was[i] += by


func _stretch(a: int, b: int, length: float, stiffness: float) -> void:
	var along := _at[b] - _at[a]
	var now := maxf(along.length(), 0.001)
	var fix := along * ((now - length) / now * 0.5 * stiffness)
	_at[a] += fix
	_at[b] -= fix


## Kolana nie zginaja sie do przodu brzucha na odwrot, a lokcie do tylu.
func _bend_right() -> void:
	var front := _frame(HIP_L, HIP_R).z
	for limb: Array in LIMBS:
		var out := (_at[limb[1]] - (_at[limb[0]] + _at[limb[2]]) * 0.5).dot(front) * float(limb[5])
		if out < 0.0:
			_at[limb[1]] -= front * float(limb[5]) * out * 0.4


func _stay_outside() -> void:
	for i in _at.size():
		var radius: float = POINTS[i][2]
		if _at[i].y < _floor + radius:
			var fall := minf(_at[i].y - _was[i].y, 0.0)
			_at[i].y = _floor + radius
			# Odbicie i tarcie: punkt pamieta tylko czesc swojej predkosci.
			_was[i] = Vector3(_at[i].x - (_at[i].x - _was[i].x) * GROUND_SLIDE, _at[i].y + (fall * BOUNCE if fall < -0.02 else 0.0), _at[i].z - (_at[i].z - _was[i].z) * GROUND_SLIDE)
		for wall in _walls:
			var inside := radius - wall.distance_to(_at[i])
			if inside > 0.0:
				_at[i] += wall.normal * inside


func _find_floor() -> float:
	var from := body.global_position + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0, Item.LAYER_WORLD, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit.position as Vector3).y if not hit.is_empty() else body.global_position.y


func _find_walls() -> void:
	_walls.clear()
	var from := body.global_position + Vector3.UP * 0.45
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0)
		var ray := PhysicsRayQueryParameters3D.create(from, from + way * WALL_REACH, Item.LAYER_WORLD, [body.get_rid()])
		var hit := body.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.5:
			_walls.append(Plane(hit.normal, hit.position))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


# --- Z punktow na kosci ----------------------------------------------------------------

## Uklad tulowia w swiecie: X w lewo postaci, Y do glowy, Z przed siebie. W spoczynku to zwykle osie modelu.
func _frame(left: int, right: int) -> Basis:
	var up := (_at[NECK] - _at[HIPS]).normalized()
	var side := _at[left] - _at[right]
	var front := side.cross(up).normalized()
	return Basis(up.cross(front), up, front).orthonormalized()


func _pose(skeleton: Skeleton3D) -> void:
	var into := skeleton.global_transform.affine_inverse()
	var turn := skeleton.global_basis.orthonormalized().inverse()
	var pelvis := turn * _frame(HIP_L, HIP_R)
	var chest := turn * _frame(SHOULDER_L, SHOULDER_R)
	var hips_at := into * _at[HIPS]
	_put(skeleton, "hips", hips_at, pelvis)
	var hips_home := _home(skeleton, "hips").origin
	var middle := pelvis.slerp(chest, 0.5)
	for bone: String in ["spine", "chest"]:
		_put(skeleton, bone, hips_at + middle * (_home(skeleton, bone).origin - hips_home), middle if bone == "spine" else chest)
	var neck := skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
	_put(skeleton, "head", neck, _aim(chest, Vector3.UP, turn * (_at[HEAD] - _at[NECK])))
	for limb: Array in LIMBS:
		var upper: String = limb[3]
		var lower: String = limb[4]
		var joint := _home(skeleton, lower).origin
		var end := _home(skeleton, POINTS[limb[2]][0]).origin
		var above := _aim(chest if limb[5] < 0.0 else pelvis, joint - _home(skeleton, upper).origin, turn * (_at[limb[1]] - _at[limb[0]]))
		_put(skeleton, upper, skeleton.get_bone_global_pose(skeleton.find_bone(upper)).origin, above)
		_put(skeleton, lower, skeleton.get_bone_global_pose(skeleton.find_bone(lower)).origin, _aim(above, end - joint, turn * (_at[limb[2]] - _at[limb[1]])))


## Obrot `base` dokrecony tak, zeby kierunek `rest` ze spoczynku pokazywal na `wanted`.
static func _aim(base: Basis, rest: Vector3, wanted: Vector3) -> Basis:
	var from := (base * rest).normalized()
	var to := wanted.normalized()
	if from.dot(to) < -0.9999 or to == Vector3.ZERO:
		return base
	return Basis(Quaternion(from, to)) * base


static func _home(skeleton: Skeleton3D, bone: String) -> Transform3D:
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone))


static func _put(skeleton: Skeleton3D, bone: String, at: Vector3, turn: Basis) -> void:
	skeleton.set_bone_global_pose(skeleton.find_bone(bone), Transform3D(turn * _home(skeleton, bone).basis, at))
