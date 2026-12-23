extends "res://tests/game/life_test.gd"
## Dzien z flaszka, zlom z wlascicielem i Mietek, na trzech kopiach gry. Uruchamia go tools/check.sh.


func judge() -> void:
	label = "klopoty"
	await start_with_two()
	await _test_rival_walks()
	await _test_duel()
	await _test_scrap()
	await _test_escape()
	await _test_flask()
	finish()


func _test_rival_walks() -> void:
	var rival := _life().rival
	await expect("sa drogi dla postaci", func(): return _life().nav != null and rival._walker != null, 3.0)
	# Wszyscy daleko, zeby Mietek sie nie ploszyl.
	for who: String in [_my_name(), "a", "b"]:
		await ask(who, "stand", [Vector3(0, 0.05, 55), Vector3(0, 1, 60)])
	var before := rival.cans
	var start := rival._walker.position
	Engine.time_scale = 4.0
	await expect("Mietek sam zbiera puszki", func(): return rival.cans > before, 15.0)
	await expect("i chodzi po wsi", func(): return rival._walker.position.distance_to(start) > 4.0, 15.0)
	Engine.time_scale = 1.0
	# Kazde miejsce z puszka da sie osiagnac po siatce drog.
	var lost := PackedInt32Array()
	for i in _life().spot_nodes.size():
		var at: Vector3 = _life().spot_nodes[i].global_position
		var path: PackedVector3Array = _life().nav.path(Vector3(0, 0, 1), at)
		if path.is_empty() or path[-1].distance_to(at) > 2.5:
			lost.append(i)
	check(lost.is_empty(), "droga prowadzi do kazdej puszki %s" % str(lost))


func _test_duel() -> void:
	var rival := _life().rival
	var a := peer_named("a")
	rival.cans = 5
	rival._set_state(Rival.State.TIRED, 60.0)
	rival._walker.stop()
	var at := rival._walker.position
	await ask("a", "beside", [at])
	await wait(0.3)
	await ask("a", "ask_life", [{ "a": "duel" }])
	await expect("zaczyna sie pojedynek", func(): return rival.state == Rival.State.DUEL, 2.0)
	check(await ask("a", "fight") == true, "gosc trafia trzy razy")
	await expect("i zabiera Mietkowi puszki", func(): return rival.cans == 0 and _life().zul_of(a).empties_count() == 5, 3.0)
	check(rival.state == Rival.State.KNOCKED, "a Mietek lezy")
	await wait(0.3)
	var seen: Vector3 = await ask("b", "rival_at")
	check(seen.distance_to(rival._walker.position) < 0.5, "wszyscy widza go w tym samym miejscu")
	# Przegrana kosztuje puszki.
	rival.cans = 1
	rival._set_state(Rival.State.TIRED, 60.0)
	await ask("a", "ask_life", [{ "a": "duel" }])
	await until(func(): return rival.state == Rival.State.DUEL, 2.0)
	await ask("a", "give_up")
	await expect("przegrany traci trzy puszki", func(): return _life().zul_of(a).empties_count() == 2 and rival.cans == 4, 3.0)


func _test_scrap() -> void:
	var scrap := _life().scrap
	var a := peer_named("a")
	var zul := _life().zul_of(a)
	var index := _yard_spot(0)
	_life().broadcast({ "a": "scrap_spot", "i": index, "k": &"cable" })
	_life().broadcast({ "a": "light", "h": 0, "on": true })
	scrap._light_in[0] = 100.0
	zul.money = 2000
	var spot: Vector3 = scrap._nodes[index].global_position
	await ask("a", "beside", [spot])
	await ask("a", "ask_life", [{ "a": "scrap", "i": index }])
	await expect("gosc kradnie kabel", func(): return zul.scrap.get(&"cable", 0) == 1, 2.0)
	check(scrap._chases.has(0), "wlasciciel patrzyl, wiec go goni")
	await wait(0.3)
	check(await ask("b", "owners") == 1, "drugi gosc tez widzi wlasciciela")
	await expect("zlapany oddaje lup i placi mandat", func(): return zul.scrap.is_empty() and zul.money == 500, 15.0)
	await wait(0.3)
	check(await ask("b", "owners") == 0, "wlasciciel wraca do domu")


