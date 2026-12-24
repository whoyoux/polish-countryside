class_name Bells
extends LifeModule
## Zegar i dzwon na wiezy kosciola. Wskazowki trzech tarcz pokazuja godzine gry, a w poludnie i wieczorem
## dzwon dlugo bije i ploszy wroble. Kto pociagnie za sznur, budzi cala wies: tych, ktorym urwal sie film,
## wlascicieli domow i dzielnicowego, ktory przyjdzie zapytac, po co ten halas.
## Wiadomosci: prosba "ring", a wynik to "rung" (kto "o").

const Data := preload("res://scripts/npc/npc_data.gd")

const PEAL_HOURS: Array[int] = [12, 18]
const PEAL_STRIKES := 10
const ROPE_STRIKES := 7
## Po szarpnieciu dzwon musi sie wybujac.
const REST_SECONDS := 90.0
const LIGHT_SECONDS := 25.0
const SWING_SECONDS := 6.0
const SCARE_DISTANCE := 30.0
## Od srodka wiezy: na te strony patrza tarcze, w kolejnosci z modelu kosciola.
const FACES: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]

var _hour_hands: Array[Node3D] = []
var _minute_hands: Array[Node3D] = []
var _rope: Node3D
var _hour := -1
var _swing := 0.0
## Tylko u gospodarza.
var _rest := 0.0


func _ready() -> void:
	var church := life.village.get_node("Church")
	_rope = church.find_child("Rope*", true, false)
	for i in FACES.size():
		_hour_hands.append(church.find_child("HourHand%d*" % i, true, false))
		_minute_hands.append(church.find_child("MinuteHand%d*" % i, true, false))


func rope_point() -> Vector3:
	return _rope.global_position + Vector3.DOWN * 4.2


## Katy wskazowek od dwunastej w prawo: godzinowa i minutowa.
static func angles(hour: float) -> Vector2:
	return Vector2(fposmod(hour, 12.0) / 12.0, fposmod(hour, 1.0)) * TAU


func _process(delta: float) -> void:
	var hour := life.day_cycle.hour()
	var turned := angles(hour)
	for i in FACES.size():
		_hour_hands[i].basis = Basis(FACES[i], -turned.x)
		_minute_hands[i].basis = Basis(FACES[i], -turned.y)
	if int(hour) != _hour:
		if _hour == int(hour) - 1 and PEAL_HOURS.has(int(hour)):
			_peal(PEAL_STRIKES)
		_hour = int(hour)
	_swing = maxf(_swing - delta, 0.0)
	_rope.rotation.z = sin(_swing * 5.0) * 0.12 * _swing / SWING_SECONDS


func _peal(strikes: int) -> void:
	life.ambience.peal(strikes)
	life.wildlife.scare(rope_point(), SCARE_DISTANCE)


# --- Sznur ----------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	return [{ "type": "rope", "point": rope_point(), "reach": Life.REACH, "size": 0.4 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Pociągnij za sznur od dzwonu")


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "ring" })


func host_tick(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "ring":
		return false
	if not zul.can_act() or player.global_position.distance_to(rope_point()) > Life.HOST_REACH:
		return true
	if _rest > 0.0:
		life.tell(peer, { "a": "note", "t": "Dzwon jeszcze się buja. Daj mu dojść do siebie." })
		return true
	_rest = REST_SECONDS
	life.broadcast({ "a": "rung", "o": peer })
	for other: int in life.zuls:
		var sleeper := life.zul_of(other)
		if sleeper.is_passed_out():
			# Budzi sie sam w najblizszym kroku, ze wszystkim, co z tego wynika.
			sleeper.blackout_left = 0.001
	for house in life.scrap.lights.size():
		life.scrap.wake_up(house, LIGHT_SECONDS)
	zul.change_opinion(&"priest", -1)
	life.officer.tip_off(peer, rope_point())
	return true


func apply(message: Dictionary) -> void:
	if String(message.a) != "rung":
		return
	_swing = SWING_SECONDS
	_peal(ROPE_STRIKES)
	life.subtitle.emit(Data.PEOPLE[&"priest"]["name"], Data.PEOPLE[&"priest"]["lines"]["bell"].pick_random())
