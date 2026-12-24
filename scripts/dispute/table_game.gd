extends RefCounted
## Wspolna czesc gier o puszki: fazy, czas i wynik. Same zasady, bez scen i sieci. Liczy tylko gospodarz,
## a gracze dostaja view(), w ktorym nie ma cudzych sekretow. Strony to 0 i 1.

enum Phase { DEAL, CHOOSE, REVEAL, RESULT }

const NOBODY := -1
const RESULT_SECONDS := 4.0

var phase := Phase.DEAL
## Ile sekund zostalo do konca fazy.
var left := 0.0
## Rosnie z kazda zmiana, zeby bylo wiadomo, kiedy wyslac nowy widok.
var version := 0
## Znany dopiero w fazie RESULT. NOBODY to remis i nowa runda.
var winner := NOBODY
## Kto dal sie zlapac na oszukiwaniu i kto rzucil falszywe oskarzenie.
var caught := NOBODY
var liar := NOBODY
## Ktos wyszedl albo padl, wiec wygrala druga strona.
var walkover := false
var is_over := false

var _random := RandomNumberGenerator.new()


func _init(game_seed := 0) -> void:
	if game_seed != 0:
		_random.seed = game_seed
	else:
		_random.randomize()
	_new_round()


func tick(delta: float) -> void:
	left -= delta
	if left > 0.0 or is_over:
		return
	if phase != Phase.RESULT:
		_time_is_up()
	elif winner == NOBODY:
		_new_round()
	else:
		is_over = true


## Zwraca false, gdy ta strona nie moze teraz tego zrobic.
func act(side: int, action: StringName) -> bool:
	if not action in actions(side):
		return false
	_do(side, action)
	version += 1
	return true


## Co ta strona moze teraz zrobic, w kolejnosci klawiszy.
func actions(_side: int) -> Array[StringName]:
	return []


## Co widzi ta strona. NOBODY to widz.
func view(side: int) -> Dictionary:
	return { "p": phase, "l": left, "w": winner, "c": caught, "f": liar, "o": walkover, "x": actions(side) }


func forfeit(side: int) -> void:
	walkover = true
	_finish(1 - side)


func _enter(new_phase: Phase, seconds: float) -> void:
	phase = new_phase
	left = seconds
	version += 1


func _finish(side: int) -> void:
	winner = side
	_enter(Phase.RESULT, RESULT_SECONDS)


func _finish_by_points(first: int, second: int) -> void:
	_finish(NOBODY if first == second else (0 if first > second else 1))


func _new_round() -> void:
	pass


func _do(_side: int, _action: StringName) -> void:
	pass


func _time_is_up() -> void:
	pass
