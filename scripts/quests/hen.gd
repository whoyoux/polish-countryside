class_name Hen
extends Node3D
## Kura Grazyna. Jej ruch liczy tylko gospodarz (think), a pozostali dostaja pozycje i plynnie do niej
## dojezdzaja. Boi sie stojacych i idacych, ale na kucaka da sie do niej podejsc.
## Przodem jest +Z.

const B := preload("res://scripts/village/builder.gd")

const FEAR_RADIUS := 5.0
## Kucajacy moze podejsc na wyciagniecie reki.
const SNEAK_RADIUS := 1.3
## Szybsza niz chod gracza (4,5), wolniejsza niz sprint (6,5).
const RUN_SPEED := 5.6
const WALK_SPEED := 0.8
const PANIC_SECONDS := 1.2
## Tyle wolnego miejsca musi miec przed soba, zeby pobiec w dana strone.
const CLEARANCE := 1.4
const BODY_RADIUS := 0.22
const SMOOTHING := 10.0
## Od takiej predkosci widac, ze ucieka.
const EXCITED_SPEED := 2.5
const SNAP_DISTANCE := 4.0
## Kierunki sprawdzane po kolei, gdy droga jest zajeta (stopnie od wymarzonego).
const TURNS: Array[float] = [0, 25, -25, 50, -50, 80, -80, 110, -110, 145, -145, 180]

## Gdzie kura jest naprawde. Widoczny model dojezdza tam plynnie.
var spot := Vector3.ZERO
var facing := 0.0
## Gracz, ktory niesie kure, albo null.
var carrier: Player

var _panic := 0.0
var _away := Vector3.FORWARD
var _mood_left := 0.0
var _stroll := Vector3.ZERO
var _time := 0.0
var _body: Node3D
var _wings: Array[Node3D] = []
var _cluck: Label3D
var _feeler := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Po kamerze gracza, zeby niesiona kura nie zostawala w tyle.
	process_priority = 10
	var shape := SphereShape3D.new()
	shape.radius = BODY_RADIUS
	_feeler.shape = shape
	_feeler.collision_mask = Item.LAYER_WORLD
	_build()


func place_at(point: Vector3, turn := 0.0) -> void:
	spot = point
	facing = turn
	_panic = 0.0
	position = point
	rotation = Vector3(0, turn, 0)


# --- Gospodarz ----------------------------------------------------------------

func think(delta: float, players: Array) -> void:
	var threat := _threat(players)
	if threat != null:
		_panic = PANIC_SECONDS
		_away = Vector3(spot.x - threat.global_position.x, 0, spot.z - threat.global_position.z).normalized()
		if _away == Vector3.ZERO:
			_away = Vector3.FORWARD
	_panic -= delta
	if _panic > 0.0:
		# Zygzakiem, jak to kura.
		_walk(_away.rotated(Vector3.UP, sin(_time * 5.0) * 0.45), RUN_SPEED * delta)
		return
	_mood_left -= delta
	if _mood_left <= 0.0:
		_mood_left = randf_range(1.0, 3.0)
		_stroll = Vector3.ZERO if randf() < 0.5 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if _stroll != Vector3.ZERO:
		_walk(_stroll, WALK_SPEED * delta)


func _threat(players: Array) -> Player:
	var closest: Player = null
	var closest_distance := INF
	for player: Player in players:
		if player.lying:
			continue
		var distance := player.global_position.distance_to(spot)
		if distance < (SNEAK_RADIUS if player.crouch_amount > 0.5 else FEAR_RADIUS) and distance < closest_distance:
			closest = player
			closest_distance = distance
	return closest


## Krok w te strone albo w najblizsza, w ktorej nie ma sciany. Zapedzona w kat stoi.
func _walk(wish: Vector3, length: float) -> void:
	var best := Vector3.ZERO
	var best_room := 0.15
	for turn in TURNS:
		var direction := wish.rotated(Vector3.UP, deg_to_rad(turn))
		var room := _room(direction)
		if room > best_room:
			best = direction
			best_room = room
		if room >= CLEARANCE:
			break
	if best == Vector3.ZERO:
		return
	spot += best * minf(length, best_room)
	facing = atan2(best.x, best.z)


