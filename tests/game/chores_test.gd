extends "res://tests/game/outskirts_test.gd"
## Fuchy u soltysa na dwoch kopiach gry: branie przy tablicy, wspolna robota, jakosc, poprawki i podzial zaplaty.
## Uruchamia go tools/check.sh.


func judge() -> void:
	label = "fuchy"
	await _start_with_one()
	_test_rules()
	await _test_fence()
	await _test_pay()
	await _test_manure()
	await _test_night()
	finish()


func _odd() -> OddJobs:
	return _life().odd_jobs


func _test_rules() -> void:
	check(OddJobs.quality_at(0.5) == 1.0 and OddJobs.quality_at(0.42) == 1.0, "na zielonym jest pelna jakosc")
	check(OddJobs.quality_at(0.0) == 0.0 and OddJobs.quality_at(0.25) > 0.2 and OddJobs.quality_at(0.25) < 0.7, "a im dalej, tym gorzej")
	check(_odd().pay_for(&"fence", 0.3) < _odd().pay_for(&"fence", 1.0) / 2, "za fuszerke jest mniej")
	var clear := true
	var life := _life()
	for kind: StringName in OddJobs.JOBS:
		for i: int in OddJobs.JOBS[kind]["steps"]:
			var at := _odd()._point_of(kind, i)
			var path := life.nav.path(Vector3(0, 0, 1), Vector3(at.x, 0, at.z + 1.4))
			clear = clear and not path.is_empty() and path[-1].distance_to(Vector3(at.x, 0, at.z)) < 2.6
	check(clear, "do kazdego miejsca da sie dojsc")


func _test_fence() -> void:
	await do_stand(OddJobs.BOARD + Vector3(0, 0.05, 2.0), OddJobs.BOARD + Vector3.UP * 1.4)
	check(do_seen_hints().contains("Weź robotę: Pomaluj gminny płot"), "przy tablicy jest robota")
	await do_tap("interact")
	check(_odd().active == &"fence", "wzieta")
	var spot := OddJobs.FENCE + Vector3(1.0, 0, 0)
	await do_stand(spot + Vector3(0, 0.05, 1.5), spot + Vector3.UP * 0.75)
	check(do_seen_hints().contains("Maluj") and _odd().shows_bar(), "przy plocie widac pasek")
	await do_tap("interact")
	check(_odd().quality[&"fence"][0] >= 0.0 and _odd().workers.has(1), "przeslo pomalowane")
	_odd().quality[&"fence"][0] = 0.2
	_odd()._send()
	await wait(1.0)
	check(do_seen_hints().contains("Popraw po fachowcu"), "fuszerke da sie poprawic")
	_life().request({ "a": "odd_step", "i": 0, "q": 1.0 })
	check(is_equal_approx(_odd().quality[&"fence"][0], 1.0), "i poprawka sie liczy")
	_life().request({ "a": "odd_step", "i": 1, "q": 1.0 })
	check(_odd().quality[&"fence"][1] < 0.0, "nie da sie malowac jak karabin maszynowy")
	await ask("a", "stand", [spot + Vector3(6.0, 0.05, 1.5), spot + Vector3(6.0, 0.75, 0)])
	await ask("a", "ask_life", [{ "a": "odd_step", "i": 3, "q": 0.9 }])
	await expect("gosc maluje ten sam plot", func(): return _odd().quality[&"fence"][3] > 0.85 and _odd().workers.has(a), 2.0)
	check(await ask("a", "odd_state") == [&"fence", 2], "i widzi to samo")
	await ask("a", "ask_life", [{ "a": "odd_step", "i": 7, "q": 1.0 }])
	await ask("a", "stand", [OddJobs.BOARD + Vector3(1, 0.05, 2.0), OddJobs.BOARD])
	await ask("a", "ask_life", [{ "a": "odd_talk" }])
	await wait(0.3)
	check(_odd().active == &"fence", "nieskonczonej roboty soltys nie rozliczy")


func _test_pay() -> void:
	var zul := _life().local_zul()
	zul.money = 0
	_zul().money = 0
	var before: int = zul.opinion.get(&"soltys", 0)
	(_odd().quality[&"fence"] as Array[float]).fill(1.0)
	_odd()._send()
	var pay := _odd().pay_for(&"fence", 1.0)
	await do_stand(OddJobs.BOARD + Vector3(0, 0.05, 2.0), OddJobs.BOARD + Vector3.UP * 1.4)
	check(do_seen_hints().contains("Rozlicz robotę u sołtysa (jakość 100%)"), "skonczona da sie rozliczyc")
	await do_tap("interact")
	@warning_ignore("integer_division")
	check(zul.money == pay / 2 / 10 * 10 and _zul().money == zul.money, "zaplata dzieli sie po rowno")
	check(zul.opinion.get(&"soltys", 0) == before + 1, "a soltys lubi fachowcow")
	check(_odd().active == &"" and _odd().done_today == ([&"fence"] as Array[StringName]), "plotu drugi raz dzis nie bedzie")


func _test_manure() -> void:
	_odd().done_today.append(&"mow")
	_odd()._send()
	_life().request({ "a": "odd_talk" })
	check(_odd().active == &"manure", "zostal tylko gnoj")
	await do_stand(OddJobs.PILE + Vector3(0, 0.05, 2.0), OddJobs.PILE + Vector3.UP * 0.7)
	check(do_seen_hints().contains("Przerzuć gnój"), "gnoj da sie przerzucac")
	_life().request({ "a": "odd_step", "i": 0, "q": 0.1 })
	check(_odd()._splats[0].visible and _odd().steps_done(&"manure") == 1, "zle rzucony laduje obok przyczepy")
	await wait(1.0)
	_life().request({ "a": "odd_step", "i": 0, "q": 1.0 })
	check(_odd().quality[&"manure"][0] < 0.2, "i tego juz sie nie poprawi")


func _test_night() -> void:
	_life().day_cycle.host_night()
	await wait(0.4)
	check(_odd().active == &"" and _odd().done_today.is_empty() and _odd().steps_done(&"fence") == 0, "rano roboty sa od nowa")
	check(await ask("a", "odd_state") == [&"", 0], "u goscia tez")


# --- Zlecenia -------------------------------------------------------------------

func do_odd_state() -> Array:
	return [_odd().active, _odd().steps_done(&"fence")]
