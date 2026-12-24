class_name Hen
extends Node3D
## Kura Grazyna. Jej ruch liczy tylko gospodarz (think), a pozostali dostaja pozycje i plynnie do niej
## dojezdzaja. Boi sie stojacych i idacych, ale na kucaka da sie do niej podejsc.
## Przodem jest +Z.

const FEAR_RADIUS := 5.0
## Kucajacy moze podejsc na wyciagniecie reki.
const SNEAK_RADIUS := 1.3
## Szybsza niz chod gracza (4,5), wolniejsza niz sprint (6,5).
const RUN_SPEED := 5.6
const WALK_SPEED := 0.8
const PANIC_SECONDS := 1.2
## Kopnieta leci tyle sekund z taka predkoscia, na taka wysokosc.
const LAUNCH_SECONDS := 0.55
const LAUNCH_SPEED := 11.0
const LAUNCH_HEIGHT := 1.3
const MIDDLE := Vector3(0, 0.33, 0)
## Tyle wolnego miejsca musi miec przed soba, zeby pobiec w dana strone.
const CLEARANCE := 1.4
const BODY_RADIUS := 0.22
## Dalej w strone dzialek i stacji nie ucieka, bo nikt by jej nie znalazl.
const EDGE_X := 60.0
const SMOOTHING := 10.0
## Od takiej predkosci widac, ze ucieka.
const EXCITED_SPEED := 2.5
const SNAP_DISTANCE := 4.0
## Przy tych predkosciach lapki nie slizgaja sie po ziemi (rig.pace() w skrypcie modelu).
const WALK_PACE := 0.63
const RUN_PACE := 4.05
## Dwa razy animacja "Peck".
const PECK_SECONDS := 2.8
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
var _launch_left := 0.0
var _hop_left := 0.0
var _stroll := Vector3.ZERO
var _time := 0.0
var _speed := 0.0
var _peck_in := 1.0
var _model: Node3D
var _animation: AnimationPlayer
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

## Kopniak. Dalej sama ucieka w panice.
func launch(way: Vector3) -> void:
	_launch_left = LAUNCH_SECONDS
	_panic = PANIC_SECONDS + LAUNCH_SECONDS
	_away = way


func think(delta: float, players: Array) -> void:
	if _launch_left > 0.0:
		_launch_left -= delta
		_walk(_away, LAUNCH_SPEED * delta)
		return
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
	if absf(spot.x) > EDGE_X and direction.x * spot.x > 0.0:
		return 0.0
	_feeler.transform.origin = spot + Vector3.UP * (BODY_RADIUS + 0.08)
	_feeler.motion = direction * CLEARANCE
	return get_world_3d().direct_space_state.cast_motion(_feeler)[0] * CLEARANCE


# --- Wyglad ---------------------------------------------------------------------

## U wszystkich: leci w gore po kopniaku.
func hop() -> void:
	_hop_left = LAUNCH_SECONDS


func _process(delta: float) -> void:
	_time += delta
	var speed := 0.0
	if is_instance_valid(carrier):
		# We wlasnych rekach dalej i nizej, zeby nie zaslaniala widoku, i bokiem, zeby widac bylo dziob.
		var hold := Vector3(0.08, -0.68, -0.35) if carrier.is_local else Vector3(0, -0.12, 0)
		var turn := PI * (0.58 if carrier.is_local else 0.75)
		global_transform = carrier.hold_transform() * Transform3D(Basis(Vector3.UP, turn), hold)
	else:
		var weight := 1.0 if position.distance_to(spot) > SNAP_DISTANCE else 1.0 - exp(-SMOOTHING * delta)
		if weight < 1.0:
			speed = position.distance_to(spot) * weight / maxf(delta, 0.0001)
		position = position.lerp(spot, weight)
		rotation = Vector3(0, lerp_angle(rotation.y, facing, weight), 0)
	_hop_left = maxf(_hop_left - delta, 0.0)
	# Fikolek dookola brzucha, a nie lapek.
	var flip := Basis(Vector3.RIGHT, -_hop_left / LAUNCH_SECONDS * TAU)
	_model.basis = flip.scaled(Vector3.ONE * CharacterModel.SCALE)
	_model.position = MIDDLE - flip * MIDDLE + Vector3.UP * sin(_hop_left / LAUNCH_SECONDS * PI) * LAUNCH_HEIGHT
	_speed = lerpf(_speed, speed, 1.0 - exp(-8.0 * delta))
	var running := _speed > EXCITED_SPEED
	_animate(delta, running)
	_cluck.visible = running and not is_instance_valid(carrier)


func _animate(delta: float, running: bool) -> void:
	var wanted := &"Idle"
	var pace := 1.0
	if is_instance_valid(carrier):
		wanted = &"Carried"
	elif running:
		wanted = &"Running_A"
		pace = clampf(_speed / RUN_PACE, 0.7, 1.6)
	elif _speed > 0.2:
		wanted = &"Walking_A"
		pace = clampf(_speed / WALK_PACE, 0.7, 2.5)
	else:
		# Co chwile cos dziobie.
		_peck_in -= delta
		if _peck_in < -PECK_SECONDS:
			_peck_in = randf_range(0.8, 3.0)
		if _peck_in < 0.0:
			wanted = &"Peck"
	_animation.speed_scale = pace
	if _animation.current_animation != wanted:
		_animation.play(wanted, 0.12)


func _build() -> void:
	var model := CharacterModel.make("hen")
	model.scale = Vector3.ONE * CharacterModel.SCALE
	add_child(model)
	_model = model
	_animation = model.get_node("AnimationPlayer") as AnimationPlayer
	_cluck = Label3D.new()
	_cluck.text = "Ko ko ko!"
	_cluck.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cluck.font = preload("res://assets/fonts/name_tag.tres")
	_cluck.font_size = 44
	_cluck.pixel_size = 0.0035
	_cluck.outline_size = 12
	_cluck.position.y = 0.95
	_cluck.visibility_range_end = 22.0
	add_child(_cluck)
