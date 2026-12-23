extends RefCounted
## Pojedynek na wyczucie: znacznik biega po pasku, a klikniecie w zielonym polu to celny cios.
## Pudlo albo zwlekanie oznacza cios od przeciwnika. Wygrywa, kto pierwszy trafi WIN_HITS razy.

const WIN_HITS := 3
const ZONE := 0.22
const SPEED := 0.85
## Tyle sekund na jeden cios.
const ROUND_SECONDS := 3.0
## Po ciosie chwila na zlapanie oddechu: klikniecia wtedy nic nie robia.
const PAUSE_SECONDS := 0.45

## Znacznik i srodek zielonego pola, 0-1.
var marker := 0.0
var zone := 0.5
var my_hits := 0
var his_hits := 0
## Ostatni cios: 1 moj, -1 jego, 0 jeszcze zaden.
var last := 0

var _speed := SPEED
var _phase := 0.0
var _round_left := ROUND_SECONDS
var _pause_left := 0.0


## `sway` (0-1) to upojenie: pijanemu znacznik biega szybciej. Z kazdym dniem tez.
func _init(day := 1, sway := 0.0) -> void:
	_speed = SPEED * (1.0 + 0.06 * minf(day - 1, 10.0)) * (1.0 + 0.7 * sway)
	_new_round()


func is_over() -> bool:
	return my_hits >= WIN_HITS or his_hits >= WIN_HITS


func is_won() -> bool:
	return my_hits >= WIN_HITS


func in_zone() -> bool:
	return absf(marker - zone) <= ZONE / 2.0


func tick(delta: float) -> void:
	if is_over():
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	_phase += delta * _speed
	marker = pingpong(_phase, 1.0)
	_round_left -= delta
	if _round_left <= 0.0:
		_score(false)


func press() -> void:
	if not is_over() and _pause_left <= 0.0:
		_score(in_zone())


func _score(hit: bool) -> void:
	if hit:
		my_hits += 1
	else:
		his_hits += 1
	last = 1 if hit else -1
	_pause_left = PAUSE_SECONDS
	_new_round()


func _new_round() -> void:
	zone = randf_range(0.2, 0.8)
	_round_left = ROUND_SECONDS
