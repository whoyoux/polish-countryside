class_name Tractor
extends LifeModule
## Ursus. Wrak stoi w PGR-ze, a kazda czesc wyniesiona na nocce (NightShift) cos do niego dodaje. Zlozony stoi
## przy drodze pod brama i wozi cala ekipe: kierowce, dwoch na blotnikach i jednego na palecie z tylu.
## Czasem gasnie i trzeba nim zakrecic. Jezdzi u gospodarza, a kierowca wysyla mu tylko gaz i skret.
## Wiadomosci: prosby "tractor_sit" (miejsce "i"), "tractor_leave", "tractor_drive" (gaz "g", skret "s"),
## "tractor_crank" i "tractor_horn", do wszystkich stan "tractor" (czesci "n", kto siedzi "r", silnik "e")
## i "tractor_noise" (co slychac "k"). Polozenie idzie razem z chodzacymi postaciami, pod kluczem "tractor".

const B := preload("res://scripts/village/builder.gd")

const PARTS := 3
const WRECK := Vector3(81, 0, 37)
const WRECK_YAW := deg_to_rad(25.0)
## Na polnej drodze miedzy brama a szosa, przodem do szosy.
const HOME := Vector3(63, 0, 17)
const HOME_YAW := PI
## Miejsca wzgledem traktora, ktory ma przod w +Z. Pierwsze jest kierowcy.
const SEATS: Array[Vector3] = [Vector3(0, 1.07, -0.62), Vector3(0.72, 1.48, -0.7), Vector3(-0.72, 1.48, -0.7), Vector3(0, 0.6, -1.65)]
const SIZE := Vector3(1.75, 1.1, 3.4)
const CENTER := Vector3(0, 0.95, -0.15)

const TOP_SPEED := 8.0
const BACK_SPEED := 2.4
const ACCEL := 2.6
const BRAKE := 7.0
const COAST := 1.6
const WHEELBASE := 1.85
const MAX_STEER := 0.62
const STEER_SPEED := 1.8
const SEND_SECONDS := 0.1
## Tyle trwa dojazd do odebranego polozenia, troche dluzej niz odstep miedzy nimi.
const GLIDE_SECONDS := 0.13
const STALL_SECONDS := Vector2(22.0, 55.0)
const CRANK_CHANCE := 0.35
## Za tym razem zapala na pewno.
const CRANK_SURE := 4
const HORN_REST := 1.2
const HIT_SPEED := 3.0
const BIG_WHEEL := 0.7
const SMALL_WHEEL := 0.38

const STALL_NOTES: Array[String] = [
	"Zgasł. Ursus też ma swoje humory.",
	"Kichnął, prychnął i stanął.",
	"Silnik robi sobie przerwę na papierosa.",
]

var parts := 0
var riders: Array[int] = [0, 0, 0, 0]
var running := false
var speed := 0.0

var _model: Node3D
var _solid: CollisionShape3D
var _body: AnimatableBody3D
var _wheels := {}
var _engine: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _smoke_in := 0.0
var _steer := 0.0
# Polozenie: skad i dokad jedzie, i ile juz przejechal (0-1).
var _from := Transform3D()
var _to := Transform3D()
var _glide := 1.0
var _sent := Vector2.ZERO
var _send_in := 0.0
## Klawisz, ktorym gracz usiadl, trzeba najpierw puscic. To samo wcisniecie nie moze go od razu zsadzic.
var _may_leave := false
# Tylko u gospodarza.
var _pos := HOME
var _yaw := HOME_YAW
var _wish := Vector2.ZERO
var _stall_in := 0.0
var _cranks := 0
var _horn_rest := 0.0
var _hit := {}


