class_name Heist
extends LifeModule
## Skok we dwoch: jeden puka do drzwi i zagaduje wlasciciela, a drugi w tym czasie bierze zlom z posesji
## i wynosi kaloryfer przez okno z tylu. Zagadany wlasciciel nikogo nie goni, ale gdy rozmowa sie skonczy,
## rozglada sie, i kto jeszcze kreci sie przy domu z lupem, tego goni.
## Wiadomosci: prosby "knock" i "window" (dom "h"), stan "talk" (dom "h", gracz "o", 0 = koniec) i "window_empty".

const Data := preload("res://scripts/npc/npc_data.gd")

const TALK_SECONDS := 28.0
const TALK_DISTANCE := 4.0
const LINE_SECONDS := 6.0
## Po rozmowie wlasciciel nie otwiera przez tyle sekund.
const REST_SECONDS := 75.0
const LOOK_AROUND := 9.0
const DOOR := Vector3(0, 0, 5)
const WINDOW := Vector3(0, 1.1, -4.3)

## Dom -> kto zagaduje.
var talks := {}
## Domy, z ktorych dzis juz wyniesiono kaloryfer.
var emptied := {}

var _left := {}
var _line_in := {}
var _rest := {}
## Dom -> kto w trakcie rozmowy cos ukradl.
var _thieves := {}


func _house(index: int) -> Node3D:
	return life.scrap.house_node(index)


func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var player := life.world.local_player()
	if player == null:
		return found
	for house in life.scrap.lights.size():
		var node := _house(house)
		if node.global_position.distance_to(player.global_position) > 12.0:
			continue
		if not talks.has(house):
			found.append({ "type": "knock", "house": house, "point": node.global_transform * Vector3(0, 1.3, 4.05), "reach": Life.REACH, "size": 0.6 })
		elif talks[house] != Net.local_id() and not emptied.has(house):
			found.append({ "type": "window", "house": house, "point": node.global_transform * WINDOW, "reach": Life.TALK_REACH, "size": 0.9 })
	return found


func hint_for(target: Dictionary) -> String:
	return tr("Zapukaj i zagadaj właściciela") if target.type == "knock" else tr("Wynieś kaloryfer przez okno")


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "h": target.house })


# --- Gospodarz --------------------------------------------------------------------------

## Zagadany wlasciciel nie widzi zlodzieja (pyta o to Scrap).
func covers(house: int, thief: int) -> bool:
	if not talks.has(house) or talks[house] == thief:
		return false
	if not _thieves.has(house):
		_thieves[house] = {}
	_thieves[house][thief] = true
	return true


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	var house := int(message.get("h", -1))
	match String(message.a):
		"knock":
			if house < 0 or house >= life.scrap.lights.size() or not zul.can_act() or talks.has(house) or talks.values().has(peer):
				return true
			if player.global_position.distance_to(_house(house).global_transform * DOOR) > Life.HOST_REACH:
				return true
			if _rest.has(house) or life.scrap.is_chasing(house):
				life.tell(peer, { "a": "note", "t": "Nikt nie otwiera. Firanka się rusza, ale nikt nie otwiera." })
				return true
			_left[house] = TALK_SECONDS
			_line_in[house] = 0.0
			life.broadcast({ "a": "owner", "h": house, "p": _house(house).global_transform * DOOR })
			life.broadcast({ "a": "talk", "h": house, "o": peer })
		"window":
			if not talks.has(house) or talks[house] == peer or emptied.has(house) or not zul.can_act():
				return true
			if player.global_position.distance_to(_house(house).global_transform * WINDOW) > Life.HOST_REACH:
				return true
			if not zul.add_scrap(&"radiator", true):
				life.tell(peer, { "a": "note", "t": "Więcej nie uniesiesz. Zanieś to do skupu przy stodole." })
				return true
			covers(house, peer)
			life.residents.saw_crime(peer)
			life.broadcast({ "a": "window_empty", "h": house })
			life.tell(peer, { "a": "note", "t": "Masz kaloryfer! Teraz w długą, zanim się nagadają." })
			life.tell(talks[house], { "a": "note", "t": "Kaloryfer wyszedł oknem. Gadaj dalej, jakby nigdy nic!" })
		_:
			return false
	return true


func host_tick(delta: float) -> void:
	for house: int in _rest.keys():
		_rest[house] -= delta
		if _rest[house] <= 0.0:
			_rest.erase(house)
	for house: int in talks.keys():
		_left[house] -= delta
		_line_in[house] -= delta
		var talker: int = talks[house]
		var player := life.world.player_of(talker)
		var zul := life.zul_of(talker)
		if _left[house] <= 0.0 or player == null or zul == null or not zul.can_act() or player.global_position.distance_to(_house(house).global_transform * DOOR) > TALK_DISTANCE:
			_end(house)
		elif _line_in[house] <= 0.0:
			_line_in[house] = LINE_SECONDS
			_says(talker, "talk")


func _end(house: int) -> void:
	var talker: int = talks[house]
	life.broadcast({ "a": "talk", "h": house, "o": 0 })
	_rest[house] = REST_SECONDS
	_says(talker, "talk_end")
	for thief: int in _thieves.get(house, {}):
		var player := life.world.player_of(thief)
		var zul := life.zul_of(thief)
		if player != null and zul != null and not zul.stolen_scrap.is_empty() and player.global_position.distance_to(_house(house).global_position) < LOOK_AROUND:
			_thieves.erase(house)
			life.scrap.start_chase(house, thief, zul.stolen_scrap.keys()[0])
			return
	_thieves.erase(house)
	life.broadcast({ "a": "owner_gone", "h": house })


func _says(peer: int, topic: String) -> void:
	if life.zuls.has(peer):
		life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"owner"]["name"], "t": Data.PEOPLE[&"owner"]["lines"][topic].pick_random() })


## Wlasciciela rusza Scrap, tu jest tylko to, gdzie stoi w czasie rozmowy.
func movers() -> Dictionary:
	var found := {}
	for house: int in talks:
		var player := life.world.player_of(talks[house])
		var door := _house(house).global_transform * DOOR
		var yaw := atan2(player.global_position.x - door.x, player.global_position.z - door.z) if player != null else 0.0
		found["owner%d" % house] = [door, yaw]
	return found


# --- U wszystkich -----------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for house: int in talks:
		messages.append({ "a": "owner", "h": house, "p": _house(house).global_transform * DOOR })
		messages.append({ "a": "talk", "h": house, "o": talks[house] })
	for house: int in emptied:
		messages.append({ "a": "window_empty", "h": house })
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"talk":
			if int(message.o) == 0:
				talks.erase(int(message.h))
			else:
				talks[int(message.h)] = int(message.o)
		"window_empty":
			emptied[int(message.h)] = true
		"night":
			emptied.clear()
