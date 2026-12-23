extends "res://tests/game/multi_test.gd"
## Ruch i przedmioty przez siec: gospodarz (ten proces) i dwoch gosci. Uruchamia go tools/check.sh.

const TABLE_SIDE := Vector3(0, 0.05, Field.TABLE.z + 1.2)


func judge() -> void:
	label = "siec"
	await start_with_two()
	await _test_movement()
	await _test_items()
	await _test_race()
	await _test_hit()
	finish()


func _test_movement() -> void:
	var a := peer_named("a")
	var before: Vector3 = main.world.player_of(a).global_position
	await ask("a", "walk", [0.0, 0.8])
	await wait(0.5)
	var real: Vector3 = (await ask("a", "state")).players[a][0]
	var seen_by_b: Vector3 = (await ask("b", "state")).players[a][0]
	var seen: Vector3 = main.world.player_of(a).global_position
	check(real.distance_to(before) > 2.0, "gosc przeszedl kawalek")
	check(real.distance_to(seen) < 0.05 and real.distance_to(seen_by_b) < 0.05, "i wszyscy widza go w tym samym miejscu")


func _test_items() -> void:
	var a := peer_named("a")
	await _same_items("na starcie", ["a", "b"])
	await ask("a", "stand", [TABLE_SIDE + Vector3(-1.3, 0, 0), _item(1).aim_center()])
	await ask("a", "tap", ["interact"])
	await expect("gosc podniosl skrzynke", func(): return _item(1).holder == a, 2.0)
	await ask("b", "request", [1])
	await wait(0.3)
	check(_item(1).holder == a, "drugi gosc nie wyrwie mu skrzynki z rak")
	var puppet: Player = main.world.player_of(a)
	check(_item(1).global_position.distance_to(puppet.global_position) < 1.2, "skrzynka jest w rekach postaci")

	await ask("a", "stand", [Vector3(0, 0.05, 7), Vector3(-6, 2.0, 3)])
	await ask("a", "tap", ["alt_use"])
	await expect("rzut goscia", func(): return _item(1).holder == 0, 2.0)
	await _same_items("po rzucie goscia", ["a", "b"])
	check(_item(1).owner_peer == a, "fizyke rzuconej skrzynki liczy rzucajacy")

	# Gospodarz tez podnosi i odstawia.
	await do_stand(TABLE_SIDE + Vector3(0.3, 0, 0), _item(3).aim_center())
	await do_tap("interact")
	await until(func(): return _item(3).holder == 1, 1.0)
	await do_stand(TABLE_SIDE, Vector3(0.0, Field.TABLE.y, Field.TABLE.z + 0.35))
	await do_tap("interact")
	check(_item(3).holder == 0 and _item(3).global_position.y > Field.TABLE.y, "gospodarz odstawil skrzynke na stol")
	await _same_items("po odstawieniu przez gospodarza", ["a", "b"])


## Kilku graczy prosi o ten sam przedmiot w tej samej chwili.
func _test_race() -> void:
	for round_number in 5:
		var id := 5 + round_number % 4
		for who: String in ["a", "b"]:
			_question.rpc_id(peer_named(who), 0, "request", [id])
		if round_number % 2 == 1:
			do_request(id)
		await wait(0.3)
		var holders := []
		for who: String in [_my_name(), "a", "b"]:
			holders.append((await ask(who, "state")).items[id][0])
		check(holders[0] != 0 and holders.count(holders[0]) == 3, "wyscig %d: jeden zwyciezca, ten sam u wszystkich %s" % [round_number + 1, holders])
		await ask(_name_of(holders[0]), "tap", ["interact"])
		await until(func(): return _item(id).holder == 0, 2.0)
	await _same_items("po wyscigach", ["a", "b"])


func _test_hit() -> void:
	var b := peer_named("b")
	await ask("b", "stand", [Vector3(3, 0.05, 6), Vector3(3, 1.5, 12)])
	await ask("a", "request", [5])
	await until(func(): return _item(5).holder == peer_named("a"), 2.0)
	await ask("a", "stand", [Vector3(3, 0.05, 11), Vector3(3, 1.2, 6)])
	var before := do_state()
	await ask("a", "tap", ["alt_use"])
	await wait(0.8)
	var counts := []
	for who: String in [_my_name(), "a", "b"]:
		counts.append((await ask(who, "state")).players[b][2] - before.players[b][2])
	check(counts == [1, 1, 1], "trafienie skrzynka widza wszyscy, raz %s" % str(counts))
	await _same_items("po trafieniu", ["a", "b"])
