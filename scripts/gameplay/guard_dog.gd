class_name GuardDog
extends LifeModule
## Burek pilnuje ogrodzonego podworka (Village.DOG_YARD), na ktorym lezy najwiecej puszek. Kto wejdzie
## i nie skrada sie na kucaka, tego goni, ale tylko do plotu. Zlapany gubi czesc puszek na podworku.
## Kielbasa kupuje chwile spokoju (prosba "feed"). "dog" to wiadomosc dla wszystkich, co Burek wlasnie robi.

const Data := preload("res://scripts/npc/npc_data.gd")
const Village := preload("res://scripts/village/village.gd")

enum State { HOME, CHASE, RETURN }

## Szybszy od idacego gracza, wolniejszy od biegnacego.
const SPEED := 5.8
const RETURN_SPEED := 2.6
const NOTICE_DISTANCE := 11.0
const NOTICE_CROUCHED := 3.0
## Tyle czasu mija od zauwazenia do ataku.
const NOTICE_SECONDS := 0.6
const BITE_DISTANCE := 1.5
const LOSS := 5
const CALM_SECONDS := 8.0
const FED_SECONDS := 90.0
## Zanim ruszy z powrotem do budy: szczeka za uciekajacym, szarpie nogawke, je.
const BARK_SECONDS := 0.8
const BITE_SECONDS := 0.7
const EAT_SECONDS := 3.2
## Gdy tak dlugo nikt nie chodzi w poblizu, Burek zasypia. Skradajacy sie go nie budza.
const SLEEP_AFTER := 5.0
const WAKE_DISTANCE := 14.0
## Zajecia z nudow i ile trwaja.
const FIDGETS: Array[Array] = [[&"Scratch", 2.0], [&"Dig", 2.5]]

var state := State.HOME

var _npc: Npc
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _walker: Walker
var _prey := 0
var _noticed := 0.0
## Tyle sekund jeszcze nikogo nie goni.
var _calm := 0.0
## Tyle sekund jeszcze stoi zajety soba, zanim wroci do budy. Nikogo wtedy nie wypatruje.
var _pause := 0.0

# Nastroj widac u kazdego osobno i nic od niego nie zalezy.
var _quiet := 0.0
var _fidget_in := 3.0
## Najedzony spi nawet wtedy, gdy ktos obok zbiera puszki.
var _full := 0.0


func _ready() -> void:
	for npc: Node in life.in_village("npc"):
		if npc.npc_id == &"dog":
			_npc = npc
	_home = _npc.position
	_home_yaw = _npc.rotation.y


func npc_body() -> Npc:
	return _npc


static func in_yard(point: Vector3) -> bool:
	return Village.DOG_YARD.has_point(Vector2(point.x, point.z))


# --- Kielbasa ---------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	if life.local_zul().products.get(&"sausage", 0) == 0:
		return []
	return [{ "type": "feed", "point": _npc.global_position + Vector3.UP * 0.6, "reach": Life.TALK_REACH, "size": 0.6 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Daj Burkowi kiełbasę")


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "feed" })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "feed":
		return false
	if life.near(player, _npc) and zul.take_products({ &"sausage": 1 }):
		_calm = FED_SECONDS
		_go_home(EAT_SECONDS)
		_walker.face(player.global_position)
		_show("eat")
		life.tell(peer, { "a": "note", "t": "Burek je ci z ręki. Masz półtorej minuty spokoju." })
	return true


# --- Gospodarz ----------------------------------------------------------------------

func host_tick(delta: float) -> void:
	if _walker == null:
		_walker = Walker.new(life.nav, _home, _home_yaw)
	_calm = maxf(_calm - delta, 0.0)
	if state == State.CHASE:
		_chase(delta)
		return
	_pause -= delta
	if state == State.RETURN and _pause <= 0.0:
		_walker.go_to(_home)
		_walker.step(delta, RETURN_SPEED)
		if not _walker.is_moving():
			_walker.yaw = _home_yaw
			state = State.HOME
	var intruder := _intruder()
	if intruder != null and _noticed == 0.0:
		_walker.face(intruder.global_position)
		_show("bark")
	elif intruder == null and state == State.HOME:
		_walker.yaw = _home_yaw
	_noticed = _noticed + delta if intruder != null else 0.0
	if _noticed >= NOTICE_SECONDS:
		_prey = intruder.peer_id
		state = State.CHASE
		_walker.stop()
		_barks("chase")


