extends "res://tests/game/life_test.gd"
## Zycie wsi na dwoch kopiach gry: plan dnia, swiadkowie i donos, pamiec mieszkancow, Burek na wolnosci.
## Uruchamia go tools/check.sh.

const QuestLog := preload("res://scripts/quests/quest_log.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const FAR := Vector3(-58, 0.05, 58)

var a := 0


func judge() -> void:
	label = "wies"
	await _start_with_one()
	await _test_plan()
	await _test_witness()
	await _test_snitch()
	await _test_memory()
	await _test_dog()
	await _test_bells()
	finish()


## Jeden gosc wystarczy, zeby sprawdzic siec, a komputer ma mniej roboty.
func _start_with_one() -> void:
	main.menu.host_ip(port)
	launch("a")
	await expect("gosc w lobby", func(): return Net.players.size() == 2 and Net.can_start(), 20.0)
	Net.start_game()
	check(await ask("a", "ready") == true, "gosc wszedl do gry")
	var life := _life()
	life.rival.next_theft = INF
	life.dog.next_escape = INF
	life.residents.frozen = true
	life.officer._calm = { 1: 600.0 }
	await until(func(): return life.rival._walker != null and not life.residents._walkers.is_empty(), 3.0)
	a = peer_named("a")
	await do_stand(FAR, FAR + Vector3.FORWARD)
	life.officer._calm = { a: 600.0, 1: 600.0 }


func _zul() -> ZulState:
	return _life().zul_of(a)


func _npc(id: StringName) -> Node3D:
	return _life().residents._npcs[id]


func _test_plan() -> void:
	var life := _life()
	var lost := []
	for id: StringName in Residents.PLAN:
		check(_npc(id).position.distance_to(Residents.PLAN[id][0][1]) < 0.1, "%s zaczyna tam, gdzie w planie" % id)
		var from: Vector3 = Residents.PLAN[id][0][1]
		for entry: Array in Residents.PLAN[id]:
			var path := life.nav.path(from, entry[1])
			if from != entry[1] and (path.is_empty() or path[-1].distance_to(entry[1]) > 1.2):
				lost.append([id, entry[3]])
			from = entry[1]
	check(lost.is_empty(), "do kazdego miejsca z planu jest droga %s" % str(lost))
	life.residents.frozen = false
	life.day_cycle.time = 200.0
	await wait(2.5)
	var here := _npc(&"halina").position
	check(here.distance_to(Residents.PLAN[&"halina"][0][1]) > 2.0, "pani Halina idzie na wies")
	var there: Vector3 = await ask("a", "npc_at", [&"halina"])
	check(there.distance_to(_npc(&"halina").position) < 1.0, "a gosc widzi ja w tym samym miejscu")
	await ask("a", "stand", [here + Vector3(0, 0.05, 2), here])
	await wait(0.4)
	here = _npc(&"halina").position
	await wait(1.0)
	check(_npc(&"halina").position.distance_to(here) < 0.5, "przy graczu przystaje")


func _test_witness() -> void:
	var life := _life()
	var walker: RefCounted = life.residents._walkers[&"jadzia"]
	life.residents.saw_crime(a)
	# Jadzia patrzy na polnoc, na pusta droge.
	walker.stop()
	walker.position = Vector3(20, 0, 1)
	walker.yaw = PI
	_zul().opinion = {}
	await ask("a", "stand", [Vector3(20, 0.05, 8), Vector3(20, 1, 20)])
	life.residents.saw_crime(a)
	check(_zul().opinion.get(&"jadzia", 0) == 0, "kradziez za plecami uchodzi na sucho")
	await ask("a", "stand", [Vector3(20, 0.05, -3), Vector3(20, 1, -20)])
	walker.position = Vector3(20, 0, 1)
	walker.yaw = PI
	life.residents.saw_crime(a)
	check(_zul().opinion.get(&"jadzia", 0) == -1, "a kradziez na oczach zostaje w pamieci")


func _test_snitch() -> void:
	var life := _life()
	var halina: RefCounted = life.residents._walkers[&"halina"]
	life.broadcast({ "a": "snitch", "o": 0 })
	_zul().money = 600
	await ask("a", "stand", [Vector3(-40, 0.05, 1), Vector3(-41, 1.3, 0)])
	halina.stop()
	halina.position = Vector3(-42, 0, 1)
	halina.yaw = PI / 2.0
	life.residents.saw_crime(a)
	check(life.residents.snitching_on == a, "pani Halina leci do dzielnicowego")
	await wait(0.2)
	var at: Vector3 = halina.position
	await ask("a", "stand", [at + Vector3(1.2, 0.05, 0), at + Vector3.UP * 1.3])
	await ask("a", "ask_life", [{ "a": "bribe" }])
	await expect("za piec zlotych zapomina", func(): return life.residents.snitching_on == 0 and _zul().money == 100, 2.0)
	halina.position = life.officer.npc_body().position + Vector3(4, 0, 0)
	life.broadcast({ "a": "snitch", "o": a })
	life.residents._snitch_left = 30.0
	await expect("bez lapowki dzielnicowy zna sprawe", func(): return life.officer._wanted.has(a), 5.0)
	# Stoi przed dzielnicowym, trzezwy i bez zlomu.
	_zul().promile = 1.0
	_zul().money = 5000
	life.officer._walker.stop()
	life.officer._walker.position = Vector3(30, 0, 0)
	await ask("a", "stand", [Vector3(26, 0.05, 0), Vector3(30, 1, 0)])
	await expect("i lapie z donosu", func(): return life.officer.state == Officer.State.TICKET, 8.0)
	check(_zul().money < 5000 and not life.officer._wanted.has(a), "z mandatem, ale tylko raz")
	life.officer._calm = { a: 600.0, 1: 600.0 }


func _test_memory() -> void:
	var life := _life()
	await until(func(): return life.officer.state == Officer.State.PATROL, 5.0)
	life.residents.frozen = true
	var soltys := _npc(&"soltys")
	life.residents._walkers[&"soltys"].position = Vector3(25, 0, -4.2)
	await wait(0.5)
	await ask("a", "stand", [soltys.position + Vector3(0, 0.05, 1.8), soltys.position + Vector3.UP * 1.3])
	_zul().opinion = { &"soltys": -2 }
	life.send_zul(a)
	await wait(0.3)
	check(str(await ask("a", "seen_hints")).contains("ma cię na oku"), "widac, ze sie gniewa")
	await ask("a", "tap", ["use"])
	await wait(0.3)
	check(life.quests.book.stage_of(&"posters") == QuestLog.Stage.FREE, "zly soltys nie da fuchy")
	life.day_cycle.host_night()
	check(_zul().opinion[&"soltys"] == -1, "noc lagodzi urazy")
	_zul().opinion = { &"soltys": 2 }
	_zul().money = 0
	life.send_zul(a)
	await wait(0.3)
	await ask("a", "tap", ["interact"])
	await expect("przyjaciel wciska pare groszy", func(): return _zul().money == 300, 2.0)
	await ask("a", "tap", ["interact"])
	await wait(0.3)
	check(_zul().money == 300, "raz dziennie")
	check(life.residents.bonus_for(_zul(), &"soltys", 900) == 250, "i doplaca do fuchy")
	var copy := ZulState.new()
	copy.from_dict(_zul().to_dict())
	check(copy.opinion == _zul().opinion, "opinia idzie z graczem")


func _test_dog() -> void:
	var life := _life()
	var dog := life.dog
	dog._calm = 0.0
	dog._left = 0.0
	await expect("Burek drepcze po podworku", func(): return dog._walker.position.distance_to(dog._home) > 1.0, 14.0)
	check(GuardDog.in_yard(dog._walker.position), "ale z niego nie wychodzi")
	dog._walker.stop()
	dog.next_escape = 0.0
	dog._left = 0.0
	await expect("ucieka na wies", func(): return dog.state == GuardDog.State.LOOSE, 2.0)
	await wait(0.3)
	check(await ask("a", "dog_state") == GuardDog.State.LOOSE, "gosc tez o tym wie")
	_zul().products = { &"sausage": 1 }
	_zul().money = 0
	life.send_zul(a)
	dog._walker.stop()
	dog._walker.position = Vector3(44, 0, -26)
	await wait(0.2)
	await ask("a", "stand", [Vector3(45, 0.05, -26), Vector3(44, 0.6, -26)])
	await ask("a", "ask_life", [{ "a": "feed" }])
	await expect("idzie za kielbasa", func(): return dog.state == GuardDog.State.FOLLOW, 2.0)
	await ask("a", "stand", [Vector3(51, 0.05, -26), Vector3(55, 1, -26)])
	await expect("a na podworku czeka znalezne", func(): return _zul().money == GuardDog.REWARD, 6.0)
	await until(func(): return dog.state == GuardDog.State.HOME, 5.0)
	dog._calm = 0.0
	await ask("a", "stand", [Vector3(40, 0.05, -26), Vector3(30, 1, -26)])
	check(dog.set_on(a), "poszczuty goni takze za plotem")
	_zul().empties = { &"can": 10 }
	await expect("i gryzie", func(): return _zul().empties_count() == 10 - GuardDog.LOSS, 8.0)


func _test_bells() -> void:
	var life := _life()
	var bells := life.bells
	check(Bells.angles(15.5).is_equal_approx(Vector2(3.5 / 12.0, 0.5) * TAU), "o 15:30 wskazowki sa na swoich miejscach")
	life.day_cycle.time = Train.seconds_at(15.0)
	await wait(0.2)
	check((bells._hour_hands[0].basis * Vector3.UP).is_equal_approx(Vector3.RIGHT) or (bells._hour_hands[0].basis * Vector3.UP).distance_to(Vector3.RIGHT) < 0.05, "a zegar na wiezy pokazuje te sama godzine")
	for house in life.scrap.lights.size():
		life.broadcast({ "a": "light", "h": house, "on": false })
		life.scrap._light_in[house] = INF
	_zul().blackout_left = 60.0
	_zul().opinion = {}
	var rope := bells.rope_point()
	await do_stand(rope + Vector3(1.4, 0.05 - rope.y, 0.6), rope)
	check(do_seen_hints().contains("Pociągnij za sznur"), "za sznur od dzwonu da sie pociagnac")
	await do_tap("interact")
	await expect("dzwon budzi tego, komu urwal sie film", func(): return not _zul().is_passed_out(), 2.0)
	check(not life.scrap.lights.has(false), "budzi wlascicieli domow")
	check(life.officer._wanted.has(1), "i dzielnicowego")
	check(life.local_zul().opinion.get(&"priest", 0) == -1, "a ksiadz to zapamieta")
	var rest: float = bells._rest
	life.request({ "a": "ring" })
	check(bells._rest <= rest, "drugi raz trzeba poczekac")


# --- Zlecenia -------------------------------------------------------------------

func do_npc_at(id: StringName) -> Vector3:
	return _npc(id).position


func do_dog_state() -> int:
	return _life().dog.state


func do_seen_hints() -> String:
	return str(me().hints)
