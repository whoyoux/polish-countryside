extends "res://tests/game/living_test.gd"
## Grzyby, zeszyt u Magdy, walka o lawke i wybory po siedmiu dniach, na dwoch kopiach gry.
## Uruchamia go tools/check.sh.


func judge() -> void:
	label = "sezon"
	await _start_with_one()
	await _test_mushrooms()
	await _test_debt()
	await _test_bench()
	await _test_election()
	finish()


func _test_mushrooms() -> void:
	var shrooms := _life().mushrooms
	await until(func(): return not shrooms.spots.is_empty(), 3.0)
	var full := shrooms.spots.filter(func(spot: Array) -> bool: return spot[1] != &"")
	check(shrooms.spots.size() == Mushrooms.PLACES and full.size() == Mushrooms.PER_DAY, "pod lasem rosna grzyby (%d)" % full.size())
	check(await ask("a", "shroom_spots") == shrooms.spots, "gosc widzi te same")
	var index := shrooms.spots.find(full[0])
	var at: Vector3 = full[0][0]
	var kind: StringName = full[0][1]
	await ask("a", "stand", [at + Vector3(0, 0.05, 1.2), at + Vector3.UP * 0.15])
	await wait(0.2)
	await ask("a", "tap", ["interact"])
	await expect("grzyb jest w kieszeni", func(): return _zul().products.get(kind, 0) == 1 and shrooms.spots[index][1] == &"", 2.0)
	var jadzia := _npc(&"jadzia").position
	await ask("a", "stand", [jadzia + Vector3(0, 0.05, -1.6), jadzia + Vector3.UP * 0.7])
	var good: StringName = Mushrooms.KINDS.filter(func(id: StringName) -> bool: return id != shrooms.bad)[0]
	_zul().products = { good: 3 }
	_zul().money = 0
	await ask("a", "ask_life", [{ "a": "shroom_sell" }])
	await expect("dobre skupuje Babcia Jadzia", func(): return _zul().money == 3 * Mushrooms.PRICE and _zul().products.is_empty(), 2.0)
	_zul().products = { shrooms.bad: 1 }
	_zul().opinion = {}
	await ask("a", "ask_life", [{ "a": "shroom_sell" }])
	await expect("a za halucynka sie obraza", func(): return _zul().opinion.get(&"jadzia", 0) == -1 and _zul().products.size() == 1, 2.0)
	await ask("a", "ask_life", [{ "a": "consume", "p": shrooms.bad }])
	await wait(0.4)
	check(float(await ask("a", "trip")) > 25.0 and _zul().products.is_empty(), "po halucynku swiat faluje")
	var before := shrooms.spots.duplicate(true)
	_life().day_cycle.host_night()
	check(shrooms.spots != before, "rano rosna gdzie indziej")


func _test_debt() -> void:
	var life := _life()
	_zul().money = 0
	_zul().promile = 1.0
	_zul().hunger = 0.0
	await ask("a", "stand", [MAGDA_FRONT, MAGDA])
	for i in 4:
		await ask("a", "ask_life", [{ "a": "debt_take" }])
	await expect("na zeszyt najwyzej trzy razy", func(): return _zul().money == 3 * Debt.LOAN and _zul().debt == Debt.owed_for(3), 2.0)
	check(not life.debt.is_overdue(_zul()), "z terminem na jutro")
	_zul().money = 1000
	await ask("a", "ask_life", [{ "a": "debt_pay" }])
	await expect("splacac mozna po kawalku", func(): return _zul().money == 0 and _zul().debt == Debt.owed_for(3) - 1000, 2.0)
	_zul().empties = { &"can": 10 }
	_zul().money = 500
	await ask("a", "stand", [Vector3(-20, 0.05, 1), Vector3(-30, 1.5, 1)])
	_zul().debt_due = life.day - 1
	await expect("po terminie przychodzi Seba", func(): return life.debt.prey == a, 2.0)
	await wait(0.3)
	check(await ask("a", "sees_son") == true, "dluznik go widzi")
	await expect("i zabiera, co jest", func(): return life.debt.prey == 0 and _zul().money == 0 and _zul().empties_count() == 0 and _zul().debt == 0, 10.0)


func _test_bench() -> void:
	var finale := _life().finale
	_zul().empties = { &"can": 10 }
	await ask("a", "stand", [MAGDA_FRONT, MAGDA])
	await ask("a", "ask_life", [{ "a": "sell" }])
	await expect("oddane puszki licza sie ekipie", func(): return finale.crew_cans == 10, 2.0)
	finale.rival_sold(4)
	_life().day_cycle.host_night()
	check(finale.bench == Finale.Owner.CREW and finale.crew_cans == 0, "wiecej niz Mietek, wiec lawka jest nasza")
	_zul().hangover = 50.0
	await ask("a", "stand", [Finale.BENCH + Vector3(0, 0.05, 1.3), Finale.BENCH + Vector3(0, 1.5, 9)])
	await wait(1.5)
	check(_zul().hangover < 49.0, "a na niej mija kac")


func _test_election() -> void:
	var life := _life()
	_zul().stats = { "cans": 50, "earned": 2500 }
	_zul().opinion = { &"jadzia": 2, &"priest": 1 }
	life.finale.rival_total = 80
	life.local_zul().stats = {}
	var rows := life.finale.count_votes()
	var by_name := {}
	var total := 0
	for row: Dictionary in rows:
		by_name[row.name] = row
		total += int(row.votes)
	check(total == Finale.VOTERS.size() + 2, "glosuje cala wies i Burek")
	check(by_name["a"].votes >= 2 and by_name[life.rival.npc_body().display_name].votes >= 3, "przyjaciele glosuja na swojego, reszta na najlepszego zbieracza")
	life.day = 7
	life.day_cycle.host_night()
	check(_zul().stats.is_empty() and life.day == 8, "po wyborach liczy sie od nowa")
	await expect("wyniki sa na ekranie", func(): return main.finale_page.is_shown(), 8.0)
	check(await ask("a", "sees_results") == true, "u goscia tez")


# --- Zlecenia -------------------------------------------------------------------

func do_shroom_spots() -> Array:
	return _life().mushrooms.spots


func do_trip() -> float:
	return _life().mushrooms.trip_left


func do_sees_son() -> bool:
	return _life().debt._npc != null


func do_sees_results() -> bool:
	return await until(func(): return main.finale_page.is_shown(), 3.0)
