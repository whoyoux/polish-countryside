extends "res://tests/game/living_test.gd"
## Ryby w stawie i mecz graczy na dwoch kopiach gry. Uruchamia go tools/check.sh.

const Village := preload("res://scripts/village/village.gd")
const East := preload("res://scripts/village/places_east.gd")
const SHORE := Village.POND + Vector3(-Village.POND_RADIUS - 0.4, 0.05, 0)


func judge() -> void:
	label = "luz"
	await _start_with_one()
	await _test_fishing()
	await _test_catch()
	await _test_goal_line()
	await _test_match()
	await _test_keeper()
	finish()


# --- Ryby ------------------------------------------------------------------------

func _test_fishing() -> void:
	var life := _life()
	var fishing := life.fishing
	check(not Fishing.by_water(Vector3.ZERO) and Fishing.by_water(SHORE), "lowi sie tylko nad woda")
	await do_stand(SHORE, Village.POND + Vector3.UP * 0.05)
	check(do_seen_hints().contains("Zarzuć wędkę"), "nad stawem da sie zarzucic")
	await do_tap("interact")
	check(fishing.lines.has(1), "splawik na wodzie")
	await wait(0.2)
	check(await ask("a", "lines") == 1, "gosc go widzi")
	fishing.lines[1].wait = 0.0
	await expect("bierze", func(): return fishing.lines[1].bite > 0.0, 1.0)
	check(do_seen_hints().contains("Zacinaj"), "i widac, ze trzeba zaciac")
	await expect("spoznialski lowi dalej", func(): return fishing.lines.has(1) and fishing.lines[1].bite <= 0.0 and fishing.lines[1].wait > 0.0, 3.0)
	await ask("a", "stand", [SHORE + Vector3(0.6, 0, 3.0), Village.POND])
	await ask("a", "ask_life", [{ "a": "fish_cast" }])
	await expect("gosc lowi obok", func(): return fishing.lines.has(a), 2.0)
	var longest := 0.0
	for i in 60:
		longest = maxf(longest, fishing._wait_for(1))
	check(longest <= Fishing.WAIT.y * Fishing.TOGETHER, "we dwoch bierze szybciej")
	await do_stand(FAR, FAR + Vector3.FORWARD)
	await expect("kto odejdzie, zwija wedke", func(): return not fishing.lines.has(1), 1.0)


func do_lines() -> int:
	return _life().fishing.lines.size()


func _test_catch() -> void:
	var life := _life()
	var fishing := life.fishing
	check(fishing.catch_for(0.01) == &"pike" and fishing.catch_for(0.3) == &"carp" and fishing.catch_for(0.6) == &"boot" and fishing.catch_for(0.9) == &"glass_bottle", "w stawie jest wszystko")
	var zul := _zul()
	zul.products = {}
	zul.empties = {}
	for what: StringName in [&"carp", &"pike", &"glass_bottle", &"boot"]:
		fishing._land(a, zul, what)
	check(Fishing.fish_count(zul) == 2 and zul.empties.get(&"glass_bottle", 0) == 1 and fishing.stock == Fishing.POND_FISH - 2, "ryby do kieszeni, flaszka do reklamowki")
	fishing.stock = 0
	check(fishing.catch_for(0.01) == &"boot", "wylowiony staw daje juz tylko kalosze")
	zul.money = 0
	life.send_zul(a)
	var at := _npc(&"halina").global_position
	await ask("a", "stand", [at + Vector3(0, 0.05, 1.6), at + Vector3.UP * 0.7])
	await wait(0.3)
	check((await ask("a", "seen_hints")).contains("Sprzedaj ryby"), "Halina kupuje ryby")
	await ask("a", "tap", ["interact"])
	await expect("i placi", func(): return zul.money == Fishing.PAY[&"carp"] + Fishing.PAY[&"pike"] and Fishing.fish_count(zul) == 0, 2.0)


# --- Mecz ------------------------------------------------------------------------

func _test_goal_line() -> void:
	var middle := Kickabout.center()
	var right := East.PITCH.end.x
	check(Kickabout.goal_between(Vector3(right - 1, 0.5, middle.z), Vector3(right + 1, 0.5, middle.z)) == 1, "przez linie w bramce to gol")
	check(Kickabout.goal_between(Vector3(right - 1, 0.5, middle.z + 3), Vector3(right + 1, 0.5, middle.z + 3)) == -1, "obok slupka nie")
	check(Kickabout.goal_between(Vector3(right - 1, 3, middle.z), Vector3(right + 1, 3, middle.z)) == -1, "nad poprzeczka nie")
	check(Kickabout.goal_between(Vector3(right + 1, 0.5, middle.z), Vector3(right - 1, 0.5, middle.z)) == -1, "a od tylu tym bardziej")


func _test_match() -> void:
	var life := _life()
	var game := life.kickabout
	life.day = 1
	var ball := game._ball
	check(ball.global_position.distance_to(Kickabout.center()) < 0.4, "pilka czeka na srodku")
	await do_stand(Kickabout.center() + Vector3(-1.0, 0, 0), Kickabout.center() + Vector3(5, 0, 0))
	await do_tap("kick")
	await expect("kopniecie zaczyna mecz", func(): return game.is_on() and game.keepers_on, 2.0)
	check((await ask("a", "game")) == [true, [0, 0], 2], "gosc widzi mecz i bramkarzy")
	# Bramkarz stoi przy lewym slupku, a pilka leci w prawy rog.
	game._keeper_z[1] = -1.6
	game._save_in = 5.0
	var right := East.PITCH.end.x
	life.world.items.host_place(ball, Vector3(right - 2.0, 0.6, Kickabout.center().z + 1.2))
	game._last = Vector3.INF
	life.world.items.host_push(ball, Vector3(12, 1, 0))
	await expect("gol!", func(): return game.score == ([0, 1] as Array[int]), 2.0)
	await expect("tablica go liczy", func(): return life.match_day._score.text.contains("0 : 1"), 0.5)
	await expect("pilka wraca na srodek", func(): return ball.global_position.distance_to(Kickabout.center()) < 0.5, 4.0)
	check((await ask("a", "game"))[1] == [0, 1], "gosc zna wynik")


func do_game() -> Array:
	var game := _life().kickabout
	return [game.on, Array(game.score), game._keepers.size()]


func _test_keeper() -> void:
	var life := _life()
	var game := life.kickabout
	game._keeper_z[1] = 0.0
	game._save_in = 0.0
	life.world.items.host_place(game._ball, Vector3(East.PITCH.end.x - 2.5, 0.5, Kickabout.center().z))
	life.world.items.host_push(game._ball, Vector3(8, 1, 0))
	await wait(1.0)
	check(game.score[1] == 1 and game._ball.global_position.x < East.PITCH.end.x, "strzal w bramkarza nie wchodzi")
	game.score[1] = Kickabout.GOALS_TO_WIN - 1
	game._goal(1)
	check(not game.on and game._keepers.is_empty(), "piaty gol konczy mecz")
	life.day = 4
	_at_hour(MatchDay.FROM_HOUR + 0.2)
	await wait(0.2)
	game.touched(game._ball, 1)
	check(not game.on, "gdy gra Orzel, boisko jest zajete")


func _at_hour(hour: float) -> void:
	_life().day_cycle.time = Train.seconds_at(hour)