func _test_escape() -> void:
	var scrap := _life().scrap
	var a := peer_named("a")
	var zul := _life().zul_of(a)
	var index := _yard_spot(1)
	_life().broadcast({ "a": "scrap_spot", "i": index, "k": &"battery" })
	_life().broadcast({ "a": "light", "h": 1, "on": true })
	scrap._light_in[1] = 100.0
	await ask("a", "beside", [scrap._nodes[index].global_position])
	await ask("a", "ask_life", [{ "a": "scrap", "i": index }])
	await expect("drugi wlasciciel tez goni", func(): return scrap._chases.has(1), 2.0)
	var scale: Vector3 = scrap._buyer.global_position
	await ask("a", "stand", [scale + Vector3(2.0, 0.05, 0), scale + Vector3.UP * 0.8])
	await expect("ale daleko juz nie", func(): return not scrap._chases.has(1), 3.0)
	check(zul.scrap.get(&"battery", 0) == 1 and zul.money == 500, "lup zostaje, mandatu nie ma")
	await wait(0.6)
	await ask("a", "tap", ["interact"])
	await expect("akumulator idzie na zlom za 12 zl", func(): return zul.money == 1700 and zul.scrap.is_empty(), 2.0)


func _test_flask() -> void:
	var day := _life().day_cycle
	var a := peer_named("a")
	var b := peer_named("b")
	var zul := _life().zul_of(a)
	zul.money = 1200
	_life().zul_of(b).money = 1000
	await ask("a", "stand", [MAGDA_FRONT, MAGDA])
	await ask("b", "stand", [MAGDA_FRONT + Vector3(1.2, 0, 0), MAGDA_FRONT + Vector3(0, 1.1, 0)])
	await wait(0.3)
	await ask("a", "ask_life", [{ "a": "flask" }])
	await wait(0.3)
	check(zul.flask_halves == 0 and zul.money == 1200, "za 12 zl nie ma flaszki")
	for who: String in ["a", "b"]:
		await ask(who, "ask_life", [{ "a": "crew_join" }])
	await ask("b", "ask_life", [{ "a": "crew_in", "n": 500 }])
	await expect("wspolna kasa przyjmuje wplate", func(): return day.crew.fund == 500 and _life().zul_of(b).money == 500, 2.0)
	await ask("a", "ask_life", [{ "a": "flask" }])
	await expect("i doklada do flaszki", func(): return zul.flask_halves == 2 and zul.money == 0 and day.crew.fund == 200, 2.0)
	await wait(0.6)
	await ask("a", "stand", [MAGDA_FRONT, main.world.player_of(b).global_position + Vector3.UP * 1.1])
	await ask("a", "tap", ["interact"])
	await expect("flaszka idzie na pol", func(): return zul.flask_halves == 1 and _life().zul_of(b).flask_halves == 1, 2.0)
	day.time = DayRules.DAY_SECONDS - 0.2
	await expect("po 10 minutach zaczyna sie nowy dzien", func(): return _life().day == 2, 3.0)
	await wait(0.5)
	check(zul.promile > 0.6 and _life().zul_of(b).promile > 0.6, "polowa flaszki starcza na poranek")
	check(_life().zul_of(1).promile == 0.0 and _life().zul_of(1).hangover > 90.0, "a bez flaszki budzi sie trzezwy")
	var seen: Dictionary = await ask("b", "day")
	check(seen.day == 2 and absf(seen.time - day.time) < 1.0, "gosc ma ten sam dzien i godzine")


const DayRules := preload("res://scripts/gameplay/day_rules.gd")


func _yard_spot(house: int) -> int:
	for i in _life().scrap.spots.size():
		if _life().scrap.house_of(i) == house:
			return i
	return -1


# --- Zlecenia -------------------------------------------------------------------

## Staje metr od punktu, tam, gdzie jest miejsce.
func do_beside(point: Vector3) -> void:
	await do_stand(Vector3(point.x + 0.9, 0.05, point.z), point + Vector3.UP * 0.5)


func do_fight() -> bool:
	var rival := _life().rival
	if not await until(func(): return rival.duel != null, 2.0):
		return false
	var duel := rival.duel
	await until(func():
		if duel.in_zone():
			duel.press()
		return duel.is_over(), 14.0)
	return duel.is_won()


func do_give_up() -> void:
	if await until(func(): return _life().rival.duel != null, 2.0):
		_life().rival._finish_duel(false)


func do_rival_at() -> Vector3:
	return _life().rival.npc_body().global_position


func do_owners() -> int:
	return _life().scrap._owners.size()


func do_day() -> Dictionary:
	return { "day": _life().day, "time": _life().day_cycle.time }
