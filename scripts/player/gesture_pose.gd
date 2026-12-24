class_name GesturePose
extends SkeletonModifier3D
## Pozy gestow: machanie, pokazywanie palcem, toast i cztery tance. Nakladane na biezaca animacje, wiec machac
## mozna tez w marszu. Gesty jednoreczne biora lewa reke, bo w prawej jest reklamowka.
## Uzywa jej gracz i mieszkancy, ktorzy daja sie wciagnac do tanca.

const FADE_SECONDS := 0.18
## Postac jest zmniejszona, a puszka w dloni ma byc widoczna z daleka.
const PROP_SCALE := 1.6
const GUITAR_SCALE := 1.15
const SKIN := Color("d9a98a")
## Kierunki lewej reki w ukladzie modelu, ktory patrzy w +Z i ma lewa strone w +X.
const WAVE := Vector3(0.95, 0.35, 0.2)
const TOAST := Vector3(0.12, 0.42, 0.9)
const STYLES := 4

## Ktory to taniec, 0-3. Kazda postac ma swoj.
var style := 0
## Rytm radia: funkcja bez argumentow, zwraca numer uderzenia z ulamkiem.
var beat: Callable
## W gore albo w dol pokazuje palec.
var pitch := 0.0
## Gdzie w swiecie spotykaja sie puszki przy stuknieciu.
var meet := Vector3.INF

## Ta poza jest teraz widoczna. Znika dopiero, gdy wplyw spadnie do zera.
var _shown := &""
var _active := false
var _time := 0.0
var _meet_time := INF
var _slot: BoneAttachment3D
var _prop: Node3D
var _prop_height := 0.0
var _finger: MeshInstance3D


## Zwraca null, gdy model nie ma ludzkiego szkieletu.
static func attach(model: Node3D) -> GesturePose:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty() or (skeletons[0] as Skeleton3D).find_bone("handslot.l") < 0:
		return null
	var skeleton := skeletons[0] as Skeleton3D
	var pose := GesturePose.new()
	pose.influence = 0.0
	skeleton.add_child(pose)
	pose._slot = BoneAttachment3D.new()
	pose._slot.bone_name = "handslot.l"
	skeleton.add_child(pose._slot)
	pose._finger = MeshInstance3D.new()
	var shape := CapsuleMesh.new()
	shape.radius = 0.045
	shape.height = 0.27
	shape.radial_segments = 8
	shape.rings = 2
	var skin := StandardMaterial3D.new()
	skin.albedo_color = SKIN
	skin.roughness = 1.0
	shape.material = skin
	pose._finger.mesh = shape
	pose._finger.visible = false
	pose._slot.add_child(pose._finger)
	return pose


## `prop` to rzecz podniesiona w toascie, moze byc null.
func start(gesture: StringName, prop: Node3D = null) -> void:
	_drop_prop()
	_shown = gesture
	_active = true
	_time = 0.0
	_meet_time = INF
	_prop = prop
	if prop == null:
		return
	_prop_height = 0.0
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		_prop_height = maxf(_prop_height, mesh.get_aabb().end.y)
	_slot.add_child(prop)


func stop() -> void:
	_active = false


func clink(point: Vector3) -> void:
	meet = point
	_meet_time = 0.0


func is_shown(gesture: StringName) -> bool:
	return _active and _shown == gesture


func _drop_prop() -> void:
	if _prop != null:
		_prop.queue_free()
		_prop = null


# Wplyw zmieniamy tutaj, bo przy zerowym szkielet moze pomijac modyfikacje.
func _process(delta: float) -> void:
	_time += delta
	_meet_time += delta
	influence = move_toward(influence, 1.0 if _active else 0.0, delta / FADE_SECONDS)
	_finger.visible = _shown == &"point" and influence > 0.5
	if influence <= 0.0 and not _active and _shown != &"":
		_shown = &""
		_drop_prop()


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	match _shown:
		&"wave":
			_wave(skeleton)
		&"point":
			_point(skeleton)
		&"toast":
			_toast(skeleton)
		&"dance":
			_dance(skeleton)
		&"guitar":
			_guitar(skeleton)


func _wave(skeleton: Skeleton3D) -> void:
	_arm(skeleton, "l", WAVE)
	_turn(skeleton, "lowerarm.l", Vector3.BACK, 0.6 + sin(_time * 12.0) * 0.5)
	_turn(skeleton, "head", Vector3.BACK, -0.12)