func _ready() -> void:
	# Po graczu i Life, zeby jadacy nie zostawal w tyle.
	process_physics_priority = 12
	process_priority = 6
	var old := life.village.get_node_or_null("Pgr/Tractor")
	if old != null:
		old.free()
	_model = B.model(self, "props/tractor", WRECK)
	# B.model bywa bez interpolacji, a tu chodzi o plynna jazde.
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for part: String in ["WheelFL", "WheelFR", "WheelBL", "WheelBR"]:
		_wheels[part] = _model.find_child(part, true, false) as Node3D
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE + Vector3.UP * 0.35
	_solid.shape = shape
	_solid.position = CENTER - Vector3.UP * 0.17
	_body.add_child(_solid)
	_model.add_child(_body)
	if DisplayServer.get_name() != "headless":
		_engine = GameSound.make_loop("engine_loop", 6.0, 70.0)
		_model.add_child(_engine)
		_horn = AudioStreamPlayer3D.new()
		_horn.stream = load("res://assets/sounds/ambient/horn_000.ogg")
		_horn.pitch_scale = 0.72
		_horn.unit_size = 12.0
		_horn.volume_db = -6.0
		_horn.max_distance = 110.0
		_horn.bus = SettingsOptions.BUS_SFX
		_model.add_child(_horn)
	_show_parts()
	_place(_rest_pose())


# --- Dla reszty gry -------------------------------------------------------------------------

func is_built() -> bool:
	return parts >= PARTS


func seat_of(peer: int) -> int:
	return riders.find(peer) if peer != 0 else -1


func is_riding(peer: int) -> bool:
	return seat_of(peer) >= 0


func driver() -> int:
	return riders[0]


## Jadacy ani nie chodzi, ani nie uzywa rzeczy dookola.
func is_busy(peer: int) -> bool:
	return is_riding(peer)


## U gospodarza: ekipa wyniosla czesc z PGR-u.
func add_part() -> void:
	if is_built():
		return
	parts += 1
	if is_built():
		_pos = HOME
		_yaw = HOME_YAW
	_send()
	life.broadcast({ "a": "note", "t": "Ursus złożony! Stoi na polnej drodze pod bramą PGR-u." if is_built() else "Część trafiła do Ursusa. Zaczyna przypominać traktor." })
	life.refresh_nav()


# --- Lokalny gracz ----------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var player := life.world.local_player()
	var eye := player.global_position + Vector3.UP * player.head.position.y
	if not is_built():
		found.append({ "type": "tractor_look", "point": (WRECK + Vector3.UP * 0.9).move_toward(eye, 1.4), "reach": Life.TALK_REACH, "size": 0.9 })
		return found
	if absf(speed) > 1.0 or life.night_shift.is_carrying(Net.local_id()):
		return found
	# Punkt troche blizej oczu niz siedzenie, bo samo siedzenie zaslania bryla traktora.
	for i in SEATS.size():
		if riders[i] == 0:
			found.append({ "type": "tractor_sit", "index": i, "point": (_model.global_transform * (SEATS[i] + Vector3.UP * 0.05)).move_toward(eye, 0.75), "reach": Life.TALK_REACH, "size": 0.55 })
	return found


func hint_for(target: Dictionary) -> String:
	if target.type == "tractor_look":
		return tr("Ursus bez części (%d z %d). Szukaj ich na nocce") % [parts, PARTS]
	return tr("Siadaj za kierownicą") if target.index == 0 else tr("Wskakuj na Ursusa")


func use_target(target: Dictionary) -> void:
	if target.type == "tractor_sit":
		life.request({ "a": "tractor_sit", "i": target.index })


