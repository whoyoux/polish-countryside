extends "res://tests/game/multi_test.gd"
## Dolaczanie w trakcie gry, komplet graczy, powrot, zerwane polaczenie i wyjscie gospodarza.
## Uruchamia go tools/check.sh.


func judge() -> void:
	label = "gracze"
	await start_with_two()
	await _test_joining()
	await _test_leaving()
	finish()


## Dolaczenie w trakcie gry, komplet graczy i powrot na swoje miejsce.
func _test_joining() -> void:
	var a := peer_named("a")
	var items: Items = main.world.items
	# Rzeczy, o ktorych nowy gracz musi sie dowiedziec: usuniety, dodany i trzymany przedmiot.
	items.host_remove(_item(8))
	var added := items.host_spawn("crate", Transform3D(Basis.IDENTITY, Vector3(-3, 1.0, 9)))
	await ask("a", "request", [2])
	await until(func(): return _item(2).holder == a, 2.0)
	launch("late")
	await expect("trzeci gosc dolacza w trakcie gry", func(): return peer_named("late") != 0, 15.0)
	check(await ask("late", "ready") == true, "i wchodzi od razu do swiata")
	check(_item(8) == null and added.global_position.y < 0.3, "gospodarz usunal jeden przedmiot i dodal drugi")
	await _same_items("po dolaczeniu w trakcie", ["a", "b", "late"])
	check((await ask("late", "state")).players.size() == 4, "widzi wszystkich czterech graczy")

	launch("extra")
	await expect("piaty gracz dostaje komunikat, ze gra jest pelna", func(): return ended_with("extra") == "Gra jest pełna.", 15.0)
	check(Net.players.size() == 4, "a w grze dalej jest czterech")

	# Gosc trzymajacy skrzynke wychodzi i wraca.
	var slot: int = Net.players[a].slot
	await ask("a", "rejoin")
	await expect("po wyjsciu goscia skrzynka zostaje", func(): return peer_named("a") == 0 and _item(2) != null and _item(2).holder == 0, 5.0)
	check(main.world.player_of(a) == null, "postac znika")
	await expect("gosc wraca", func(): return peer_named("a") != 0, 10.0)
	check(int(Net.players[peer_named("a")].slot) == slot, "na swoje stare miejsce")
	await ask("a", "ready")
	await _same_items("po powrocie goscia", ["a", "b", "late"])


func _test_leaving() -> void:
	# Zabity proces: gospodarz sam musi zauwazyc, ze gracza nie ma.
	var b := peer_named("b")
	await ask("b", "request", [6])
	await until(func(): return _item(6).holder == b, 2.0)
	kill("b")
	await expect("zerwane polaczenie goscia jest wykryte", func(): return not Net.players.has(b), 12.0)
	check(_item(6).holder == 0, "a jego skrzynka zostaje w grze")
	await _same_items("po zerwaniu polaczenia", ["a", "late"])
	DirAccess.remove_absolute(_result_path("a"))
	Net.leave()
	for who: String in ["a", "late"]:
		await expect("%s wie, ze gospodarz zakonczyl gre" % who, func(): return ended_with(who) == NetSession.HOST_QUIT, 5.0)
	await expect("gospodarz wraca do menu", func(): return main.world == null and main.menu.visible, 2.0)
