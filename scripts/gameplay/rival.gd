class_name Rival
extends LifeModule
## Mietek, konkurencyjny zul: chodzi od puszki do puszki, a pelna torbe zanosi pani Magdzie. Przed graczem
## ucieka, ale szybko sie meczy. Zlapanego mozna pobic w pojedynku (Duel) i zabrac mu puszki.
## Co jakis czas sam kradnie (Theft): podkrada sie do gracza, ktory go nie widzi albo lezy nieprzytomny.
## Zauwazony po chwili ucieka.

const Data := preload("res://scripts/npc/npc_data.gd")
const Duel := preload("res://scripts/gameplay/duel.gd")

enum State { WALK, PICK, FLEE, TIRED, DUEL, KNOCKED, SNEAK, STEAL }

const BAG := 12
const START_CANS := 3
const WALK_SPEED := 2.8
const FLEE_SPEED := 5.6
## Z wozkiem ucieka wolniej, wiec da sie go dogonic sprintem.
const CART_FLEE_SPEED := 4.9
const TIRED_SPEED := 1.8
const PICK_SECONDS := 4.0
const FLEE_SECONDS := 5.0
const TIRED_SECONDS := 6.0
const KNOCKED_SECONDS := 15.0
const SCARE_DISTANCE := 4.5
const DUEL_LIMIT := 40.0
## Tyle puszek bierze Mietek, gdy wygra.
const LOSS := 3
## Przerwa miedzy kradziezami.
const THEFT_SECONDS := 50.0
const THEFT_RANGE := 28.0
const ASLEEP_RANGE := 45.0
const SNEAK_SECONDS := 25.0
const SNEAK_SPEED := 3.4
const RUN_UP_SPEED := 5.2
## Od tej odleglosci juz nie biegnie, tylko sie skrada.
const SNEAK_DISTANCE := 7.0
const GRAB_DISTANCE := 1.9
const SIGHT := 14.0
## Tyle trzeba na niego patrzec, zeby zrezygnowal.
const SEEN_SECONDS := 1.0
const SHOP_DOOR := Vector3(-18, 0, -5)

var cans := START_CANS
## Ukradziony wozek. Nadmiar puszek z niego jest w cans, a zlom czeka na tego, kto odbije wozek.
var cart := false
## Jak czesto przytomnemu kradnie wozek zamiast puszek.
var cart_chance := 0.5
var state := State.WALK
## Pojedynek lokalnego gracza albo null.
var duel: Duel
## Za ile sekund sprobuje kogos okrasc. Tylko u gospodarza.
var next_theft := THEFT_SECONDS

var _npc: Npc
var _walker: Walker
var _left := 0.0
var _goal_spot := -1
var _fighter := 0
var _victim := 0
var _seen := 0.0
var _cart_scrap := {}
var _cart_stolen := {}
var _cart_gear := {}


func _ready() -> void:
	for npc: Node in life.in_village("npc"):
		if npc.npc_id == &"rival":
			_npc = npc


func npc_body() -> Npc:
	return _npc


func is_busy(peer: int) -> bool:
	return (duel != null and peer == Net.local_id()) or (state == State.DUEL and peer == _fighter)


func can_fight() -> bool:
	return _has_loot() and state not in [State.DUEL, State.KNOCKED, State.STEAL]


## Czy ma cos, o co warto sie bic. W urodziny o puszki nikt go nie rusza, ale kradziony wozek trzeba oddac.
func _has_loot() -> bool:
	return cart or (cans > 0 and not life.events.today.is_rival_kind())


func candidates() -> Array[Dictionary]:
	if duel != null or not can_fight():
		return []
	return [{ "type": "duel", "point": _npc.global_position + Vector3.UP * 1.1, "reach": Life.REACH, "size": 0.6 }]


func hint_for(_target: Dictionary) -> String:
	if cart and not life.local_zul().cart:
		return tr("Pobij Mietka i odbij wózek")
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
	next_theft -= delta
	if state == State.WALK and next_theft <= 0.0 and not life.events.today.is_rival_kind() and not life.election.has_law(&"no_rival"):
		_look_for_victim()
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
			_walker.step(delta, CART_FLEE_SPEED if cart else FLEE_SPEED)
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
		State.SNEAK:
			_sneak(delta)
		State.STEAL:
			var robbed := life.world.player_of(_victim)
			if not life.theft.is_busy(_victim):
				_escape(robbed)
			elif robbed != null:
				_walker.face(robbed.global_position)
	if state in [State.WALK, State.PICK] and _has_loot():
		var scary := _nearest_player(SCARE_DISTANCE)
		if scary != null:
			_goal_spot = -1
			_run_away(scary)
			_set_state(State.FLEE, FLEE_SECONDS)


# --- Kradziez -------------------------------------------------------------------

## Najblizszy gracz z puszkami, ktory go nie widzi. Do sklepu Mietek za nikim nie wejdzie.
func _look_for_victim() -> void:
	next_theft = 1.0
	if cans >= BAG:
		return
	var best := 0
	var best_distance := INF
	for player: Player in life.world.players():
		if not life.theft.can_be_robbed(player.peer_id) or life.goat.guards(player.global_position):
			continue
		var asleep := life.zul_of(player.peer_id).is_passed_out()
		var distance := player.global_position.distance_to(_walker.position)
		if distance > (ASLEEP_RANGE if asleep else THEFT_RANGE) or distance >= best_distance or (not asleep and _is_seen_by(player)):
			continue
		var path := life.nav.path(_walker.position, player.global_position)
		if path.is_empty() or path[-1].distance_to(player.global_position) > GRAB_DISTANCE:
			continue
		best = player.peer_id
		best_distance = distance
	if best != 0:
		_victim = best
		_seen = 0.0
		_goal_spot = -1
		_walker.stop()
		_set_state(State.SNEAK, SNEAK_SECONDS)