func _point(skeleton: Skeleton3D) -> void:
	# Maly rozped: palec wyskakuje i zatrzymuje sie na celu.
	var kick := exp(-_time * 9.0) * sin(_time * 22.0) * 0.25
	var way := Vector3.BACK.rotated(Vector3.RIGHT, -pitch + kick)
	_arm(skeleton, "l", way)
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("handslot.l"))
	# Kapsula stoi wzdluz Y.
	var finger := Transform3D(Basis(Quaternion(Vector3.UP, way)), hand.origin + way * 0.09)
	_finger.transform = hand.affine_inverse() * finger


func _toast(skeleton: Skeleton3D) -> void:
	var way := TOAST
	if _meet_time < 0.7:
		# Puszka idzie do spotkania, odbija sie i wraca.
		var shoulder := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm.l")).origin
		var to := (skeleton.global_transform.affine_inverse() * meet - shoulder).normalized()
		way = way.slerp(to, sin(minf(_meet_time / 0.7, 1.0) * PI)) if to.length() > 0.5 else way
	_arm(skeleton, "l", way.normalized())
	_turn(skeleton, "lowerarm.l", Vector3.RIGHT, -0.35 - sin(_time * 5.0) * 0.05)
	if _prop == null:
		return
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("handslot.l"))
	var can := Transform3D(Basis(Vector3.BACK, sin(_time * 5.0) * 0.12).scaled(Vector3.ONE * PROP_SCALE), hand.origin)
	can.origin -= can.basis.y * _prop_height * 0.45
	_prop.transform = hand.affine_inverse() * can


## Pudlo przy brzuchu, gryf w lewej rece, a prawa szarpie struny. Glowa kiwa sie do rytmu.
func _guitar(skeleton: Skeleton3D) -> void:
	var strum := sin(_time * 9.0)
	_arm(skeleton, "l", Vector3(0.8, -0.3, 0.55))
	_turn(skeleton, "lowerarm.l", Vector3.BACK, 0.45)
	_arm(skeleton, "r", Vector3(-0.45, -0.75, 0.5))
	_turn(skeleton, "lowerarm.r", Vector3.UP, 1.25)
	_turn(skeleton, "lowerarm.r", Vector3.RIGHT, strum * 0.16)
	_turn(skeleton, "head", Vector3.BACK, 0.1 * sin(_time * 4.5))
	if _prop == null:
		return
	var chest := skeleton.get_bone_global_pose(skeleton.find_bone("chest"))
	var turn := Basis(Vector3.BACK, -1.15) * Basis(Vector3.RIGHT, -0.12)
	var place := Transform3D(turn.scaled(Vector3.ONE * GUITAR_SCALE), chest.origin + Vector3(-0.32, -0.16, 0.42))
	_prop.transform = skeleton.get_bone_global_pose(skeleton.find_bone("handslot.l")).affine_inverse() * place


# --- Tance ----------------------------------------------------------------------------

func _dance(skeleton: Skeleton3D) -> void:
	var now: float = beat.call() if beat.is_valid() else _time * 2.0
	match style % STYLES:
		0:
			_disco(skeleton, now)
		1:
			_polka(skeleton, now)
		2:
			_windmill(skeleton, now)
		_:
			_cossack(skeleton, now)


## Palec w niebo, palec w ziemie, a biodra swoje.
func _disco(skeleton: Skeleton3D, now: float) -> void:
	var side := sin(now * PI)
	var up := 0.5 + 0.5 * sin(now * PI / 2.0)
	_hips(skeleton, Vector3(side * 0.11, absf(side) * 0.03, 0.0), Vector3(0.0, side * 0.45, -side * 0.2))
	_step(skeleton, "l", maxf(side, 0.0) * 0.5)
	_step(skeleton, "r", maxf(-side, 0.0) * 0.5)
	_arm(skeleton, "r", Vector3(-1.0, 0.75, 0.35).lerp(Vector3(0.55, -0.55, 0.75), up).normalized())
	_arm(skeleton, "l", Vector3(0.5, -0.75, 0.2))
	_turn(skeleton, "lowerarm.l", Vector3.BACK, -1.6)
	_turn(skeleton, "head", Vector3.BACK, side * 0.2)


