extends "res://tests/game/multi_test.gd"
## Fuchy od mieszkancow przez siec: branie, wspolny postep, kura, zakupy, wyplata i dolaczanie w trakcie.
## Uruchamia go tools/check.sh.

const Data := preload("res://scripts/quests/quest_data.gd")
const QuestLog := preload("res://scripts/quests/quest_log.gd")


func judge() -> void:
	label = "fuchy"
	await start_with_two()
	await _test_wood()
	await _test_posters()
	_test_hen_walls()
	await _test_hen()
	await _test_groceries()
	await _test_joining()
	await _test_rest()
	finish()


func _quests() -> Quests:
	return main.world.life.quests


func _stage(id: StringName) -> QuestLog.Stage:
	return _quests().book.stage_of(id)


## Miejsce przed zleceniodawca i punkt, na ktory trzeba patrzec.
func _front_of(id: StringName) -> Array:
	var npc: Node3D = _quests()._npcs[Data.QUESTS[id]["giver"]]
	return [npc.global_position + npc.global_basis.z * 1.8 + Vector3.UP * 0.05, npc.global_position + Vector3.UP * 1.3]


func _talk(who: String, id: StringName) -> void:
	await ask(who, "stand", _front_of(id))
	await ask(who, "tap", ["use"])


func _same_quests(what: String, others: Array) -> void:
	await wait(0.4)
	for who: String in others:
		check(await ask(who, "quests") == do_quests(), "%s: %s widzi ten sam postep" % [what, who])


func _test_wood() -> void:
	var a := peer_named("a")
	await ask("b", "ask_quests", [{ "a": "q_ask", "q": &"wood" }])
	await wait(0.3)
	check(_stage(&"wood") == QuestLog.Stage.FREE, "z daleka nie da sie wziac fuchy")
	await ask("a", "stand", _front_of(&"wood"))
	check(String(await ask("a", "hints")).contains("Weź fuchę"), "przy zleceniodawcy jest podpowiedz")
	await ask("a", "tap", ["interact"])
	await wait(0.2)
	check(_stage(&"wood") == QuestLog.Stage.FREE, "zwykla pogawedka nie bierze fuchy")
	await ask("a", "tap", ["use"])
	await expect("gosc bierze rabanie drewna", func(): return _stage(&"wood") == QuestLog.Stage.ACTIVE, 2.0)
	await _same_quests("po wzieciu", ["a", "b"])

	# Rabia we dwoch: jeden klawiszem, drugi samymi prosbami, szybciej niz wolno.
	for peer: int in main.world.life.zuls:
		main.world.life.zul_of(peer).promile = 0.4
	var block := Data.WOOD_BLOCK
	await ask("a", "stand", [block + Vector3(0, 0.05, -1.5), block + Vector3.UP * 0.6])
	await ask("b", "stand", [block + Vector3(-1.5, 0.05, 0), block + Vector3.UP * 0.6])
	await ask("a", "tap", ["interact"])
	await expect("uderzenie klawiszem sie liczy", func(): return _quests().book.progress_of(&"wood") == 1, 2.0)
	for i in 5:
		await ask("b", "ask_quests", [{ "a": "q_step", "q": &"wood" }])
	await wait(0.2)
	check(_quests().book.progress_of(&"wood") == 2, "siekiera nie macha szybciej, niz sie da")
	await until(func():
		for peer: int in [a, peer_named("b")]:
			main.world.life._handle_request(peer, { "a": "q_step", "q": &"wood" })
		return _stage(&"wood") == QuestLog.Stage.READY, 8.0)
	check(_stage(&"wood") == QuestLog.Stage.READY, "po 10 klockach robota jest zrobiona")
	await _same_quests("po rabaniu", ["a", "b"])
	await _talk("b", &"wood")
	var b_zul: RefCounted = main.world.life.zul_of(peer_named("b"))
	await expect("zaplate dostaje ten, kto po nia przyszedl", func(): return b_zul.products.get(&"vodka_small", 0) == 1, 2.0)
	check(main.world.life.zul_of(a).products.is_empty(), "i tylko on")
	await _talk("a", &"wood")
	await wait(0.3)
	check(_stage(&"wood") == QuestLog.Stage.RESTING and main.world.life.zul_of(a).products.is_empty(), "drugi raz nie placa")


