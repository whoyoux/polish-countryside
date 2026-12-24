class_name Wildlife
extends LifeModule
## Ptaki: bocian z gniazda na slupie i wroble, ktore uciekaja spod nog. Niczego nie zmieniaja w grze.
## Bocian lata wedlug zegara, wiec wszyscy widza to samo. Wroble kazdy komputer liczy sobie.

const STORK := "res://assets/models/characters/stork.glb"
const SPARROW := "res://assets/models/props/sparrow.glb"
const Village := preload("res://scripts/village/village.gd")

## Od i do ktorej godziny bocian lowi zaby na stawie.
const TRIPS: Array[Vector2] = [Vector2(9.6, 11.4), Vector2(14.6, 16.4), Vector2(18.4, 19.4)]
const FLIGHT_SECONDS := 11.0
const FLIGHT_HEIGHT := 13.0
const STORK_SCALE := 0.95
## Co tyle sekund w gniezdzie klekocze.
const CLATTER_EVERY := 38.0
const CLATTER_SECONDS := 4.0

## Stada wrobli: gdzie dziobia.
const FLOCKS: Array[Vector3] = [Vector3(-6.4, 0, -6.2), Vector3(5.6, 0, 9.4), Vector3(4.6, 0, -41.0), Vector3(-6.0, 0, 26.0), Vector3(-41.0, 0, 6.6)]
## Kalenica kosciola: te siedza na dachu i sploszy je tylko dzwon.
const ROOF := Vector3(2, 9.55, -56)
const FLOCK_SIZE := 5
const SCARE := 4.2
const SCARE_CROUCHED := 1.7
const COME_BACK := 11.0
const PERCH_Y := 6.95
const BED_HOUR := 20.4

var _stork: Node3D
var _stork_player: AnimationPlayer
var _nest := Vector3.ZERO
var _pond := Vector3.ZERO
var _clatter_heard := -1
## { birds, at, away, back_in }
var _flocks: Array[Dictionary] = []
var _time := 0.0
var _look_in := 0.0


func _ready() -> void:
	_nest = (life.in_village("stork_nest")[0] as Node3D).global_position
	# Przy brzegu, zeby bylo go widac z drogi.
	_pond = Village.POND + Vector3(6.5, 0, -7.5)
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_stork = (load(STORK) as PackedScene).instantiate()
	_stork.scale = Vector3.ONE * STORK_SCALE
	add_child(_stork)
	_stork_player = _stork.get_node("AnimationPlayer")
	for animation: String in ["Idle", "Clatter", "Walking_A", "Peck", "Fly"]:
		_stork_player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	for at in FLOCKS:
		_flocks.append(_make_flock(at))
	_flocks.append(_make_flock(ROOF))
	for i in FLOCK_SIZE:
		var bird: Dictionary = _flocks[-1].birds[i]
		bird.spot = ROOF + Vector3(0, 0, (i - 2) * 0.55)
		bird.hop_in = INF
		(bird.node as Node3D).global_position = bird.spot
		(bird.node as Node3D).rotation.y = PI / 2.0 if i % 2 == 0 else -PI / 2.0


func _process(delta: float) -> void:
	_time += delta
	_move_stork()
	_look_in -= delta
	var look := _look_in <= 0.0
	if look:
		_look_in = 0.15
	for flock in _flocks:
		if look:
			_watch(flock)
		for bird: Dictionary in flock.birds:
			_move_bird(bird, delta)


# --- Bocian -------------------------------------------------------------------------

