extends "res://tests/game/outskirts_test.gd"
## Ursus na dwoch kopiach gry: skladanie z czesci, jazda we dwoch, gasniecie, przeszkody i wyjscie gracza w trakcie.
## Uruchamia go tools/check.sh.


func judge() -> void:
	label = "ursus"
	await _start_with_one()
	_life().allotments.frozen = true
	_life().watchman.frozen = true
	Slapstick.random_trips = false
	await _test_parts()
	await _test_ride()
	await _test_stall_and_wall()
	await _test_run_over()
	await _test_night()
	await _test_leaving()
	finish()


func _tractor() -> Tractor:
	return _life().tractor


func _seat_point(seat: int) -> Vector3:
	return _tractor()._model.global_transform * (Tractor.SEATS[seat] + Vector3.UP * 0.05)


func _test_parts() -> void:
	await do_stand(Tractor.WRECK + Vector3(0, 0.05, 2.9), Tractor.WRECK + Vector3.UP * 0.9)
	check(do_seen_hints().contains("Ursus bez części (0 z 3)"), "wrak mowi, czego mu brakuje")
	var wheel := _tractor()._model.find_child("WheelFL", true, false) as Node3D
	check(not wheel.visible, "i nie ma przednich kol")
	_life().night_shift.phase = NightShift.Phase.ON
	_life().night_shift.things = [{ "k": &"part", "p": NightShift.DROP_OFF, "y": 0.0, "c": [] }] as Array[Dictionary]
	_life().night_shift._deliver(0)
	_life().night_shift.phase = NightShift.Phase.OFF
	_life().night_shift._send()
	check(_tractor().parts == 1 and wheel.visible, "czesc z nocki daje mu kola")
	_tractor().add_part()
	check(not _tractor().is_built(), "dwie czesci to za malo")
	_tractor().add_part()
	await wait(0.4)
	check(_tractor().is_built() and _tractor()._model.global_position.distance_to(Tractor.HOME) < 0.1, "zlozony stoi przy drodze")
	check(await ask("a", "tractor_state") == [3, [0, 0, 0, 0], false], "gosc tez go widzi zlozonego")


func _test_ride() -> void:
	await do_stand(Tractor.HOME + Vector3(-1.9, 0.05, 0.7), _seat_point(0))
	check(do_seen_hints().contains("Siadaj za kierownicą"), "da sie usiasc za kierownica")
	await do_tap("interact")
	check(_tractor().driver() == 1, "gospodarz prowadzi")
	await ask("a", "stand", [Tractor.HOME + Vector3(2.0, 0.05, 1.5), _seat_point(2)])
	await ask("a", "ask_life", [{ "a": "tractor_sit", "i": 2 }])
	await expect("gosc siada na blotniku", func(): return _tractor().seat_of(a) == 2, 2.0)
	press("move_forward")
	await wait(0.5)
	check(_tractor().speed == 0.0, "bez silnika nie jedzie")
	for i in Tractor.CRANK_SURE:
		if not _tractor().running:
			await do_tap("use")
	check(_tractor().running, "po kilku razach zapala")
	_tractor()._stall_in = 999.0
	await wait(1.8)
	var at := _tractor()._pos
	check(at.z < Tractor.HOME.z - 2.0 and absf(at.x - Tractor.HOME.x) < 0.3, "jedzie prosto do szosy")
	check(me().global_position.distance_to(_tractor()._model.global_transform * Tractor.SEATS[0]) < 0.3, "kierowca siedzi na nim")
	var gap: float = await ask("a", "seat_gap")
	check(gap < 0.3, "gosc tez jedzie razem z nim (%.2f)" % gap)
	press("move_left")
	await wait(1.2)
	let_go("move_left")
	let_go("move_forward")
	await expect("skreca", func(): return absf(wrapf(_tractor()._yaw - Tractor.HOME_YAW, -PI, PI)) > 0.4, 1.0)
	await expect("i sam sie zatrzymuje", func(): return _tractor().speed == 0.0, 6.0)
	await wait(0.4)
	var theirs: Vector3 = await ask("a", "tractor_place")
	check(theirs.distance_to(_tractor()._pos) < 0.1, "u goscia stoi w tym samym miejscu")


func _put(at: Vector3, yaw: float) -> void:
	_tractor()._pos = at
	_tractor()._yaw = yaw
	_tractor().speed = 0.0


func _test_stall_and_wall() -> void:
	_put(Vector3(20, 0, 0), PI / 2.0)
	_tractor()._stall_in = 0.05
	press("move_forward")
	await expect("czasem gasnie", func(): return not _tractor().running, 3.0)
	let_go("move_forward")
	_tractor()._crank()
	_tractor()._cranks = 9
	if not _tractor().running:
		_tractor()._crank()
	_tractor()._stall_in = 999.0
	# Prosto w dom sasiadow.
	_put(Vector3(22, 0, -4.5), PI)
	press("move_forward")
	await wait(2.5)
	let_go("move_forward")
	check(_tractor()._pos.z > -13.0 and _tractor().speed < 1.0, "w sciane nie wjezdza")
	_put(Vector3(20, 0, 0), PI / 2.0)
	await wait(0.3)
	await ask("a", "tap", ["interact"])
	await expect("gosc zsiada", func(): return _tractor().seat_of(a) < 0, 2.0)
	await wait(0.3)
	var beside: float = main.world.player_of(a).global_position.distance_to(_tractor()._pos)
	check(beside > 1.2 and beside < 3.5, "i staje obok (%.1f)" % beside)


func _test_run_over() -> void:
	await ask("a", "stand", [Vector3(30, 0.05, 0), Vector3(40, 1, 0)])
	_tractor().running = true
	_put(Vector3(20, 0, 0), PI / 2.0)
	press("move_forward")
	await expect("potraca tego, kto stoi na drodze", func(): return _life().slapstick.is_down(a), 6.0)
	let_go("move_forward")
	await expect("staje", func(): return _tractor().speed == 0.0, 6.0)


func _test_night() -> void:
	_life().day_cycle.host_night()
	await wait(0.4)
	check(_tractor().driver() == 0 and _tractor()._pos == Tractor.HOME and not me().seated, "rano Ursus stoi na swoim miejscu, bez nikogo")


func _test_leaving() -> void:
	await wait(3.0)
	_life().zul_of(a).blackout_left = 0.0
	await ask("a", "stand", [Tractor.HOME + Vector3(-1.9, 0.05, 0.7), _seat_point(0)])
	await ask("a", "ask_life", [{ "a": "tractor_sit", "i": 0 }])
	await expect("gosc prowadzi", func(): return _tractor().driver() == a, 2.0)
	await ask("a", "rejoin")
	await expect("po wyjsciu gracza miejsce jest wolne", func(): return _tractor().driver() == 0, 6.0)
	await expect("gosc wraca", func(): return peer_named("a") != 0, 10.0)
	await ask("a", "ready")
	await wait(0.7)
	check(await ask("a", "tractor_state") == [3, [0, 0, 0, 0], false], "i widzi zlozonego Ursusa")


# --- Zlecenia -------------------------------------------------------------------

func do_tractor_state() -> Array:
	return [_tractor().parts, Array(_tractor().riders), _tractor().running]


func do_seat_gap() -> float:
	var seat := _tractor().seat_of(Net.local_id())
	return me().global_position.distance_to(_tractor()._model.global_transform * Tractor.SEATS[seat]) if seat >= 0 else INF


func do_tractor_place() -> Vector3:
	return _tractor()._model.global_position