## Ile metrow wolnej drogi jest w te strone.
func _room(direction: Vector3) -> float:
	_feeler.transform.origin = spot + Vector3.UP * (BODY_RADIUS + 0.08)
	_feeler.motion = direction * CLEARANCE
	return get_world_3d().direct_space_state.cast_motion(_feeler)[0] * CLEARANCE


# --- Wyglad ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var running := false
	if is_instance_valid(carrier):
		# We wlasnych rekach dalej i nizej, zeby nie zaslaniala widoku.
		var hold := Vector3(0.12, -0.42, -0.35) if carrier.is_local else Vector3(0, -0.12, 0)
		global_transform = carrier.hold_transform() * Transform3D(Basis(Vector3.UP, PI * 0.75), hold)
	else:
		var before := position
		var weight := 1.0 if position.distance_to(spot) > SNAP_DISTANCE else 1.0 - exp(-SMOOTHING * delta)
		position = position.lerp(spot, weight)
		running = weight < 1.0 and position.distance_to(before) > EXCITED_SPEED * delta
		rotation = Vector3(0, lerp_angle(rotation.y, facing, weight), 0)
	var excited := running or is_instance_valid(carrier)
	_body.position.y = absf(sin(_time * 14.0)) * 0.05 if running else 0.0
	for i in _wings.size():
		_wings[i].rotation.z = (sin(_time * 24.0) * 0.6 + 0.5 if excited else 0.0) * (1.0 if i == 0 else -1.0)
	_cluck.visible = running and not is_instance_valid(carrier)


func _build() -> void:
	_body = B.group(self, "Body", Vector3.ZERO)
	var rust := Color("a4502a")
	var dark := Color("7d3a1e")
	var beak := Color("e2a33c")
	var red := Color("c8322b")
	for x: float in [-0.06, 0.06]:
		B.box(_body, Vector3(0.025, 0.14, 0.025), Vector3(x, 0, 0), beak, false)
		B.box(_body, Vector3(0.05, 0.02, 0.09), Vector3(x, 0, 0.02), beak, false)
	B.box(_body, Vector3(0.24, 0.22, 0.34), Vector3(0, 0.13, 0), rust, false)
	B.box(_body, Vector3(0.14, 0.2, 0.1), Vector3(0, 0.26, -0.18), dark, false)
	B.box(_body, Vector3(0.13, 0.26, 0.13), Vector3(0, 0.27, 0.15), rust, false)
	B.box(_body, Vector3(0.06, 0.05, 0.08), Vector3(0, 0.42, 0.24), beak, false)
	B.box(_body, Vector3(0.04, 0.09, 0.14), Vector3(0, 0.53, 0.15), red, false)
	B.box(_body, Vector3(0.05, 0.07, 0.03), Vector3(0, 0.34, 0.22), red, false)
	for x: float in [-0.066, 0.066]:
		B.box(_body, Vector3(0.012, 0.035, 0.035), Vector3(x, 0.455, 0.18), Color("1f1b18"), false)
	for side: float in [1.0, -1.0]:
		var wing := B.group(_body, "Wing", Vector3(side * 0.12, 0.32, -0.01))
		B.box(wing, Vector3(0.04, 0.15, 0.24), Vector3(side * 0.02, -0.15, 0), dark, false)
		_wings.append(wing)
	_cluck = Label3D.new()
	_cluck.text = "Ko ko ko!"
	_cluck.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cluck.font_size = 44
	_cluck.pixel_size = 0.0035
	_cluck.outline_size = 12
	_cluck.position.y = 0.8
	_cluck.visibility_range_end = 22.0
	add_child(_cluck)