func _test_posters() -> void:
	await _talk("b", &"posters")
	await expect("drugi gosc bierze plakaty", func(): return _stage(&"posters") == QuestLog.Stage.ACTIVE, 2.0)
	await ask("b", "ask_quests", [{ "a": "q_step", "q": &"posters", "i": 2 }])
	await ask("b", "ask_quests", [{ "a": "q_step", "q": &"posters", "i": 99 }])
	await wait(0.3)
	check(_quests().book.progress_of(&"posters") == 0, "z daleka nie da sie powiesic plakatu")
	# Kazdy wiesza po trochu, klawiszem, stojac przed sciana.
	var order := ["a", "b", _my_name(), "a"]
	for i in Data.POSTERS.size():
		var poster: Array = Data.POSTERS[i]
		var front := Vector3(poster[0].x, 0.05, poster[0].z) + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(poster[1])) * 1.5
		await ask(order[i], "stand", [front, poster[0]])
		await ask(order[i], "tap", ["interact"])
		await expect("wisi plakat: %s" % poster[2], func(): return _quests().book.is_step_done(&"posters", i), 2.0)
	await _same_quests("po plakatach", ["a", "b"])
	await do_stand(_front_of(&"posters")[0], _front_of(&"posters")[1])
	await do_tap("use")
	check(main.world.life.local_zul().money == Data.QUESTS[&"posters"]["money"], "gospodarz odbiera zaplate od soltysa")


## Pol minuty ucieczki z kazdej kryjowki, policzone od razu: kura nie wchodzi w sciany i nie ucieka ze wsi.
func _test_hen_walls() -> void:
	var hen := _quests().hen
	var chaser := me()
	var back := chaser.global_position
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = Hen.BODY_RADIUS * 0.8
	query.shape = shape
	query.collision_mask = Item.LAYER_WORLD
	for place: Array in Data.HEN_PLACES:
		hen.place_at(place[0])
		var run := 0.0
		var stuck := 0
		for i in 1800:
			# Goni ja ktos, kto co kilka sekund odpuszcza.
			var to := hen.spot - chaser.global_position
			chaser.global_position = hen.spot + Vector3(3, 0, 2) if to.length() > 12.0 else chaser.global_position + to.limit_length(4.5 / 60.0)
			var before := hen.spot
			hen.think(1.0 / 60.0, [chaser])
			run += hen.spot.distance_to(before)
			query.transform.origin = hen.spot + Vector3.UP * (Hen.BODY_RADIUS + 0.08)
			if not hen.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				stuck += 1
		check(stuck == 0 and maxf(absf(hen.spot.x), absf(hen.spot.z)) < 63.0, "kura %s nie wchodzi w sciany (%d)" % [place[1], stuck])
		check(run > 40.0, "i naprawde biega (%.0f m)" % run)
	chaser.teleport(back)


func _test_hen() -> void:
	var a := peer_named("a")
	var hen := _quests().hen
	check(not hen.visible, "przed fucha kury nie ma")
	await _talk("a", &"hen")
	await expect("gosc bierze szukanie kury", func(): return _stage(&"hen") == QuestLog.Stage.ACTIVE and hen.visible, 2.0)
	# Otwarta laka, zeby kura miala dokad uciekac.
	hen.place_at(Vector3(-20, 0, 34))
	await ask("a", "ask_quests", [{ "a": "q_catch" }])
	await wait(0.3)
	check(_quests().hen_holder == 0, "z daleka nie da sie jej zlapac")
	var before := hen.spot
	await ask("a", "stand", [before + Vector3(2.8, 0.05, 0), before])
	await wait(1.0)
	check(hen.spot.distance_to(before) > 2.0, "ucieka przed stojacym graczem")
	check((await ask("a", "hen_spot") as Vector3).distance_to(hen.spot) < 1.0, "gosc widzi ja w tym samym miejscu")
	# Na kucaka da sie podejsc.
	await ask("a", "crouch", [true])
	await ask("a", "stand", [Vector3(-20, 0.05, 30), Vector3(-20, 0.3, 34)])
	hen.place_at(Vector3(-20, 0, 34))
	hen._stroll = Vector3.ZERO
	hen._mood_left = 30.0
	before = hen.spot
	await wait(0.4)
	await ask("a", "stand", [before + Vector3(1.8, 0.05, 0), before + Vector3.UP * 0.3])
	await wait(0.3)
	check(hen.spot.distance_to(before) < 0.1, "na kucaka da sie podejsc")
	await ask("a", "tap", ["interact"])
	await expect("i zlapac kure", func(): return _quests().hen_holder == a, 2.0)
	await ask("a", "crouch", [false])
	await wait(0.4)
	check(hen.global_position.distance_to(main.world.player_of(a).global_position) < 1.5, "kura jest w rekach")
	check(int(await ask("b", "hen_holder")) == a, "drugi gosc tez to widzi")
	await ask("a", "tap", ["alt_use"])
	await expect("da sie ja puscic", func(): return _quests().hen_holder == 0, 2.0)
	# Znowu zlapana, ale niosacemu urywa sie film.
	main.world.life._handle_request(a, { "a": "q_catch" })
	check(_quests().hen_holder == a, "da sie ja zlapac od nowa")
	main.world.life.zul_of(a).blackout_left = 1.0
	await expect("nieprzytomny gubi kure", func(): return _quests().hen_holder == 0, 2.0)
	await expect("gosc sie budzi", func(): return main.world.life.zul_of(a).can_act(), 3.0)
	await wait(0.5)
	hen.place_at(main.world.player_of(a).global_position)
	main.world.life._handle_request(a, { "a": "q_catch" })
	var money: int = main.world.life.zul_of(a).money
	await _talk("a", &"hen")
	await expect("pani Halina placi za kure", func(): return main.world.life.zul_of(a).money == money + int(Data.QUESTS[&"hen"]["money"]), 2.0)
	await wait(0.4)
	check(_quests().hen_holder == 0 and hen.visible and hen.global_position.distance_to(_front_of(&"hen")[0]) < 3.0, "a kura siedzi u niej")
	check((await ask("b", "hen_spot") as Vector3).distance_to(hen.spot) < 0.1, "takze u drugiego goscia")


