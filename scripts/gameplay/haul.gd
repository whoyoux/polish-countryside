class_name Haul
extends LifeModule
## Podwozka: nieprzytomnego kumpla wklada sie do wozka albo na taczke (Barrow) i wiezie, dokad sie chce. Budzi sie tam, gdzie go
## wylozono, a nie w losowym rowie, a w melinie nie traci tez puszek i ma mniejszego kaca.
## Wiadomosci: prosby "haul" (gracz "o") i "haul_drop", stan "haul" (kto "v" jedzie u kogo "c", 0 = nikt).

const REACH := 3.0
## Pasazer spi, dopoki jedzie, ale nie dluzej niz tyle sekund.
const RIDE_SECONDS := 120.0
const HOLD_BLACKOUT := 3.0
const DEN_RELIEF := 25.0
const SEAT := Vector3(0, 0.75, 0)
const BARROW_SEAT := Vector3(0, 0.5, 0)

## Pasazer -> wozacy.
var rides := {}
var _left := {}
## Kogo wylozono i ma sie obudzic na miejscu, tylko u gospodarza.
var _dropped := {}


func rider_of(carrier: int) -> int:
	for victim: int in rides:
		if rides[victim] == carrier:
			return victim
	return 0


## Wozek albo taczka, ktora ten gracz trzyma.
func _has_wheels(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and (zul.cart or life.barrow.holder == peer)


func wheels_of(peer: int) -> Vector3:
	return life.cart.place_of(peer) if life.zul_of(peer).cart else life.barrow.place_of(peer)


func _ready() -> void:
	# Po graczu i Life, zeby pasazer nie zostawal w tyle.
	process_physics_priority = 12


func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var me := Net.local_id()
	if not _has_wheels(me):
		return found
	if rider_of(me) != 0:
		found.append({ "type": "haul_drop", "peer": 0, "point": wheels_of(me) + Vector3.UP * 0.8, "reach": REACH, "size": 0.9 })
		return found
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if not player.is_local and zul != null and zul.is_passed_out() and not rides.has(player.peer_id):
			# Nad celem kradziezy (Theft), ktory jest przy ziemi.
			found.append({ "type": "haul", "peer": player.peer_id, "point": player.global_position + Vector3.UP * 0.95, "reach": REACH + 0.5, "size": 0.45 })
	return found


func hint_for(target: Dictionary) -> String:
	if target.type == "haul_drop":
		return tr("Wyłóż kumpla z wózka") if life.local_zul().cart else tr("Wyładuj kumpla z taczki")
	return (tr("Wrzuć do wózka: %s") if life.local_zul().cart else tr("Załaduj na taczkę: %s")) % String(Net.players.get(target.peer, {}).get("name", ""))


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "o": target.peer })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"haul":
			var victim := int(message.get("o", 0))
			var friend := life.zul_of(victim)
			var body := life.world.player_of(victim)
			if victim == peer or friend == null or body == null or not friend.is_passed_out() or not _has_wheels(peer) or not zul.can_act():
				return true
			if rides.has(victim) or rider_of(peer) != 0 or not life.near(player, body):
				return true
			_left[victim] = RIDE_SECONDS
			life.broadcast({ "a": "haul", "v": victim, "c": peer })
			life.tell(peer, { "a": "note", "t": "Kumpel w wózku. Do meliny z nim, tam nic nie zginie." if zul.cart else "Kumpel na taczce. Do meliny z nim, zanim zobaczy was dzielnicowy!" })
		"haul_drop":
			var rider := rider_of(peer)
			if rider != 0:
				_drop(rider)
		_:
			return false
	return true


func _drop(victim: int) -> void:
	var carrier: int = rides[victim]
	life.broadcast({ "a": "haul", "v": victim, "c": 0 })
	var zul := life.zul_of(victim)
	if zul == null or not zul.is_passed_out():
		return
	_dropped[victim] = true
	if life.den.is_inside(life.world.player_of(carrier).global_position if life.world.player_of(carrier) != null else Vector3.INF):
		zul.robbed = true
		zul.hangover = maxf(zul.hangover - DEN_RELIEF, 0.0)
		life.zul_of(carrier).change_opinion(&"jadzia", 1)
		life.send_zul(carrier)
		life.tell(carrier, { "a": "note", "t": "Kumpel śpi bezpiecznie. Babcia Jadzia już o tym wie i jest dumna." })


## U gospodarza: wozacy sie przewrocil, wiec pasazer laduje na trawie obok.
func tip_out(victim: int) -> void:
	_drop(victim)
	life.tell(victim, { "a": "note", "t": "Kierowca nie utrzymał pionu. Wysiadasz." })


## Dla Life: true, gdy ten gracz ma sie obudzic tam, gdzie lezy.
func wakes_in_place(peer: int) -> bool:
	return _dropped.erase(peer) or rides.has(peer)


func host_tick(delta: float) -> void:
	for victim: int in rides.keys():
		var zul := life.zul_of(victim)
		var carrier := life.zul_of(rides[victim])
		_left[victim] = float(_left.get(victim, RIDE_SECONDS)) - delta
		if zul == null or not zul.is_passed_out() or life.world.player_of(victim) == null:
			life.broadcast({ "a": "haul", "v": victim, "c": 0 })
		elif carrier == null or not _has_wheels(rides[victim]) or not carrier.can_act() or life.world.player_of(rides[victim]) == null or _left[victim] <= 0.0:
			_drop(victim)
		else:
			zul.blackout_left = maxf(zul.blackout_left, HOLD_BLACKOUT)


# --- U wszystkich ----------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for victim: int in rides:
		messages.append({ "a": "haul", "v": victim, "c": rides[victim] })
	return messages


func apply(message: Dictionary) -> void:
	if String(message.a) != "haul":
		return
	var victim := int(message.v)
	var body := life.world.player_of(victim)
	var before := life.world.player_of(int(rides.get(victim, 0)))
	if body != null and before != null:
		before.remove_collision_exception_with(body)
		body.remove_collision_exception_with(before)
		if body.is_local:
			# Obok wozka, a nie w nim.
			body.teleport(before.global_position + Basis(Vector3.UP, before.yaw) * Vector3(0, 0.05, -1.4))
	if int(message.c) == 0:
		rides.erase(victim)
		return
	rides[victim] = int(message.c)
	var carrier := life.world.player_of(int(message.c))
	if body != null and carrier != null:
		carrier.add_collision_exception_with(body)
		body.add_collision_exception_with(carrier)


## Polozenie gracza liczy jego wlasna kopia gry, wiec pasazer sam siada w wozku.
func _physics_process(_delta: float) -> void:
	var player := life.world.local_player()
	if player == null or not rides.has(Net.local_id()):
		return
	player.velocity = Vector3.ZERO
	player.position = wheels_of(rides[Net.local_id()]) + (SEAT if life.zul_of(rides[Net.local_id()]).cart else BARROW_SEAT)
