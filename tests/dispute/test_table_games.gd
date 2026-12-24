extends SceneTree
## godot --headless --path . --script res://tests/dispute/test_table_games.gd

const Game := preload("res://scripts/dispute/table_game.gd")
const Dice := preload("res://scripts/dispute/dice.gd")
const Cards := preload("res://scripts/dispute/cards.gd")

var _failures := 0


func _init() -> void:
	_test_dice_choices()
	_test_dice_secrets()
	_test_dice_asleep()
	_test_points()
	_test_cards_play()
	_test_cards_accuse()
	_test_sleeve()
	_test_forfeit()
	_test_always_ends()
	print("table games: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


## Do konca biezacej fazy.
func _next(game: Game) -> void:
	game.tick(game.left + 0.01)


func _dice(first: Array, second: Array) -> Dice:
	var game := Dice.new(5)
	_next(game)
	game.dice = [first.duplicate(), second.duplicate()]
	return game


func _test_dice_choices() -> void:
	var game := _dice([1, 5, 5], [2, 2, 2])
	_check(game.phase == Game.Phase.CHOOSE and game.actions(0).size() == 3, "players choose after the roll")
	_check(game.act(0, Dice.WATCH) and not game.act(0, Dice.SWAP), "one choice each")
	game.act(1, Dice.WATCH)
	_check(game.dice == [[1, 5, 5], [2, 2, 2]], "watching keeps the dice")
	_next(game)
	_check(game.winner == 0 and game.caught == Game.NOBODY, "the higher sum wins")
	_next(game)
	_check(game.is_over, "and the game ends")
	game = _dice([1, 5, 5], [6, 6, 2])
	game.act(0, Dice.SWAP)
	game.act(1, Dice.REROLL)
	_check(game.dice[0] == [6, 5, 5], "a swapped die becomes a six")
	game.dice[1] = [1, 1, 1]
	_next(game)
	_check(game.winner == 0 and game.caught == Game.NOBODY, "nobody watched, so cheating pays")
	game = _dice([1, 5, 5], [1, 1, 1])
	game.act(0, Dice.SWAP)
	game.act(1, Dice.WATCH)
	_next(game)
	_check(game.winner == 1 and game.caught == 0, "someone watched, so the cheater loses")
	game = _dice([3, 3, 3], [4, 4, 1])
	game.act(0, Dice.WATCH)
	game.act(1, Dice.WATCH)
	_next(game)
	_check(game.winner == Game.NOBODY and not game.is_over, "a draw")
	_next(game)
	_check(game.phase == Game.Phase.DEAL and game.choices == ([&"", &""] as Array[StringName]), "means another roll")


func _test_dice_secrets() -> void:
	var game := _dice([1, 5, 5], [2, 2, 2])
	game.act(0, Dice.SWAP)
	_check(game.view(1)["h"] == [&"ready", &""] and game.view(-1)["h"] == [&"ready", &""], "the choice stays secret")
	_check(game.view(0)["h"] == [Dice.SWAP, &""], "but not from its owner")
	_check(game.view(1)["d"] == [[1, 5, 5], [2, 2, 2]], "the dice do not give it away")
	_check(game.actions(-1).is_empty(), "spectators cannot play")
	game.act(1, Dice.REROLL)
	_check(game.view(1)["h"][0] == Dice.SWAP, "everything is known in the end")


func _test_dice_asleep() -> void:
	var game := _dice([1, 5, 5], [2, 2, 2])
	game.act(0, Dice.SWAP)
	_next(game)
	_check(game.choices[1] == Dice.WATCH and game.phase == Game.Phase.REVEAL, "no choice means watching")


func _test_points() -> void:
	_check(Cards.points([0, 9]) == 21, "ace and ten")
	_check(Cards.points([10, 11, 12]) == 9, "jack, queen and king are 2, 3 and 4")
	_check(Cards.points([0, 13]) == 21, "two aces are a Persian twenty-one")
	_check(Cards.points([0, 13, 10]) == 24 and Cards.score([0, 13, 10]) == 0, "but only on their own")


func _cards(first: Array, second: Array) -> Cards:
	var game := Cards.new(5)
	_next(game)
	game.hands = [first.duplicate(), second.duplicate()]
	return game


func _test_cards_play() -> void:
	var game := Cards.new(5)
	_check((game.hands[0] + game.hands[1] + game._deck).size() == 52, "one deck")
	game = _cards([9, 8], [9, 5])
	_check(game.view(0)["d"] == [[9, 8], [-1, -1]] and game.view(-1)["d"] == [[-1, -1], [-1, -1]], "hands are hidden")
	game.act(0, Cards.STAND)
	_check(game.actions(0).is_empty() and game.view(1)["h"][0] == &"ready", "standing ends the turn")
	game._deck.append(9)
	game.act(1, Cards.HIT)
	_check(game.phase == Game.Phase.REVEAL, "26 is too much, so the cards are shown")
	_check(game.view(-1)["d"] == game.hands, "to everyone")
	_check(game.actions(0).is_empty() and game.actions(1) == ([Cards.ACCUSE, Cards.ACCEPT] as Array[StringName]), "only the loser may accuse")
	game.act(1, Cards.ACCEPT)
	_check(game.winner == 0, "the winner is known")
	game = _cards([9, 8], [22, 21])
	game.act(0, Cards.STAND)
	game.act(1, Cards.STAND)
	_check(game.actions(0).is_empty() and game.actions(1).is_empty(), "a draw is nobody's fault")
	_next(game)
	_next(game)
	_check(game.phase == Game.Phase.DEAL and not game.is_over, "so the cards are dealt again")


func _test_cards_accuse() -> void:
	var game := _cards([9, 1], [9, 5])
	game.act(0, Cards.SLEEVE)
	game.act(1, Cards.STAND)
	_check(not game.view(1).has("cheated"), "nobody says who cheated")
	game.act(1, Cards.ACCUSE)
	_check(game.winner == 1 and game.caught == 0, "a caught cheater loses")
	game = _cards([9, 8], [9, 5])
	game.act(0, Cards.STAND)
	game.act(1, Cards.STAND)
	game.act(1, Cards.ACCUSE)
	_check(game.winner == 0 and game.liar == 1, "a false accusation does not help")
	game = _cards([9, 8], [9, 5])
	game.can_accuse[1] = false
	game.act(0, Cards.STAND)
	game.act(1, Cards.STAND)
	_check(game.actions(1) == ([Cards.ACCEPT] as Array[StringName]), "and needs something to apologise with")


func _test_sleeve() -> void:
	for i in 200:
		var game := Cards.new(i + 1)
		_next(game)
		while Cards.points(game.hands[0]) < 12:
			game.hands[0].append(game._deck.pop_back())
		if Cards.points(game.hands[0]) > 21:
			continue
		var before := Cards.points(game.hands[0].slice(0, -1))
		game.act(0, Cards.SLEEVE)
		var after := Cards.points(game.hands[0])
		_check(after <= 21 and (after >= 19 or before < 8), "the sleeve helps: %d, then %d" % [before, after])


func _test_forfeit() -> void:
	for game: Game in [Dice.new(5), Cards.new(5)]:
		game.forfeit(0)
		_check(game.winner == 1 and game.walkover, "leaving loses")
		_next(game)
		_check(game.is_over, "and ends the game")


## Bez zadnych klikniec gra tez sie konczy.
func _test_always_ends() -> void:
	for i in 100:
		for game: Game in [Dice.new(i + 1), Cards.new(i + 1)]:
			var seconds := 0.0
			while not game.is_over and seconds < 600.0:
				game.tick(0.25)
				seconds += 0.25
			_check(game.is_over and game.winner != Game.NOBODY, "game %d ends by itself" % i)