## Hopki z noga w przod i obrotem co osiem uderzen, rece pod boki.
func _polka(skeleton: Skeleton3D, now: float) -> void:
	var hop := absf(sin(now * PI))
	var left := fposmod(now, 2.0) < 1.0
	_hips(skeleton, Vector3(0.0, hop * 0.13, 0.0), Vector3(-0.06, _spin(now, 8.0), 0.1 if left else -0.1))
	_step(skeleton, "l" if left else "r", hop * 1.15, 0.1)
	for hand: String in ["l", "r"]:
		var side := 1.0 if hand == "l" else -1.0
		_arm(skeleton, hand, _body(skeleton) * Vector3(side * 0.8, -0.6, -0.05))
		_turn(skeleton, "lowerarm." + hand, _body(skeleton) * Vector3.BACK, -side * 1.7)


## Obie rece mlyncem nad glowa, jak na weselu po dziesiatej.
func _windmill(skeleton: Skeleton3D, now: float) -> void:
	var side := sin(now * PI)
	_hips(skeleton, Vector3(side * 0.06, absf(cos(now * PI)) * 0.05, 0.0), Vector3(0.12 * cos(now * PI), 0.0, side * 0.14))
	_step(skeleton, "l", maxf(side, 0.0) * 0.6)
	_step(skeleton, "r", maxf(-side, 0.0) * 0.6)
	for hand: String in ["l", "r"]:
		var angle := now * PI + (0.0 if hand == "l" else PI)
		_arm(skeleton, hand, Vector3((0.55 if hand == "l" else -0.55) + cos(angle) * 0.6, 0.85, 0.15 + sin(angle) * 0.6).normalized())
	_turn(skeleton, "head", Vector3.RIGHT, 0.15 * cos(now * TAU))


## Przysiady z wyrzutem nogi. Kolana tego nie wybacza.
func _cossack(skeleton: Skeleton3D, now: float) -> void:
	var phase := fposmod(now, 1.0)
	var kick := sin(phase * PI)
	var left := fposmod(now, 2.0) < 1.0
	_hips(skeleton, Vector3(0.0, -0.19 + kick * 0.05, -0.05), Vector3(0.1, 0.0, 0.0))
	for leg: String in ["l", "r"]:
		if (leg == "l") == left:
			_turn(skeleton, "upperleg." + leg, Vector3.RIGHT, -1.2 - kick * 0.25)
			_turn(skeleton, "lowerleg." + leg, Vector3.RIGHT, (1.0 - kick) * 1.3)
		else:
			_turn(skeleton, "upperleg." + leg, Vector3.RIGHT, -1.2)
			_turn(skeleton, "lowerleg." + leg, Vector3.RIGHT, 1.5)
	for hand: String in ["l", "r"]:
		var side := 1.0 if hand == "l" else -1.0
		_arm(skeleton, hand, Vector3(side * 0.55, 0.0, 0.8))
		_turn(skeleton, "lowerarm." + hand, Vector3.UP, -side * 1.75)
	_turn(skeleton, "head", Vector3.RIGHT, -0.2)


## Pelny obrot w ostatniej cwiartce taktu, zeby nie krecilo sie w glowie.
static func _spin(now: float, every: float) -> float:
	return smoothstep(0.75, 1.0, fposmod(now / every, 1.0)) * TAU


# --- Kosci ----------------------------------------------------------------------------

static func _body(skeleton: Skeleton3D) -> Basis:
	return skeleton.get_bone_global_pose(skeleton.find_bone("chest")).basis.orthonormalized()


## Prosta reka w te strone.
static func _arm(skeleton: Skeleton3D, side: String, way: Vector3) -> void:
	for part: String in ["lowerarm.", "wrist.", "hand."]:
		var bone := skeleton.find_bone(part + side)
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
	var shoulder := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm." + side)).origin
	CarryPose.aim_arm(skeleton, side, shoulder + way, 1.0)


## Obraca kosc, a z nia wszystko, co na niej wisi, wokol osi modelu.
static func _turn(skeleton: Skeleton3D, bone_name: String, axis: Vector3, angle: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis.normalized(), angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


static func _hips(skeleton: Skeleton3D, move: Vector3, turn: Vector3) -> void:
	var bone := skeleton.find_bone("hips")
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis.from_euler(turn) * pose.basis
	pose.origin += move
	skeleton.set_bone_global_pose(bone, pose)


## Noga w gore i do przodu. `bend` to ile z tego oddaje kolano.
static func _step(skeleton: Skeleton3D, side: String, lift: float, bend := 1.3) -> void:
	var across := skeleton.get_bone_global_pose(skeleton.find_bone("hips")).basis.x
	_turn(skeleton, "upperleg." + side, across, -lift)
	_turn(skeleton, "lowerleg." + side, across, lift * bend)
