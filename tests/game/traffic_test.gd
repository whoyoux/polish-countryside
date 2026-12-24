extends "res://tests/game/living_test.gd"
## Zycie w tle na dwoch kopiach gry: rozklad PKS, potracenie, kot, ktory przechodzi przez droge, i bocian.
## Uruchamia go tools/check.sh.

const Walker := preload("res://scripts/npc/walker.gd")

const DAY := 600.0


func judge() -> void:
	label = "PKS"
	await _start_with_one()
	_test_timetable()
	_test_cat_route()
	_test_stork()
	await _test_same()
	await _test_run_over()
	await _test_walkers()
	await _test_pet()
	await _test_babble()
	finish()


func _test_timetable() -> void:
	var bus := _life().bus
	var stops := 0
	var jumps := 0
	var seen := {}
	var last := bus.where(0.0)
	var time := 0.0
	while time < DAY:
		time += 0.05
		var now := bus.where(time)
		if now[0] >= 0:
			seen[now[0]] = true
			if now[0] == last[0] and absf(now[1] - last[1]) > Bus.SPEED * 0.05 + 0.02:
				jumps += 1
			if now[2] == 0.0 and last[2] > 0.0:
				stops += 1
				check(absf(now[1] - Bus.STOP_X) < 0.3, "staje przy wiacie")
		last = now
	check(seen.size() == Bus.RUNS.size(), "kazdy kurs sie odbywa")
	check(stops == Bus.RUNS.size(), "za kazdym razem staje (%d)" % stops)
	check(jumps == 0, "i nigdzie nie przeskakuje (%d)" % jumps)


## Kot nie wchodzi pod kola o zadnej porze.
func _test_cat_route() -> void:
	var life := _life()
	var close := []
	var time := 0.0
	while time < DAY:
		time += 0.1
		var bus := life.bus.where(time)
		var cat: Vector3 = life.cat.where(time)[1]
		if bus[0] >= 0 and absf(cat.x - bus[1]) < Bus.LENGTH / 2.0 + 1.0 and absf(cat.z - bus[3] * Bus.LANE) < Bus.HALF_WIDTH + 0.3:
			close.append(snappedf(time, 0.1))
	check(close.is_empty(), "kot omija PKS %s" % str(close.slice(0, 5)))


func _test_stork() -> void:
	var birds := _life().wildlife
	check(birds.stork_at(1.0)[1].y > 5.0, "rano bocian stoi w gniezdzie")
	check(birds.stork_at(Train.seconds_at(10.5))[1].y < 0.5, "a potem lowi zaby")
	var jumps := 0
	var time := 0.0
	while time < DAY:
		time += 0.1
		if birds.stork_at(time)[1].distance_to(birds.stork_at(time - 0.1)[1]) > 2.0:
			jumps += 1
	check(jumps == 0, "miedzy nimi lata, a nie znika (%d)" % jumps)


func _test_same() -> void:
	_set_hour(Bus.RUNS[1][0], 4.0)
	await wait(0.5)
	var there: Vector3 = await ask("a", "bus_at")
	check(absf(there.x - _bus_at().x) < 6.0 and _life().bus._model.visible, "obaj widza PKS w tym samym miejscu")


func _test_run_over() -> void:
	_zul().empties = { &"can": 4 }
	var spot := Vector3(-60, 0.05, Bus.LANE)
	await ask("a", "stand", [spot, spot + Vector3.RIGHT])
	# Kurs na wschod mija ten punkt po niecalych szesciu sekundach.
	_set_hour(Bus.RUNS[0][0], (Bus.FAR - 60.0 - 14.0) / Bus.SPEED)
	var player: Player = main.world.player_of(a)
	await expect("PKS potraca stojacego na drodze", func(): return player.is_fallen(), 4.0)
	await wait(0.9)
	check(player.global_position.distance_to(spot) > 5.0, "i odrzuca go daleko (%.1f m)" % player.global_position.distance_to(spot))
	check(player.global_position.y < 3.0 and player.global_position.y > -1.0, "ale nie pod ziemie")
	check(_zul().empties_count() == 4, "a puszki zostaja")
	await until(func(): return not player.is_fallen(), 4.0)
	await ask("a", "stand", [FAR, FAR + Vector3.FORWARD])
	await wait(0.3)


