extends "res://scripts/dispute/table_game.gd"
## Oczko: kto blizej 21, ale nie wyzej. As to 11, krol 4, dama 3, walet 2, a dwa asy na start to perskie
## oczko. Obaj dobieraja naraz i nie widza cudzych kart. Raz mozna podmienic ostatnia karte na taka
## z rekawa. Po odkryciu przegrywajacy moze sprawdzic zwyciezcy rekaw: oszust przegrywa, ale falszywe
## oskarzenie kosztuje przeprosiny.
## Karta to liczba 0-51: figura to reszta z dzielenia przez 13 (0 to as), a kolor to wynik.

const DEAL_SECONDS := 1.4
const CHOOSE_SECONDS := 25.0
const REVEAL_SECONDS := 9.0
const LIMIT := 21
const POINTS: Array[int] = [11, 2, 3, 4, 5, 6, 7, 8, 9, 10, 2, 3, 4]
## Cudza zakryta karta.
const HIDDEN := -1

const HIT := &"hit"
const STAND := &"stand"
const SLEEVE := &"sleeve"
const ACCUSE := &"accuse"
const ACCEPT := &"accept"

var hands := [[], []]
var standing: Array[bool] = [false, false]
var cheated: Array[bool] = [false, false]
## Czy ta strona ma czym zaplacic przeprosiny. Ustawia Dispute.
var can_accuse: Array[bool] = [true, true]

var _deck: Array = []


static func points(hand: Array) -> int:
	var sum: int = hand.reduce(func(total: int, card: int) -> int: return total + POINTS[card % 13], 0)
	return LIMIT if hand.size() == 2 and sum == 22 else sum


## Wynik do porownania: kto przesadzil, ma zero.
static func score(hand: Array) -> int:
	return points(hand) if points(hand) <= LIMIT else 0


func actions(side: int) -> Array[StringName]:
	var found: Array[StringName] = []
	if side == NOBODY:
		return found
	if phase == Phase.CHOOSE and not standing[side]:
		found.append_array([HIT, STAND, SLEEVE])
	elif phase == Phase.REVEAL and side == 1 - _leader():
		if can_accuse[side]:
			found.append(ACCUSE)
		found.append(ACCEPT)
	return found


func view(side: int) -> Dictionary:
	var shown := super(side)
	var known := phase == Phase.REVEAL or phase == Phase.RESULT
	shown["d"] = range(2).map(func(i: int) -> Array:
		return hands[i].duplicate() if known or i == side else hands[i].map(func(_card: int) -> int: return HIDDEN))
	shown["h"] = range(2).map(func(i: int) -> StringName: return &"ready" if standing[i] and phase == Phase.CHOOSE else &"")
	return shown


func _new_round() -> void:
	_deck = range(52)
	# Zwykle shuffle() nie korzysta z naszego ziarna.
	for i in range(51, 0, -1):
		var other := _random.randi_range(0, i)
		var card: int = _deck[i]
		_deck[i] = _deck[other]
		_deck[other] = card
	hands = [[_deck.pop_back(), _deck.pop_back()], [_deck.pop_back(), _deck.pop_back()]]
	standing = [false, false]
	cheated = [false, false]
	_enter(Phase.DEAL, DEAL_SECONDS)


func _do(side: int, action: StringName) -> void:
	match action:
		HIT:
			hands[side].append(_deck.pop_back())
			standing[side] = points(hands[side]) >= LIMIT
		STAND:
			standing[side] = true
		SLEEVE:
			hands[side][-1] = _from_sleeve(hands[side].slice(0, -1))
			cheated[side] = true
			standing[side] = true
		ACCUSE:
			if cheated[1 - side]:
				caught = 1 - side
				_finish(side)
			else:
				liar = side
				_finish(1 - side)
		ACCEPT:
			_finish(1 - side)
	if phase == Phase.CHOOSE and not false in standing:
		_enter(Phase.REVEAL, _reveal_seconds())


func _time_is_up() -> void:
	match phase:
		Phase.DEAL:
			_enter(Phase.CHOOSE, CHOOSE_SECONDS)
		Phase.CHOOSE:
			_enter(Phase.REVEAL, _reveal_seconds())
		Phase.REVEAL:
			_finish_by_points(score(hands[0]), score(hands[1]))


## Przy remisie nie ma kogo oskarzac, wiec wystarczy chwila na obejrzenie kart.
func _reveal_seconds() -> float:
	return 2.5 if _leader() == NOBODY else REVEAL_SECONDS


func _leader() -> int:
	var first := score(hands[0])
	var second := score(hands[1])
	return NOBODY if first == second else (0 if first > second else 1)


## Karta, z ktora reka ma od 19 do 21, zeby nie bylo to zbyt podejrzane. Gdy sie nie da, jak najwiecej.
## Kolor jest losowy, wiec na stole moga lezec dwie takie same karty. Po tym poznac oszusta.
func _from_sleeve(rest: Array) -> int:
	var good: Array[int] = []
	var best := 10
	for rank in 13:
		var total := points(rest + [rank])
		if total <= LIMIT and total >= 19:
			good.append(rank)
		if total <= LIMIT and total > points(rest + [best]):
			best = rank
	var rank: int = good[_random.randi_range(0, good.size() - 1)] if not good.is_empty() else best
	return rank + 13 * _random.randi_range(0, 3)