func _control(player: Player, delta: float) -> void:
	var driving := driver() == player.peer_id
	player.hints = [[Keybinds.label_of("interact"), tr("Zsiądź")]]
	if driving:
		if not running:
			player.hints.push_front([Keybinds.label_of("use"), tr("Zakręć silnikiem")])
		player.hints.append([Keybinds.label_of("alt_use"), tr("Zatrąb")])
	var wish := Vector2.ZERO
	if not Input.is_action_pressed("interact"):
		_may_leave = true
	if player.has_control():
		if Input.is_action_just_pressed("interact") and _may_leave:
			life.request({ "a": "tractor_leave" })
			return
		if driving and Input.is_action_just_pressed("use") and not running:
			life.request({ "a": "tractor_crank" })
		if driving and Input.is_action_just_pressed("alt_use"):
			life.request({ "a": "tractor_horn" })
		wish = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	if not driving:
		return
	_send_in -= delta
	wish = (wish * 4.0).round() / 4.0
	if wish != _sent and _send_in <= 0.0:
		_sent = wish
		_send_in = SEND_SECONDS
		life.request({ "a": "tractor_drive", "g": wish.y, "s": wish.x })


# --- Gospodarz ---------------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	var action := String(message.a)
	if not action.begins_with("tractor_"):
		return false
	match action:
		"tractor_sit":
			_sit(peer, player, zul, int(message.get("i", -1)))
		"tractor_leave":
			_unseat(peer)
		"tractor_drive":
			if driver() == peer:
				_wish = Vector2(clampf(float(message.get("s", 0.0)), -1.0, 1.0), clampf(float(message.get("g", 0.0)), -1.0, 1.0))
		"tractor_crank":
			if driver() == peer and not running:
				_crank()
		"tractor_horn":
			if driver() == peer and _horn_rest <= 0.0:
				_horn_rest = HORN_REST
				life.broadcast({ "a": "tractor_noise", "k": "horn" })
	return true


func _sit(peer: int, player: Player, zul: ZulState, seat: int) -> void:
	if not is_built() or seat < 0 or seat >= SEATS.size() or riders[seat] != 0 or absf(speed) > 1.5:
		return
	if not zul.can_act() or life.is_busy(peer) or life.night_shift.is_carrying(peer) or life.haul.rides.has(peer) or life.haul.rider_of(peer) != 0:
		return
	if player.global_position.distance_to(_pos) > Life.HOST_REACH:
		return
	riders[seat] = peer
	if seat == 0:
		_wish = Vector2.ZERO
	_send()


func _unseat(peer: int) -> void:
	var seat := seat_of(peer)
	if seat < 0:
		return
	riders[seat] = 0
	if seat == 0:
		# Bez kierowcy gasnie i sam sie dotacza.
		_wish = Vector2.ZERO
		running = false
	_send()


func _crank() -> void:
	_cranks += 1
	if randf() < CRANK_CHANCE or _cranks >= CRANK_SURE:
		_cranks = 0
		running = true
		_stall_in = randf_range(STALL_SECONDS.x, STALL_SECONDS.y)
		_send()
		life.broadcast({ "a": "tractor_noise", "k": "start" })
	else:
		life.broadcast({ "a": "tractor_noise", "k": "crank" })


func _stall() -> void:
	running = false
	_send()
	life.broadcast({ "a": "tractor_noise", "k": "stall" })
	for peer in riders:
		if peer != 0:
			life.tell(peer, { "a": "note", "t": STALL_NOTES.pick_random() })


func host_tick(delta: float) -> void:
	if not is_built():
		return
	_horn_rest = maxf(_horn_rest - delta, 0.0)
	for peer in riders.duplicate():
		if peer == 0:
			continue
		var zul := life.zul_of(peer)
		var player := life.world.player_of(peer)
		if zul == null or player == null or not zul.can_act() or player.is_fallen():
			_unseat(peer)
	var before := speed
	_drive(delta)
	if speed == 0.0 and before != 0.0 and driver() == 0:
		life.refresh_nav()
	_meet_bus()
	if absf(speed) > HIT_SPEED:
		_run_over()
	else:
		_hit.clear()