## Mieszkaniec na drodze schodzi, zanim PKS go dosiegnie.
func _test_walkers() -> void:
	var life := _life()

	var walker: Walker = life.residents._walkers.values()[0]
	walker.position = Vector3(-60, 0, Bus.LANE)
	_set_hour(Bus.RUNS[0][0], (Bus.FAR - 60.0 - 26.0) / Bus.SPEED)
	await until(func(): return _bus_at().x > -76.0, 3.0)
	for i in 30:
		walker.step(1.0 / 30.0, 1.5)
		await get_tree().process_frame
	check(not Walker.danger.has_point(Vector2(walker.position.x, walker.position.z)), "mieszkaniec schodzi z drogi")
	await until(func(): return _bus_at().x > -40.0, 5.0)
	await wait(0.1)
	check(not Walker.danger.has_point(Vector2(-60, Bus.LANE)), "a potem droga jest wolna")


func _test_pet() -> void:
	var life := _life()
	life.day_cycle.time = 10.0
	await wait(0.2)
	check(life.cat.is_resting(), "kot siedzi na plocie")
	_zul().hangover = 50.0
	await ask("a", "stand", [VillageCat.START + Vector3(0, -1.0, -1.4), VillageCat.START])
	await wait(0.2)
	await ask("a", "pet")
	await expect("pierwsze glaskanie pomaga na kaca", func(): return _zul().hangover < 39.0, 2.0)
	await expect("a kot mruczy", func(): return life.cat._purr_left > 0.0, 2.0)
	await wait(0.2)
	var before := _zul().hangover
	life.cat._purr_left = 0.0
	await ask("a", "pet")
	await expect("mruczy i drugi raz", func(): return life.cat._purr_left > 0.0, 2.0)
	check(_zul().hangover > before - 3.0, "ale kac schodzi tylko raz dziennie")


## Kto z kims rozmawia, tego slychac tez u innych.
func _test_babble() -> void:
	check(Babble.count_syllables("Dzień dobry, panie władzo!") == 7, "belkotu jest tyle, ile samoglosek (%d)" % Babble.count_syllables("Dzień dobry, panie władzo!"))
	check(Babble.count_syllables("a".repeat(200)) == Babble.MAX_SYLLABLES, "dluga kwestia nie ciagnie sie bez konca")
	var babble := _life().babble
	for npc: Node3D in _life().in_village("npc"):
		check(Babble.VOICES.has(npc.npc_id) or npc.npc_id == &"dog", "%s ma glos" % npc.npc_id)
	await ask("a", "hear", ["Pani Magda", "Dzień dobry, co podać?"])
	check(await ask("a", "babbling", [&"magda"]), "gosc slyszy Magde")
	await expect("i gospodarz tez ja slyszy", func(): return babble.is_speaking(&"magda"), 2.0)
	await expect("a potem Magda milknie", func(): return not babble.is_speaking(&"magda"), 6.0)


func _bus_at() -> Vector3:
	return _life().bus._model.position


## Ustawia u wszystkich chwile dnia: tyle sekund po tej godzinie.
func _set_hour(hour: float, after: float) -> void:
	var life := _life()
	life.day_cycle.time = Train.seconds_at(hour) + after
	life.broadcast(life.day_cycle._day_message())


# --- Zlecenia -------------------------------------------------------------------

func do_bus_at() -> Vector3:
	return _bus_at()


func do_hear(who: String, text: String) -> void:
	_life().subtitle.emit(who, text)


func do_babbling(id: StringName) -> bool:
	return _life().babble.is_speaking(id)


func do_pet() -> void:
	_life().cat.use_target({})
