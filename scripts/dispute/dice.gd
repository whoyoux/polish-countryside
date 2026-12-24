extends "res://scripts/dispute/table_game.gd"
## Kosci: kazdy rzuca trzema, wygrywa wyzsza suma. Po rzucie obaj w tajemnicy wybieraja jedno:
## uczciwie rzucic od nowa, podmienic najslabsza kosc na szostke albo zostawic swoje i patrzec na rece.
## Kto podmieni kosc, gdy drugi patrzy, ten przegrywa.

const DICE := 3
const ROLL_SECONDS := 1.6
const CHOOSE_SECONDS := 12.0
const REVEAL_SECONDS := 2.6

const REROLL := &"reroll"
const SWAP := &"swap"
const WATCH := &"watch"
const CHOICES: Array[StringName] = [REROLL, SWAP, WATCH]

var dice := [[], []]
## Wybor kazdej strony albo &"".
var choices: Array[StringName] = [&"", &""]


static func points(roll: Array) -> int:
	return roll.reduce(func(sum: int, value: int) -> int: return sum + value, 0)


func actions(side: int) -> Array[StringName]:
	return CHOICES if phase == Phase.CHOOSE and side != NOBODY and choices[side] == &"" else ([] as Array[StringName])


func view(side: int) -> Dictionary:
	var shown := super(side)
	shown["d"] = dice.duplicate(true)
	# Przed odkryciem widac tylko, ze ktos juz wybral.
	var known := phase == Phase.REVEAL or phase == Phase.RESULT
	shown["h"] = range(2).map(func(i: int) -> StringName:
		return choices[i] if known or i == side or choices[i] == &"" else &"ready")
	return shown


func _new_round() -> void:
	dice = [_roll(), _roll()]
	choices = [&"", &""]
	_enter(Phase.DEAL, ROLL_SECONDS)


func _roll() -> Array:
	return range(DICE).map(func(_i: int) -> int: return _random.randi_range(1, 6))


func _do(side: int, action: StringName) -> void:
	choices[side] = action
	if not &"" in choices:
		_reveal()


func _time_is_up() -> void:
	match phase:
		Phase.DEAL:
			_enter(Phase.CHOOSE, CHOOSE_SECONDS)
		Phase.CHOOSE:
			# Kto zaspal, ten po prostu patrzy.
			for side in 2:
				if choices[side] == &"":
					choices[side] = WATCH
			_reveal()
		Phase.REVEAL:
			for side in 2:
				if choices[side] == SWAP and choices[1 - side] == WATCH:
					caught = side
					_finish(1 - side)
					return
			_finish_by_points(points(dice[0]), points(dice[1]))


func _reveal() -> void:
	for side in 2:
		match choices[side]:
			REROLL:
				dice[side] = _roll()
			SWAP:
				dice[side][dice[side].find(dice[side].min())] = 6
	_enter(Phase.REVEAL, REVEAL_SECONDS)