func _test_groceries() -> void:
	var zul: RefCounted = main.world.life.zul_of(peer_named("b"))
	zul.products = { &"roll": 2 }
	zul.money = 0
	await _talk("b", &"groceries")
	await expect("drugi gosc bierze zakupy", func(): return _stage(&"groceries") == QuestLog.Stage.ACTIVE, 2.0)
	await _talk("b", &"groceries")
	await wait(0.3)
	check(zul.money == 0 and zul.products.get(&"roll", 0) == 2, "same bulki nie wystarcza")
	zul.add_product(&"sausage")
	await wait(0.7)
	await _talk("b", &"groceries")
	await expect("za komplet babcia placi", func(): return zul.money == int(Data.QUESTS[&"groceries"]["money"]) and zul.products.is_empty(), 2.0)


## Nowy gracz dostaje stan fuch, a kura niesiona przez gracza, ktory wyszedl, wraca do wsi.
func _test_joining() -> void:
	_quests().book.tick(Data.REST_SECONDS + 1.0)
	for id: StringName in Data.QUESTS:
		_quests().send_quest(id)
	_quests()._talk(1, main.world.life.zul_of(1), &"posters")
	_quests().book.do_step(&"posters", 1)
	_quests().send_quest(&"posters")
	await _talk("b", &"hen")
	var b := peer_named("b")
	await until(func(): return _stage(&"hen") == QuestLog.Stage.ACTIVE, 2.0)
	_quests().hen.place_at(main.world.player_of(b).global_position)
	main.world.life._handle_request(b, { "a": "q_catch" })
	check(_quests().hen_holder == b, "drugi gosc niesie kure")
	await ask("a", "rejoin")
	await expect("pierwszy gosc wychodzi", func(): return peer_named("a") == 0, 5.0)
	await expect("i wraca", func(): return peer_named("a") != 0, 10.0)
	await ask("a", "ready")
	await _same_quests("po powrocie", ["a", "b"])
	check(int(await ask("a", "hen_holder")) == b, "i wie, kto niesie kure")
	kill("b")
	await expect("po wyjsciu niosacego kura jest wolna", func(): return _quests().hen_holder == 0, 12.0)
	await wait(0.3)
	check(int(await ask("a", "hen_holder")) == 0, "u goscia tez")


func _test_rest() -> void:
	_quests().book.from_dict(&"wood", { "stage": QuestLog.Stage.RESTING, "steps": [], "place": 0, "rest": 0.3 })
	_quests().send_quest(&"wood")
	await expect("po przerwie fucha znowu jest wolna", func(): return _stage(&"wood") == QuestLog.Stage.FREE, 2.0)
	await _same_quests("po przerwie", ["a"])


# --- Zlecenia -------------------------------------------------------------------

## Etap i zrobione kroki kazdej fuchy.
func do_quests() -> Dictionary:
	var all := {}
	for id: StringName in Data.QUESTS:
		var state := _quests().book.to_dict(id)
		all[id] = [state.stage, state.steps, state.place]
	return all


func do_ask_quests(message: Dictionary) -> void:
	main.world.life.request(message)


func do_hints() -> String:
	return str(me().hints)


func do_hen_spot() -> Vector3:
	return _quests().hen.spot


func do_hen_holder() -> int:
	return _quests().hen_holder


func do_crouch(down: bool) -> void:
	if down:
		press("crouch")
	else:
		let_go("crouch")
	await wait(0.3)
