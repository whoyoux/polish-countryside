class_name Rival
extends LifeModule
## Mietek, konkurencyjny zul: chodzi od puszki do puszki, a pelna torbe zanosi pani Magdzie. Przed graczem
## ucieka, ale szybko sie meczy. Zlapanego mozna pobic w pojedynku (Duel) i zabrac mu puszki.

const Data := preload("res://scripts/npc/npc_data.gd")
const Duel := preload("res://scripts/gameplay/duel.gd")

enum State { WALK, PICK, FLEE, TIRED, DUEL, KNOCKED }

const BAG := 12
const START_CANS := 3
const WALK_SPEED := 2.8
const FLEE_SPEED := 5.6
const TIRED_SPEED := 1.8
const PICK_SECONDS := 4.0
const FLEE_SECONDS := 5.0
const TIRED_SECONDS := 6.0
const KNOCKED_SECONDS := 15.0
const SCARE_DISTANCE := 4.5
const DUEL_LIMIT := 40.0
## Tyle puszek bierze Mietek, gdy wygra.
const LOSS := 3
const SHOP_DOOR := Vector3(-18, 0, -5)

var cans := START_CANS
var state := State.WALK
## Pojedynek lokalnego gracza albo null.
var duel: Duel

var _npc: Npc
var _walker: Walker
var _left := 0.0
var _goal_spot := -1
var _fighter := 0


func _ready() -> void:
	for npc: Node in life.in_village("npc"):
		if npc.npc_id == &"rival":
			_npc = npc


func npc_body() -> Npc:
	return _npc


func is_busy(peer: int) -> bool:
	return (duel != null and peer == Net.local_id()) or (state == State.DUEL and peer == _fighter)


func can_fight() -> bool:
	return cans > 0 and state != State.DUEL and state != State.KNOCKED


func candidates() -> Array[Dictionary]:
	if duel != null or not can_fight():
		return []
	return [{ "type": "duel", "point": _npc.global_position + Vector3.UP * 1.1, "reach": Life.REACH, "size": 0.6 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Pobij Mietka i zabierz puszki (%d)") % cans


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "duel" })


# --- Pojedynek u lokalnego gracza ---------------------------------------------

func _physics_process(delta: float) -> void:
	if duel == null:
		return
	if not life.local_zul().can_act():
		_finish_duel(false)
		return
	duel.tick(delta)
	var player := life.world.local_player()
	if player != null and player.has_control() and Input.is_action_just_pressed("use"):
		duel.press()
	if duel.is_over():
		_finish_duel(duel.is_won())


func _finish_duel(won: bool) -> void:
	duel = null
	life.request({ "a": "duel_end", "w": won })


# --- Gospodarz ----------------------------------------------------------------

func host_tick(delta: float) -> void:
	if _walker == null:
		_walker = Walker.new(life.nav, _npc.position, _npc.rotation.y)
	_left -= delta
	match state:
		State.WALK:
			_walk(delta)
		State.PICK:
			if _left <= 0.0:
				if _goal_spot >= 0 and life.take_spot(_goal_spot):
					cans += 1
				_goal_spot = -1
				_set_state(State.WALK)
		State.FLEE:
			_walker.step(delta, FLEE_SPEED)
			if not _walker.is_moving():
				_run_away(_nearest_player(INF))
			if _left <= 0.0:
				_walker.stop()
				_set_state(State.TIRED, TIRED_SECONDS)
		State.TIRED:
			var chaser := _nearest_player(SCARE_DISTANCE * 2.0)
			if chaser != null and not _walker.is_moving():
				_run_away(chaser)
			_walker.step(delta, TIRED_SPEED)
			if _left <= 0.0:
				_walker.stop()
				_set_state(State.WALK)
		State.DUEL:
			var fighter := life.world.player_of(_fighter)
			if fighter == null or _left <= 0.0:
				_end_duel(false)
			else:
				_walker.face(fighter.global_position)
		State.KNOCKED:
			if _left <= 0.0:
				_set_state(State.WALK)
	if state in [State.WALK, State.PICK] and cans > 0:
		var scary := _nearest_player(SCARE_DISTANCE)
		if scary != null:
			_goal_spot = -1
			_run_away(scary)
			_set_state(State.FLEE, FLEE_SECONDS)