func _drive(delta: float) -> void:
	var gas := _wish.y if running else 0.0
	if running:
		# Na luzie nie gasnie, bo wtedy gaslby glownie komus, kto czeka na kumpli.
		_stall_in -= delta if absf(speed) > 1.0 else 0.0
		if _stall_in <= 0.0:
			_stall()
	if gas == 0.0:
		speed = move_toward(speed, 0.0, COAST * delta)
	elif speed * gas < 0.0:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	else:
		speed = move_toward(speed, TOP_SPEED * gas if gas > 0.0 else BACK_SPEED * gas, ACCEL * delta)
	# Im szybciej, tym lagodniej skreca, bo na zakretach zrzucalby pasazerow.
	var limit := MAX_STEER * lerpf(1.0, 0.4, clampf(absf(speed) / TOP_SPEED, 0.0, 1.0))
	_steer = move_toward(_steer, -_wish.x * limit, STEER_SPEED * delta)
	if speed == 0.0:
		return
	var yaw := _yaw + speed * tan(_steer) / WHEELBASE * delta
	var pos := _pos + Vector3(sin(yaw), 0.0, cos(yaw)) * speed * delta
	if _is_free(pos, yaw):
		_pos = pos
		_yaw = yaw
		return
	if absf(speed) > 1.5:
		life.broadcast({ "a": "tractor_noise", "k": "bump" })
	speed = 0.0


## Nie wjezdza w nic nowego. Z tego, w czym juz stoi (bo cos na niego weszlo), moze wyjechac.
func _is_free(pos: Vector3, yaw: float) -> bool:
	var next := _touching(pos, yaw)
	if next.is_empty():
		return true
	var now := _touching(_pos, _yaw)
	return next.all(func(id: RID) -> bool: return now.has(id))


func _touching(pos: Vector3, yaw: float) -> Array[RID]:
	var box := BoxShape3D.new()
	box.size = SIZE
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = Item.LAYER_WORLD
	query.exclude = [_body.get_rid()]
	query.transform = Transform3D(Basis(Vector3.UP, yaw), pos) * Transform3D(Basis.IDENTITY, CENTER)
	var found: Array[RID] = []
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 8):
		found.append(hit.rid)
	return found


## PKS ma pierwszenstwo i mase. Ekipa laduje na poboczu, a Ursus dojezdza sam.
func _meet_bus() -> void:
	var now: Array = life.bus.where(life.day_cycle.time)
	if now[0] < 0 or absf(now[2]) < 2.5 or riders.all(func(peer: int) -> bool: return peer == 0):
		return
	if absf(_pos.x - now[1]) > Bus.LENGTH / 2.0 + 1.4 or absf(_pos.z - now[3] * Bus.LANE) > Bus.HALF_WIDTH + 0.9:
		return
	var side := 1.0 if _pos.z >= now[3] * Bus.LANE else -1.0
	speed = 0.0
	for peer in riders.duplicate():
		if peer != 0:
			_unseat(peer)
			life.slapstick.run_over(peer, Vector3(Bus.PUSH.x * now[3], Bus.PUSH.y, Bus.PUSH.z * side))
	var aside := Vector3(_pos.x, 0.0, now[3] * Bus.LANE + side * 3.6)
	if _touching(aside, _yaw).is_empty():
		_pos = aside


func _run_over() -> void:
	var inverse := Transform3D(Basis(Vector3.UP, _yaw), _pos).affine_inverse()
	var way := signf(speed)
	for player: Player in life.world.players():
		var peer := player.peer_id
		var at := inverse * player.global_position
		if is_riding(peer) or _hit.has(peer) or absf(at.x) > 1.15 or absf(at.z) > 2.1 or at.y > 1.4:
			continue
		var push := Basis(Vector3.UP, _yaw) * Vector3(2.5 if at.x >= 0.0 else -2.5, 4.0, 6.0 * way)
		if life.slapstick.run_over(peer, push * clampf(absf(speed) / TOP_SPEED, 0.5, 1.0), "Przejechał cię Ursus. Wolno, ale z przekonaniem."):
			_hit[peer] = true


func movers() -> Dictionary:
	return { "tractor": [_pos, _yaw] } if is_built() else {}


func _message() -> Dictionary:
	return { "a": "tractor", "n": parts, "r": riders.duplicate(), "e": running }