## Najblizszy gracz na podworku, ktorego Burek slyszy.
func _intruder() -> Player:
	if _calm > 0.0 or _pause > 0.0:
		return null
	var best: Player = null
	var best_distance := INF
	for player: Player in life.world.players():
		var distance := player.global_position.distance_to(_walker.position)
		if _may_chase(player) and distance < (NOTICE_CROUCHED if player.crouching else NOTICE_DISTANCE) and distance < best_distance:
			best = player
			best_distance = distance
	return best


func _may_chase(player: Player) -> bool:
	var zul := life.zul_of(player.peer_id)
	return zul != null and zul.can_act() and in_yard(player.global_position)


func _chase(delta: float) -> void:
	var player := life.world.player_of(_prey)
	if player == null or not _may_chase(player):
		_barks("lost")
		_go_home(BARK_SECONDS)
		_show("bark")
		return
	_walker.go_to(player.global_position)
	_walker.step(delta, SPEED)
	if _walker.position.distance_to(player.global_position) < BITE_DISTANCE:
		_bite()


func _bite() -> void:
	var zul := life.zul_of(_prey)
	var lost := 0
	var dropped := zul.remove_empties(LOSS)
	for kind: StringName in dropped:
		for i: int in dropped[kind]:
			lost += 1
			_drop(kind)
	life.send_zul(_prey)
	life.tell(_prey, { "a": "bitten", "n": lost })
	_calm = CALM_SECONDS
	_go_home(BITE_SECONDS)
	_show("bite")


## Zgubiona puszka zostaje na podworku, wiec mozna po nia wrocic.
func _drop(kind: StringName) -> void:
	for i in life.spots.size():
		if life.spots[i] == &"" and in_yard(life.spot_nodes[i].global_position):
			life.broadcast({ "a": "spot", "i": i, "k": kind })
			return


func _go_home(after: float) -> void:
	_prey = 0
	_pause = after
	_noticed = 0.0
	state = State.RETURN
	_walker.stop()


func _barks(topic: String) -> void:
	if life.zuls.has(_prey):
		life.tell(_prey, { "a": "line", "w": _npc.display_name, "t": Data.PEOPLE[&"dog"]["lines"][topic].pick_random() })


func _show(what: String) -> void:
	life.broadcast({ "a": "dog", "m": what })


func movers() -> Dictionary:
	return { "dog": [_walker.position, _walker.yaw] } if _walker != null else {}


# --- U wszystkich ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_full -= delta
	_quiet = 0.0 if not _npc.is_idle() or (_full <= 0.0 and _hears_someone()) else _quiet + delta
	_npc.idle = &"Lie_Idle" if _quiet > SLEEP_AFTER else &"Idle"
	if _quiet > SLEEP_AFTER or not _npc.is_idle():
		return
	_fidget_in -= delta
	if _fidget_in <= 0.0:
		_fidget_in = randf_range(5.0, 11.0)
		var fidget: Array = FIDGETS.pick_random()
		_npc.act(fidget[0], fidget[1])


## Pokazuje szczekniecie. Falsz, gdy Burek spi, jest najedzony albo cos robi, wtedy nie ma tez dzwieku.
func bark() -> bool:
	if _full > 0.0 or _npc.idle == &"Lie_Idle" or _npc.is_acting():
		return false
	if _npc.is_idle():
		_npc.act(&"Bark", BARK_SECONDS)
	return true


func _hears_someone() -> bool:
	for player: Player in life.world.players():
		if player.crouch_amount < 0.5 and player.global_position.distance_to(_npc.global_position) < WAKE_DISTANCE:
			return true
	return false


func apply(message: Dictionary) -> void:
	if String(message.a) == "dog":
		match String(message.m):
			"bark":
				_npc.act(&"Bark", BARK_SECONDS)
			"bite":
				_npc.act(&"Bite", BITE_SECONDS)
			"eat":
				_npc.act(&"Eat", EAT_SECONDS)
				_full = FED_SECONDS
	elif String(message.a) == "bitten":
		var lost := int(message.n)
		life.subtitle.emit("", tr("Burek złapał cię za nogawkę! Zgubione puszki: %d") % lost if lost > 0 else "Burek złapał cię za nogawkę! Dobrze, że nic nie miałeś.")


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "dog":
		_npc.move_to(pos, yaw)