func _walk(delta: float) -> void:
	if cans >= BAG:
		_walker.go_to(SHOP_DOOR)
		_walker.step(delta, WALK_SPEED)
		if _walker.position.distance_to(SHOP_DOOR) < 1.5 or not _walker.is_moving():
			cans = 0
			_walker.stop()
			_broadcast()
		return
	if _goal_spot >= 0 and life.spots[_goal_spot] == &"":
		# Ktos go ubiegl.
		_goal_spot = -1
		_walker.stop()
	if _goal_spot < 0:
		_goal_spot = _pick_spot()
		if _goal_spot < 0:
			return
		_walker.go_to(life.spot_nodes[_goal_spot].global_position)
	_walker.step(delta, WALK_SPEED)
	if not _walker.is_moving():
		if _walker.position.distance_to(life.spot_nodes[_goal_spot].global_position) < 2.5:
			_set_state(State.PICK, PICK_SECONDS)
		else:
			_goal_spot = -1


## Jedna z trzech najblizszych puszek, zeby nie chodzil zawsze tak samo.
func _pick_spot() -> int:
	var full: Array[int] = []
	for i in life.spots.size():
		if life.spots[i] != &"":
			full.append(i)
	if full.is_empty():
		return -1
	full.sort_custom(func(a: int, b: int) -> bool:
		return life.spot_nodes[a].global_position.distance_to(_walker.position) < life.spot_nodes[b].global_position.distance_to(_walker.position))
	return full[randi() % mini(3, full.size())]


func _nearest_player(within: float) -> Player:
	var best: Player = null
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		var distance := player.global_position.distance_to(_walker.position)
		if zul != null and zul.can_act() and distance < within:
			best = player
			within = distance
	return best


## Do miejsca, ktore jest daleko od gracza i w druga strone niz on.
func _run_away(from: Player) -> void:
	if from == null:
		return
	var away := (_walker.position - from.global_position).normalized()
	var best := Vector3.INF
	var best_score := -INF
	for node: Node3D in life.spot_nodes:
		var to := node.global_position - _walker.position
		if to.length() < 8.0:
			continue
		var score := to.normalized().dot(away) * 30.0 - to.length() * 0.3
		if score > best_score:
			best_score = score
			best = node.global_position
	if best != Vector3.INF:
		_walker.stop()
		_walker.go_to(best)


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"duel":
			if can_fight() and zul.can_act() and not life.is_busy(peer) and _walker != null and player.global_position.distance_to(_walker.position) <= Life.HOST_REACH:
				_fighter = peer
				_walker.stop()
				_set_state(State.DUEL, DUEL_LIMIT)
				life.tell(peer, { "a": "duel_start" })
		"duel_end":
			if state == State.DUEL and peer == _fighter:
				_end_duel(bool(message.get("w", false)))
		_:
			return false
	return true


func _end_duel(won: bool) -> void:
	var zul := life.zul_of(_fighter)
	if won and zul != null:
		while cans > 0 and zul.collect(&"can"):
			cans -= 1
	elif zul != null:
		for amount: int in zul.remove_empties(LOSS).values():
			cans += amount
	if zul != null:
		life.send_zul(_fighter)
		life.tell(_fighter, { "a": "line", "w": _npc.display_name, "t": Data.PEOPLE[&"rival"]["lines"]["duel_won" if won else "duel_lost"].pick_random() })
	life.tell(_fighter, { "a": "duel_stop" })
	_fighter = 0
	if won:
		_set_state(State.KNOCKED, KNOCKED_SECONDS)
	else:
		# Zwyciezca odchodzi z lupem, zanim znowu sie wystraszy.
		_set_state(State.FLEE, FLEE_SECONDS)


func _set_state(new_state: State, seconds := 0.0) -> void:
	state = new_state
	_left = seconds
	_broadcast()


func _broadcast() -> void:
	Net.send_game(_message())
	apply(_message())


func _message() -> Dictionary:
	return { "a": "rival", "c": cans, "s": state }


func movers() -> Dictionary:
	return { "rival": [_walker.position, _walker.yaw] } if _walker != null else {}


# --- U wszystkich -------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"rival":
			cans = int(message.c)
			state = int(message.s) as State
			_npc.lying = state == State.KNOCKED
		"duel_start":
			duel = Duel.new(life.day, life.local_zul().sway())
		"duel_stop":
			duel = null


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "rival":
		_npc.move_to(pos, yaw)
