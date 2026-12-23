class_name Station
extends LifeModule
## Komisariat: pouczenia i izba wytrzezwien. Trzecie pouczenie jednego dnia zamyka gracza na 5 minut
## w celi, w ktorej nic nie moze robic. Kumpel moze go wykupic przy biurku.
## Dzielnicowy korzysta u gospodarza z dwoch funkcji: warn(gracz, powod) i lock_up(gracz).
## Wiadomosci: prosba "bail" (wykup gracza "o"), reszta idzie w stanie gracza (ZulState).

const Data := preload("res://scripts/npc/npc_data.gd")

const LINES := {
	&"zigzag": [
		"Pan idzie czy pan haftuje? Pouczam: chodnik jest prosty.",
		"Slalom bez nart i bez śniegu. Zapisuję pouczenie.",
		"Zygzak na prostej drodze. Pouczam, póki pana łapię wzrokiem.",
	],
	&"drinking": [
		"To w puszce to pewnie lemoniada? Pouczam lemoniadę i pana.",
		"Pod chmurką się nie pije. Nawet jak nie ma chmur.",
	],
	&"arrest": [
		"Trzecie pouczenie, komplet! Nagroda: pięć minut na pryczy.",
		"Dość tego pouczania. Pakuj się, izba stygnie.",
	],
	&"free": [
		"Wolny. Proszę nas ocenić, pięć gwiazdek mile widziane.",
		"Do widzenia. Znaczy, oby nie.",
	],
}
const CHECK_SECONDS := 0.5
const CELL_RADIUS := 3.2

var _cell: Node3D
var _desk: Node3D
var _exit: Node3D
var _check_in := 0.0
## Kto siedzi w celi, tylko u gospodarza.
var _inside := {}


func _ready() -> void:
	_cell = life.in_village("station_cell")[0]
	_desk = life.in_village("station_desk")[0]
	_exit = life.in_village("station_exit")[0]


# --- Dla dzielnicowego, u gospodarza --------------------------------------------

## Pouczenie z powodem z LINES (&"zigzag" albo &"drinking"). Zwraca true, gdy to bylo trzecie
## i gracz wlasnie trafil do izby.
func warn(peer: int, reason := &"zigzag") -> bool:
	var zul := life.zul_of(peer)
	if zul == null or not zul.can_act() or life.is_busy(peer):
		return false
	if zul.warn():
		_put_in(peer)
		return true
	life.send_zul(peer)
	_says(peer, reason)
	return false


## Od razu do izby, bez pouczen.
func lock_up(peer: int) -> void:
	var zul := life.zul_of(peer)
	if zul != null and not zul.is_out():
		zul.lock_up()
		_put_in(peer)


func _put_in(peer: int) -> void:
	_inside[peer] = true
	life.send_zul(peer)
	life.tell(peer, { "a": "move", "p": _place_in_cell(peer) })
	_says(peer, &"arrest")


## Kazdy ma w celi swoje miejsce, zeby nie stali w sobie.
func _place_in_cell(peer: int) -> Vector3:
	var place := _inside.keys().find(peer) % 4
	return _cell.global_transform * Vector3((place % 2) * 0.9 - 0.4, 0.05, floorf(place / 2.0) * 0.9 - 0.4)


func _says(peer: int, topic: StringName) -> void:
	life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"officer"]["name"], "t": LINES[topic].pick_random() })


func host_tick(delta: float) -> void:
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = CHECK_SECONDS
	for peer: int in life.zuls:
		var player := life.world.player_of(peer)
		if player == null:
			continue
		if life.zul_of(peer).is_jailed():
			_inside[peer] = true
			# Takze ten, kto wyszedl z gry i wrocil, zeby ominac odsiadke.
			if player.global_position.distance_to(_cell.global_position) > CELL_RADIUS:
				life.tell(peer, { "a": "move", "p": _place_in_cell(peer) })
		elif _inside.has(peer):
			_inside.erase(peer)
			life.send_zul(peer)
			life.tell(peer, { "a": "move", "p": _exit.global_position + Vector3.UP * 0.05 })
			_says(peer, &"free")
	for peer: int in _inside.keys():
		if not life.zuls.has(peer):
			_inside.erase(peer)


# --- Wykupienie kumpla ------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if not player.is_local and zul != null and zul.is_jailed():
			return [{ "type": "bail", "peer": player.peer_id, "point": _desk.global_transform * Vector3(0, 0.9, -0.8), "reach": Life.TALK_REACH, "size": 0.7 }]
	return []


func hint_for(target: Dictionary) -> String:
	return tr("Wykup z izby: %s (%s)") % [Net.players.get(target.peer, {}).get("name", ""), Catalog.format_money(DayRules.bail(life.day))]


func use_target(target: Dictionary) -> void:
	life.request({ "a": "bail", "o": target.peer })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "bail":
		return false
	var friend := life.zul_of(int(message.get("o", 0)))
	var price := DayRules.bail(life.day)
	if friend == null or friend == zul or not friend.is_jailed() or not zul.can_act() or not life.near(player, _desk):
		return true
	if zul.money < price:
		life.tell(peer, { "a": "note", "t": "Nie stać cię na kaucję. Kumpel posiedzi." })
		return true
	zul.add_money(-price)
	friend.jail_left = 0.0
	life.tell(peer, { "a": "note", "t": "Kaucja wpłacona. Kumpel jest ci winien piwo." })
	return true