func _sneak(delta: float) -> void:
	var player := life.world.player_of(_victim)
	if player == null or _left <= 0.0 or not life.theft.can_be_robbed(_victim):
		next_theft = THEFT_SECONDS / 2.0
		_walker.stop()
		_set_state(State.WALK)
		return
	if life.goat.guards(player.global_position):
		_escape(player)
		return
	var witness := _witness()
	_seen = _seen + delta if witness != null else maxf(_seen - delta * 0.5, 0.0)
	if _seen >= SEEN_SECONDS:
		life.tell(witness.peer_id, { "a": "line", "w": _npc.display_name, "t": Data.PEOPLE[&"rival"]["lines"]["spotted"].pick_random() })
		_escape(witness)
		return
	var asleep := life.zul_of(_victim).is_passed_out()
	var distance := player.global_position.distance_to(_walker.position)
	if distance <= GRAB_DISTANCE and (asleep or not Theft.in_view(player, _walker.position)):
		_walker.stop()
		_set_state(State.STEAL)
		life.theft.rob_as_rival(_victim)
		return
	var back := Vector3.ZERO if asleep else Vector3.BACK.rotated(Vector3.UP, player.yaw) * 0.9
	_walker.go_to(player.global_position + back)
	_walker.step(delta, RUN_UP_SPEED if distance > SNEAK_DISTANCE else SNEAK_SPEED)


## Kto go teraz widzi, albo null.
func _witness() -> Player:
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if zul != null and zul.can_act() and _is_seen_by(player):
			return player
	return null


func _is_seen_by(player: Player) -> bool:
	if player.global_position.distance_to(_walker.position) > SIGHT or not Theft.in_view(player, _walker.position):
		return false
	var eye := player.global_position + Vector3.UP * player.head.position.y
	return life.sees(player, eye, _walker.position + Vector3.UP * 1.3, 0.6)


func _escape(from: Player) -> void:
	next_theft = THEFT_SECONDS
	_victim = 0
	_run_away(from)
	_set_state(State.FLEE, FLEE_SECONDS)


## Lup trafia do torby Mietka, wiec da sie go odbic w pojedynku.
func steal_from(zul: ZulState, count: int) -> int:
	var asleep := zul.is_passed_out()
	var stolen := 0
	for amount: int in zul.remove_empties(ceili(zul.empties_count() / 2.0) if asleep else count).values():
		stolen += amount
	zul.robbed = zul.robbed or (asleep and stolen > 0)
	cans += stolen
	return stolen


## Z pelnym wozkiem idzie prosto do sklepu, bo ma juz dosc puszek na sprzedaz.
func take_cart(cargo: Dictionary) -> void:
	cart = true
	_cart_scrap = cargo.scrap
	_cart_stolen = cargo.stolen
	_cart_gear = cargo.get("gear", {})
	for amount: int in cargo.empties.values():
		cans += amount


func _walk(delta: float) -> void:
	if cans >= BAG:
		_walker.go_to(SHOP_DOOR)
		_walker.step(delta, WALK_SPEED)
		if _walker.position.distance_to(SHOP_DOOR) < 1.5 or not _walker.is_moving():
			life.finale.rival_sold(cans)
			cans = 0
			_cart_scrap = {}
			_cart_stolen = {}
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


## Jedna z trzech najblizszych puszek, zeby nie chodzil zawsze tak samo. Do psa nie wchodzi.
func _pick_spot() -> int:
	var full: Array[int] = []
	for i in life.spots.size():
		if life.spots[i] != &"" and not GuardDog.in_yard(life.spot_nodes[i].global_position):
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
		if cart and zul.give_cart({ "empties": {}, "scrap": _cart_scrap, "stolen": _cart_stolen, "gear": _cart_gear }):
			cart = false
			_cart_scrap = {}
			_cart_stolen = {}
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
	return { "a": "rival", "c": cans, "s": state, "k": cart }


func movers() -> Dictionary:
	return { "rival": [_walker.position, _walker.yaw] } if _walker != null else {}


# --- U wszystkich -------------------------------------------------------------

func saved() -> Dictionary:
	return { "cans": cans, "cart": cart, "chance": cart_chance, "scrap": _cart_scrap, "stolen": _cart_stolen, "gear": _cart_gear }


func restore(data: Dictionary) -> void:
	cans = int(data.cans)
	cart = bool(data.cart)
	cart_chance = float(data.chance)
	_cart_scrap = data.scrap
	_cart_stolen = data.stolen
	_cart_gear = data.gear


func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"rival":
			cans = int(message.c)
			cart = bool(message.k)
			state = int(message.s) as State
			_npc.lying = state == State.KNOCKED
		"duel_start":
			duel = Duel.new(life.day, life.local_zul().sway())
		"duel_stop":
			duel = null


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "rival":
		_npc.move_to(pos, yaw)
