class_name Bus
extends LifeModule
## PKS, ktory trzy razy dziennie przejezdza przez wies. Jadacy na wschod staje na przystanku, a na zachod tylko trabi.
## Polozenie wynika z godziny, wiec kazda kopia gry liczy je sama. Kto stoi na drodze, ten leci daleko,
## ale nic nie traci. O potraceniu decyduje gospodarz.

const B := preload("res://scripts/village/builder.gd")

## [godzina, kierunek]: 1 to na wschod, z postojem.
const RUNS: Array[Array] = [[9.0, 1.0], [13.5, -1.0], [17.0, 1.0], [20.6, -1.0]]
const FAR := 137.0
const STOP_X := 11.0
const LANE := 1.45
const SPEED := 13.0
const BRAKE := 20.0
const DWELL := 9.0
const LENGTH := 9.2
const HALF_WIDTH := 1.25
const WHEEL := 0.48
## Wzdluz drogi, w gore i na pobocze.
const PUSH := Vector3(11.0, 6.5, 5.5)
## Tak daleko przed maska postacie schodza z drogi, a kierowca trabi na gracza.
const WARN := 17.0

var speed := 0.0

var _model: Node3D
var _solid: CollisionShape3D
var _wheels: Array[Node3D] = []
var _sign: Label3D
var _engine: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _horn_in := 0.0
var _hit := {}
var _run := -1


func _ready() -> void:
	_model = B.model(self, "props/pks_bus", Vector3(-FAR, 0, LANE))
	for node: Node in _model.find_children("Wheel*", "MeshInstance3D", true, false):
		_wheels.append(node as Node3D)
	_sign = B.sign_text(_model, "", Vector3(0, 2.72, 4.63), 0.3, Color("ffc83a"))
	for side: float in [-1.0, 1.0]:
		B.sign_text(_model, "PKS BŁOTNICA", Vector3(side * 1.24, 1.0, 0.6), 0.34, Color.WHITE).rotation_degrees.y = 90.0 * side
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF_WIDTH * 2.0, 2.9, LENGTH)
	_solid.shape = shape
	_solid.position.y = 1.5
	_solid.disabled = true
	body.add_child(_solid)
	_model.add_child(body)
	_model.visible = false
	Walker.danger = Rect2()
	if DisplayServer.get_name() == "headless":
		return
	_engine = GameSound.make_loop("engine_loop", 7.0, 70.0)
	_model.add_child(_engine)
	_horn = AudioStreamPlayer3D.new()
	_horn.stream = load("res://assets/sounds/ambient/horn_000.ogg")
	_horn.unit_size = 12.0
	_horn.max_distance = 120.0
	_horn.bus = SettingsOptions.BUS_SFX
	_model.add_child(_horn)


func _exit_tree() -> void:
	Walker.danger = Rect2()


## Droga przejechana po tylu sekundach od startu, z hamowaniem na `goal` metrze. Ostatnie BRAKE metrow zwalnia rowno.
static func _until_stop(since: float, goal: float) -> float:
	var cruise := (goal - BRAKE) / SPEED
	if since < cruise:
		return since * SPEED
	var braking := minf(since - cruise, 2.0 * BRAKE / SPEED)
	return goal - BRAKE + SPEED * braking - SPEED * SPEED / (4.0 * BRAKE) * braking * braking


## [numer kursu, x, predkosc, kierunek] o tej sekundzie dnia. Numer -1, gdy autobusu nie ma.
func where(time: float) -> Array:
	for i in RUNS.size():
		var since := time - Train.seconds_at(RUNS[i][0])
		var way: float = RUNS[i][1]
		if since < 0.0:
			continue
		if way < 0.0:
			if since < FAR * 2.0 / SPEED:
				return [i, FAR - since * SPEED, SPEED, way]
			continue
		var goal := FAR + STOP_X
		var arrive := (goal - BRAKE) / SPEED + 2.0 * BRAKE / SPEED
		var rest := FAR - STOP_X
		if since < arrive:
			var at := _until_stop(since, goal)
			return [i, at - FAR, (_until_stop(since + 0.05, goal) - at) / 0.05, way]
		if since < arrive + DWELL:
			return [i, STOP_X, 0.0, way]
		# Ruszanie to hamowanie puszczone od tylu.
		var left := (rest - BRAKE) / SPEED + 2.0 * BRAKE / SPEED - (since - arrive - DWELL)
		if left > 0.0:
			var at := _until_stop(left, rest)
			return [i, FAR - at, (_until_stop(left + 0.05, rest) - at) / 0.05, way]
	return [-1, -FAR, 0.0, 1.0]


func _physics_process(delta: float) -> void:
	var now := where(life.day_cycle.time)
	if now[0] != _run:
		_run = now[0]
		_hit.clear()
		if _run >= 0:
			_sign.text = "BŁOTNICA" if now[3] > 0.0 else "ZJAZD"
	_model.visible = _run >= 0
	speed = now[2]
	_solid.set_deferred("disabled", _run < 0 or speed > 0.4)
	if life.is_authority():
		# Chodzace postacie nie wchodza na ten kawalek drogi, a kto na nim stoi, ten schodzi.
		var ahead := WARN if speed > 0.5 else 1.0
		var x: float = now[1]
		Walker.danger = Rect2(x - LENGTH / 2.0 - (ahead if now[3] < 0.0 else 1.0), now[3] * LANE - HALF_WIDTH - 0.5, LENGTH + ahead + 1.0, HALF_WIDTH * 2.0 + 1.0) if _run >= 0 else Rect2()
	if _run < 0:
		_quiet(delta)
		return
	_model.position = Vector3(now[1], 0, now[3] * LANE)
	_model.rotation.y = PI / 2.0 * now[3]
	for wheel in _wheels:
		wheel.rotation.x += speed / WHEEL * delta
	# Buda buja sie na dziurach, a przy hamowaniu nurkuje.
	_model.rotation.z = 0.008 * sin(now[1] * 0.9) * minf(speed / SPEED, 1.0)
	if life.is_authority() and speed > 2.5:
		_run_over(now[3])
	_sound(delta, now[3])


func _run_over(way: float) -> void:
	for player: Player in life.world.players():
		var peer := player.peer_id
		var to := player.global_position - _model.position
		if _hit.has(peer) or absf(to.z) > HALF_WIDTH + 0.35 or absf(to.x) > LENGTH / 2.0 + 0.4 or to.y > 2.5:
			continue
		var side := 1.0 if to.z >= 0.0 else -1.0
		if life.slapstick.run_over(peer, Vector3(PUSH.x * way, PUSH.y, PUSH.z * side) * clampf(speed / SPEED, 0.4, 1.0)):
			_hit[peer] = true


func _sound(delta: float, way: float) -> void:
	if _engine == null:
		return
	var busy := speed / SPEED
	_engine.volume_db = move_toward(_engine.volume_db, lerpf(-9.0, -1.0, busy), delta * 40.0)
	_engine.pitch_scale = lerpf(0.85, 1.7, busy)
	_horn_in -= delta
	if _horn_in > 0.0 or speed < 4.0:
		return
	for player: Player in life.world.players():
		var ahead := (player.global_position.x - _model.position.x) * way
		if ahead > 0.0 and ahead < WARN * 1.9 and absf(player.global_position.z - _model.position.z) < 2.0:
			_horn_in = 2.2
			_horn.play()
			return


func _quiet(delta: float) -> void:
	if _engine != null:
		_engine.volume_db = move_toward(_engine.volume_db, -60.0, delta * 40.0)