## Co robi o tej sekundzie dnia: [animacja, miejsce, obrot].
func stork_at(time: float) -> Array:
	for trip in TRIPS:
		var from := Train.seconds_at(trip.x)
		var to := Train.seconds_at(trip.y)
		if time < from or time > to + FLIGHT_SECONDS:
			continue
		if time < from + FLIGHT_SECONDS:
			return _flight(_nest, _pond, (time - from) / FLIGHT_SECONDS)
		if time > to:
			return _flight(_pond, _nest, (time - to) / FLIGHT_SECONDS)
		# Na stawie: pare krokow, dziob w wode i znowu.
		var beat := (time - from) / 7.0
		var step := floori(beat)
		var here := _pond_spot(step)
		var next := _pond_spot(step + 1)
		var turn := atan2(next.x - here.x, next.z - here.z)
		var part := fposmod(beat, 1.0)
		if part < 0.55:
			return ["Peck" if part > 0.2 else "Idle", here, turn]
		return ["Walking_A", here.lerp(next, (part - 0.55) / 0.45), turn]
	var clatter := fposmod(time, CLATTER_EVERY) < CLATTER_SECONDS
	return ["Clatter" if clatter else "Idle", _nest, 0.35 * sin(floorf(time / CLATTER_EVERY) * 2.4)]


func _pond_spot(step: int) -> Vector3:
	return _pond + Vector3(sin(step * 1.7) * 1.6, -0.12, cos(step * 2.3) * 1.4)


func _flight(from: Vector3, to: Vector3, part: float) -> Array:
	var side := (to - from).cross(Vector3.UP).normalized() * 14.0
	var middle := (from + to) / 2.0 + side + Vector3.UP * FLIGHT_HEIGHT
	var along := smoothstep(0.0, 1.0, part)
	var at := _curve(from, middle, to, along)
	var ahead := _curve(from, middle, to, minf(along + 0.02, 1.02))
	return ["Fly", at, atan2(ahead.x - at.x, ahead.z - at.z)]


static func _curve(from: Vector3, middle: Vector3, to: Vector3, part: float) -> Vector3:
	return from.lerp(middle, part).lerp(middle.lerp(to, part), part)


func _move_stork() -> void:
	var now := stork_at(life.day_cycle.time)
	if _stork_player.current_animation != now[0]:
		_stork_player.play(now[0], 0.35)
	_stork.global_position = now[1]
	_stork.rotation.y = lerp_angle(_stork.rotation.y, now[2], 0.08)
	if now[0] == "Clatter":
		var number := floori(life.day_cycle.time / CLATTER_EVERY)
		if number != _clatter_heard:
			_clatter_heard = number
			GameSound.play(GameSound.Kind.CLATTER, self, _nest + Vector3.UP, 6.0)


# --- Wroble ---------------------------------------------------------------------------

func _make_flock(at: Vector3) -> Dictionary:
	var birds: Array[Dictionary] = []
	# Siadaja na poprzeczce najblizszego slupa.
	var pole := -105.0 + roundf((at.x + 105.0) / 20.0) * 20.0
	for i in FLOCK_SIZE:
		var node := (load(SPARROW) as PackedScene).instantiate() as Node3D
		node.scale = Vector3.ONE * 1.25
		add_child(node)
		for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).visibility_range_end = 48.0
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spot := at + Vector3(randf_range(-1.3, 1.3), 0, randf_range(-1.3, 1.3))
		node.global_position = spot
		node.rotation.y = randf() * TAU
		var perch := Vector3(pole, PERCH_Y, -4.0 + (i - 2) * 0.32)
		if at.z < -20.0 or at.z > 20.0:
			# Daleko od drogi siadaja na drzewach, a wiec znikaja w gorze.
			perch = at + Vector3(randf_range(-9, 9), 12.0, randf_range(-14, -8))
		birds.append({ "node": node, "left": node.find_child("WingL*", true, false), "right": node.find_child("WingR*", true, false),
			"spot": spot, "perch": perch, "fly": -1.0, "up": false, "from": spot, "wait": 0.0, "hop_in": randf_range(0.2, 2.0), "hop": -1.0, "hop_from": spot, "seconds": 1.0 })
		_fold(birds[-1])
	return { "birds": birds, "at": at, "away": false, "back_in": 0.0 }