func _send() -> void:
	life.broadcast(_message())


# --- U wszystkich --------------------------------------------------------------------------------

## Sam postep. Ursus po wczytaniu stoi tam, gdzie co rano.
func saved() -> Dictionary:
	return { "a": "tractor", "n": parts, "r": [0, 0, 0, 0], "e": false }


func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"tractor":
			var was_built := is_built()
			parts = int(message.n)
			running = bool(message.e)
			_set_riders(message.r)
			_show_parts()
			if is_built() != was_built:
				_place(_rest_pose())
		"tractor_noise":
			_noise(String(message.k))
		"night":
			# Kazdy budzi sie gdzie indziej, a Ursus stoi rano tam, gdzie zawsze.
			_set_riders([0, 0, 0, 0], false)
			running = false
			speed = 0.0
			_pos = HOME
			_yaw = HOME_YAW
			_place(_rest_pose())


func _rest_pose() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, HOME_YAW), HOME) if is_built() else Transform3D(Basis(Vector3.UP, WRECK_YAW), WRECK)


func _place(pose: Transform3D) -> void:
	_from = pose
	_to = pose
	_glide = 1.0
	_model.global_transform = pose
	_model.reset_physics_interpolation()


## Kazda czesc cos dodaje: przednie kola, silnik z maska, a na koniec reszte.
func _show_parts() -> void:
	for step: Array in [[1, ["WheelFL", "WheelFR"]], [2, ["Hood"]], [3, ["Works"]]]:
		for part: String in step[1]:
			(_model.find_child(part, true, false) as Node3D).visible = parts >= step[0]
	(_model.find_child("Bricks", true, false) as Node3D).visible = parts < 1


func _set_riders(fresh: Array, step_down := true) -> void:
	var me := life.world.local_player()
	for i in SEATS.size():
		var gone := riders[i]
		if gone == int(fresh[i]):
			continue
		riders[i] = int(fresh[i])
		if gone != 0 and life.world.player_of(gone) != null:
			var body := life.world.player_of(gone)
			body.seated = false
			body.remove_collision_exception_with(_body)
			if body == me and step_down:
				_step_down(me, i)
		var player := life.world.player_of(riders[i]) if riders[i] != 0 else null
		if player != null:
			player.seated = true
			player.add_collision_exception_with(_body)
			if player == me:
				_sent = Vector2.ZERO
				_may_leave = false
				me.stop_gesture()
				me.yaw = _model.global_rotation.y + PI
				me.position = _seat_place(i, _model.global_transform)
				me.reset_physics_interpolation()


## Zsiada tam, gdzie jest miejsce: obok swojej strony, z drugiej, z tylu albo z przodu.
func _step_down(player: Player, seat: int) -> void:
	var side := -1.0 if SEATS[seat].x < 0.0 else 1.0
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = Item.LAYER_WORLD
	query.exclude = [player.get_rid()]
	for spot: Vector3 in [Vector3(1.7 * side, 0, -0.2), Vector3(-1.7 * side, 0, -0.2), Vector3(0, 0, -2.7), Vector3(0, 0, 2.7)]:
		var at := _model.global_transform * spot
		at.y = 0.1
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.95)
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			player.teleport(at)
			return
	player.teleport(_model.global_transform * Vector3(0, 1.7, 0))


func _seat_place(seat: int, pose: Transform3D) -> Vector3:
	return pose * SEATS[seat]


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key != "tractor":
		return
	var goal := Transform3D(Basis(Vector3.UP, yaw), pos)
	if goal.origin.distance_to(_model.global_position) > 5.0:
		_place(goal)
		return
	_from = _model.global_transform
	_to = goal
	_glide = 1.0 if life.is_authority() else 0.0