func _watch(flock: Dictionary) -> void:
	var nearest := INF
	var scared := life.day_cycle.hour() > BED_HOUR
	for player: Player in life.world.players():
		var distance := player.global_position.distance_to(flock.at)
		nearest = minf(nearest, distance)
		if distance < (SCARE_CROUCHED if player.crouching else SCARE):
			scared = true
	if not flock.away and scared:
		_fly_away(flock)
	elif flock.away:
		flock.back_in = maxf(flock.back_in - 0.15, 0.0)
		if flock.back_in <= 0.0 and nearest > COME_BACK and not scared:
			flock.away = false
			for bird: Dictionary in flock.birds:
				_take_off(bird, false)


func _fly_away(flock: Dictionary) -> void:
	flock.away = true
	flock.back_in = randf_range(9.0, 16.0)
	GameSound.play(GameSound.Kind.FLUTTER, self, (flock.at as Vector3) + Vector3.UP * 0.5)
	for bird: Dictionary in flock.birds:
		_take_off(bird, true)


## Halas sploszyl wszystkie stada w poblizu.
func scare(point: Vector3, distance: float) -> void:
	for flock in _flocks:
		if not flock.away and point.distance_to(flock.at) < distance:
			_fly_away(flock)


func _take_off(bird: Dictionary, up: bool) -> void:
	bird.up = up
	bird.wait = randf_range(0.0, 0.22 if up else 1.6)
	bird.from = (bird.node as Node3D).global_position
	bird.fly = 0.0
	bird.hop = -1.0
	bird.seconds = maxf((bird.from as Vector3).distance_to(bird.perch if up else bird.spot) / (9.0 if up else 6.5), 0.5)


func _move_bird(bird: Dictionary, delta: float) -> void:
	var node := bird.node as Node3D
	if bird.fly >= 0.0:
		bird.wait -= delta
		if bird.wait > 0.0:
			return
		bird.fly += delta / bird.seconds
		var goal: Vector3 = bird.perch if bird.up else bird.spot
		var part := clampf(bird.fly, 0.0, 1.0)
		var eased := 1.0 - (1.0 - part) * (1.0 - part)
		var at := (bird.from as Vector3).lerp(goal, eased) + Vector3.UP * sin(part * PI) * 0.8
		var way := goal - (bird.from as Vector3)
		node.global_position = at
		node.rotation = Vector3(-0.5 if bird.up else 0.2, atan2(way.x, way.z), 0)
		var flap := sin(_time * 62.0 + float(bird.seconds) * 50.0) * 1.0
		(bird.left as Node3D).rotation.z = flap
		(bird.right as Node3D).rotation.z = -flap
		if part >= 1.0:
			bird.fly = -1.0
			node.rotation.x = 0.0
			_fold(bird)
		return
	if bird.up:
		return
	# Na ziemi: podskok, dziobniecie, podskok.
	if bird.hop >= 0.0:
		bird.hop += delta / 0.16
		var part := minf(bird.hop, 1.0)
		node.global_position = (bird.hop_from as Vector3).lerp(bird.spot, part) + Vector3.UP * sin(part * PI) * 0.09
		if part >= 1.0:
			bird.hop = -1.0
		return
	if bird.hop_in == INF:
		return
	bird.hop_in -= delta
	node.rotation.x = 0.75 * maxf(sin(bird.hop_in * 9.0), 0.0) if fposmod(bird.hop_in, 2.0) < 0.9 else 0.0
	if bird.hop_in <= 0.0:
		bird.hop_in = randf_range(0.4, 2.2)
		bird.hop_from = node.global_position
		node.rotation.x = 0.0
		node.rotation.y += randf_range(-1.1, 1.1)
		var center: Vector3 = _flock_of(bird).at
		var next: Vector3 = (bird.hop_from as Vector3) + node.global_basis.z.normalized() * 0.24
		if next.distance_to(center) > 1.8:
			node.rotation.y = atan2(center.x - next.x, center.z - next.z)
			next = bird.hop_from
		bird.spot = next
		bird.hop = 0.0


func _flock_of(bird: Dictionary) -> Dictionary:
	for flock in _flocks:
		if (flock.birds as Array).has(bird):
			return flock
	return _flocks[0]


func _fold(bird: Dictionary) -> void:
	(bird.left as Node3D).rotation.z = -1.15
	(bird.right as Node3D).rotation.z = 1.15