func _physics_process(delta: float) -> void:
	if is_built():
		_glide = minf(_glide + delta / GLIDE_SECONDS, 1.0)
		var before := _model.global_transform
		_model.global_transform = _from.interpolate_with(_to, _glide)
		var moved := _model.global_position - before.origin
		var pace := moved.dot(before.basis.z) / delta
		if not life.is_authority():
			speed = lerpf(speed, pace, 0.2)
		_roll(pace, delta, wrapf(_model.global_rotation.y - before.basis.get_euler().y, -PI, PI) / delta)
		# Jadacy nie zderza sie z nim, a pieszego nie wpycha w sciane, tylko potraca (gospodarz).
		_solid.disabled = absf(speed) > 0.4
	var player := life.world.local_player()
	var seat := seat_of(Net.local_id())
	if player == null or seat < 0:
		return
	player.velocity = Vector3.ZERO
	player.position = _seat_place(seat, _model.global_transform)
	_control(player, delta)


func _roll(pace: float, delta: float, turn: float) -> void:
	for part: String in _wheels:
		var wheel: Node3D = _wheels[part]
		var front := part.begins_with("WheelF")
		var spin := pace / (SMALL_WHEEL if front else BIG_WHEEL) * delta
		if front:
			var lean := atan(turn * WHEELBASE / pace) if absf(pace) > 0.5 else 0.0
			wheel.rotation.y = lerpf(wheel.rotation.y, clampf(lean, -MAX_STEER, MAX_STEER), minf(delta * 8.0, 1.0))
		wheel.rotation.x = wrapf(wheel.rotation.x + spin, -PI, PI)


var _shown_yaw := 0.0


func _process(delta: float) -> void:
	var pose := _model.get_global_transform_interpolated()
	var yaw := pose.basis.get_euler().y
	for i in SEATS.size():
		if riders[i] == 0:
			continue
		var player := life.world.player_of(riders[i])
		if player == null:
			continue
		if player.is_local:
			# Widok skreca razem z traktorem.
			player.yaw += wrapf(yaw - _shown_yaw, -PI, PI)
		else:
			# Stan kukielki przychodzi z opoznieniem, a na siedzeniu nie moze odstawac.
			player.global_position = _seat_place(i, pose)
	_shown_yaw = yaw
	_sound(delta)


func _sound(delta: float) -> void:
	if _engine == null:
		return
	var busy := clampf(absf(speed) / TOP_SPEED, 0.0, 1.0)
	_engine.volume_db = move_toward(_engine.volume_db, lerpf(-14.0, -7.0, busy) if running else -60.0, delta * 60.0)
	_engine.pitch_scale = lerpf(0.55, 1.05, busy)
	_smoke_in -= delta
	if running and _smoke_in <= 0.0:
		_smoke_in = lerpf(0.5, 0.18, busy)
		Effects.burst(Effects.Kind.DUST, self, _model.global_transform * Vector3(0.14, 2.1, 1.02), 0.4)


func _noise(kind: String) -> void:
	var at := _model.global_position + Vector3.UP
	match kind:
		"horn":
			if _horn != null:
				_horn.play()
		"crank":
			GameSound.play(GameSound.Kind.CLATTER, self, at, 4.0, 0.6)
			Effects.burst(Effects.Kind.DUST, self, _model.global_transform * Vector3(0.14, 2.1, 1.02), 0.8)
		"start":
			GameSound.play(GameSound.Kind.TUMBLE, self, at, 4.0, 0.7)
			Effects.burst(Effects.Kind.DUST, self, _model.global_transform * Vector3(0.14, 2.1, 1.02), 2.0)
		"stall":
			GameSound.play(GameSound.Kind.BURP_BIG, self, at, 4.0, 0.55)
			Effects.burst(Effects.Kind.DUST, self, _model.global_transform * Vector3(0, 1.2, 1.4), 2.0)
		"bump":
			GameSound.play(GameSound.Kind.TUMBLE, self, at, 2.0, 0.8)
			GameSound.play(GameSound.Kind.ITEM_KNOCK, self, at, 6.0, 0.6)
