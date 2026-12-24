extends "res://tests/game/life_test.gd"
## Mietek zlodziej, pouczenia i izba wytrzezwien, pies i ksiadz, na trzech kopiach gry.
## Uruchamia go tools/check.sh.

const Grab := preload("res://scripts/theft/grab.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
## Pusta laka. Okradany patrzy na polnoc, a Mietek zaczyna za jego plecami.
const VICTIM_AT := Vector3(0, 0.05, 54)
const BEHIND := Vector3(0, 0, 60)

var a := 0
var b := 0


func judge() -> void:
	label = "prawo"
	await _start()
	await _test_rival_steals()
	await _test_rival_spotted()
	await _test_rival_robs_asleep()
	await _test_warnings()
	await _test_bail()
	await _test_window()
	await _test_jail_after_rejoin()
	await _test_dog()
	await _test_vow()
	finish()


func _start() -> void:
	await start_with_two()
	a = peer_named("a")
	b = peer_named("b")
	await until(func(): return _life().rival._walker != null, 3.0)


func _zul(peer: int) -> ZulState:
	return _life().zul_of(peer)


func _set_up_rival(cans: int, look_at: Vector3) -> void:
	for who: String in [_my_name(), "b"]:
		await ask(who, "stand", [VICTIM_AT + Vector3(9, 0, 1 if who == "b" else 0), VICTIM_AT + Vector3(30, 1, 0)])
	_zul(a).empties = { &"can": cans }
	_life().send_zul(a)
	await ask("a", "stand", [VICTIM_AT, look_at])
	await ask("a", "forget_guard")
	do_forget_guard()
	await wait(0.3)
	var rival := _life().rival
	rival.cans = 0
	rival._walker.stop()
	rival._walker.position = BEHIND
	rival._set_state(Rival.State.WALK)
	rival.next_theft = 0.0


func _test_rival_steals() -> void:
	var rival := _life().rival
	await _set_up_rival(10, Vector3(0, 1.6, 40))
	await expect("Mietek siega do reklamowki od tylu", func(): return rival.state == Rival.State.STEAL and _life().theft.is_busy(a), 6.0)
	check(await ask("a", "warned") == true, "okradany dostaje ostrzezenie")
	await ask("a", "click", [Grab.Result.SAVED])
	await expect("klikniecie ratuje puszki, a Mietek ucieka", func(): return rival.state == Rival.State.FLEE and rival.cans == 0 and _zul(a).empties_count() == 10, 2.0)
	await _set_up_rival(10, Vector3(0, 1.6, 40))
	await expect("Mietek probuje znowu", func(): return rival.state == Rival.State.STEAL, 6.0)
	await expect("kto nie kliknie, traci trzy puszki", func(): return rival.cans == 3 and _zul(a).empties_count() == 7, 5.0)
	await wait(0.3)
	check(rival.can_fight() and rival.state == Rival.State.FLEE, "lup da sie odbic w pojedynku")


func _test_rival_spotted() -> void:
	var rival := _life().rival
	await _set_up_rival(10, Vector3(0, 1.6, 40))
	await until(func(): return rival.state == Rival.State.SNEAK, 2.0)
	check(rival.state == Rival.State.SNEAK, "Mietek sie skrada")
	await ask("a", "stand", [VICTIM_AT, BEHIND + Vector3.UP])
	await expect("zauwazony po chwili ucieka", func(): return rival.state == Rival.State.FLEE, 3.0)
	check(_zul(a).empties_count() == 10 and rival.cans == 0, "z niczym")


func _test_rival_robs_asleep() -> void:
	var rival := _life().rival
	await _set_up_rival(10, BEHIND + Vector3.UP)
	_zul(a).blackout_left = 9.0
	_life().send_zul(a)
	await expect("nieprzytomnemu zabiera polowe", func(): return rival.cans == 5 and _zul(a).empties_count() == 5, 7.0)
	rival.next_theft = INF
	await expect("a po pobudce nic wiecej nie ginie", func(): return not _zul(a).is_passed_out() and _zul(a).empties_count() == 5, 10.0)
	_zul(a).promile = 1.0


func _test_warnings() -> void:
	var station := _life().station
	check(not station.warn(a) and not station.warn(a, &"drinking"), "dwa pouczenia to jeszcze nie izba")
	await wait(0.3)
	check((await ask("a", "zul")).warnings == 2, "gosc widzi, ze ma dwa")
	_life().day_cycle.host_night()
	check(_zul(a).warnings == 0, "noc zeruje pouczenia")
	_zul(a).promile = 1.0
	station.warn(a)
	station.warn(a)
	check(station.warn(a), "trzecie jednego dnia konczy sie izba")
	await expect("gosc laduje w celi", func(): return _in_cell(a), 2.0)
	check(_zul(a).jail_left > 295.0, "na 5 minut")
	var cans := _zul(a).empties_count()
	_zul(a).products = { &"harnol": 1 }
	await ask("a", "ask_life", [{ "a": "consume", "p": &"harnol" }])
	await wait(0.2)
	check(_zul(a).products.get(&"harnol", 0) == 1 and str(await ask("a", "hints")) == "[]", "w izbie nic nie da sie zrobic")
	await ask("a", "walk", [0.0, 1.0])
	check(_in_cell(a), "ani z niej wyjsc")
	await do_stand(main.world.player_of(a).global_position + Vector3(0, 0, -3), main.world.player_of(a).global_position)
	_life().request({ "a": "theft", "o": a })
	await wait(0.2)
	check(_zul(a).empties_count() == cans and not _life().is_busy(a), "ale tez nikt go tam nie okradnie")
	_zul(a).jail_left = 0.3
	await expect("po odsiadce wychodzi przed komisariat", func(): return _at_exit(a), 3.0)


func _test_bail() -> void:
	_life().station.lock_up(a)
	await expect("cela znowu zajeta", func(): return _in_cell(a), 2.0)
	var desk: Vector3 = _life().station._desk.global_position
	_zul(b).money = 0
	await ask("b", "stand", [desk + Vector3(0, 0.05, 0), _life().station._desk.to_global(Vector3(0, 0.9, -0.8))])
	await wait(0.6)
	check(String(await ask("b", "hints")).contains("Wykup z izby: a"), "kumpel moze go wykupic")
	await ask("b", "tap", ["interact"])
	await wait(0.3)
	check(_zul(a).is_jailed(), "ale nie za darmo")
	_zul(b).money = DayRules.bail(_life().day) + 100
	await ask("b", "tap", ["interact"])
	await expect("kaucja wypuszcza od razu", func(): return _at_exit(a) and _zul(b).money == 100, 3.0)


func _test_window() -> void:
	var station := _life().station
	var officer := _life().officer
	var under: Vector3 = station._cell.global_transform * Station.UNDER_WINDOW + Vector3.UP * 0.05
	var window: Vector3 = station._cell.global_transform * Station.WINDOW
	var path := _life().nav.path(Vector3(0, 0, 1), Vector3(under.x, 0, under.z))
	check(not path.is_empty() and path[-1].distance_to(Vector3(under.x, 0, under.z)) < 1.0, "pod okienko celi da sie dojsc z drogi")
	officer._walker.position = Vector3(-56, 0, 0)
	station.lock_up(a)
	await expect("zamkniety czeka na kumpli", func(): return _in_cell(a), 2.0)
	await ask("b", "stand", [under, window])
	await wait(0.4)
	check(String(await ask("b", "hints")).contains("Wyciągnij przez okno: a"), "pod oknem da sie go ciagnac")
	await ask("b", "tap", ["interact"])
	await expect("kumpel ciagnie", func(): return station.pullers == [b] and station.pulled == a, 2.0)
	await ask("b", "stand", [under + Vector3(12, 0, 0), window])
	await expect("kto odejdzie, ten puszcza", func(): return station.pulled == 0 and _zul(a).is_jailed(), 2.0)
	check(Station.pull_chance(1) <= 0.1 and Station.pull_chance(3) < 0.2, "szansa jest bardzo mala")
	await ask("b", "stand", [under, window])
	await ask("b", "ask_life", [{ "a": "cell_window", "o": a }])
	await wait(0.2)
	check(station.pulled == 0, "druga proba dopiero po chwili")
	station._pull_rest = 0.0
	await ask("b", "ask_life", [{ "a": "cell_window", "o": a }])
	await expect("a potem znowu mozna", func(): return station.pulled == a, 2.0)
	station._pulled_out()
	await expect("wyciagniety laduje pod oknem", func(): return not _zul(a).is_jailed() and main.world.player_of(a).global_position.distance_to(under) < 1.5, 2.0)
	check(officer._wanted.has(a), "ale dzielnicowy go szuka")
	officer._wanted.clear()
	officer._tip = Vector3.INF
	station.lock_up(a)
	station._pull_rest = 0.0
	await expect("wraca do celi", func(): return _in_cell(a), 2.0)
	await ask("b", "stand", [under, window])
	await ask("b", "ask_life", [{ "a": "cell_window", "o": a }])
	await expect("ciagna znowu", func(): return station.pulled == a, 2.0)
	officer._walker.position = Vector3(under.x + 3.0, 0, under.z)
	officer._walker.yaw = -PI / 2.0
	await expect("przylapany kumpel laduje w tej samej celi", func(): return _in_cell(a) and _in_cell(b) and _zul(b).is_jailed(), 3.0)
	for peer: int in [a, b]:
		_zul(peer).jail_left = 0.1
	await expect("i obaj wychodza po odsiadce", func(): return _at_exit(a) and _at_exit(b), 3.0)
	officer._walker.position = Vector3(-56, 0, 0)


func _test_jail_after_rejoin() -> void:
	_life().station.lock_up(b)
	await expect("drugi gosc w celi", func(): return _in_cell(b), 2.0)
	await ask("b", "rejoin")
	await until(func(): return peer_named("b") == 0, 3.0)
	await until(func(): return peer_named("b") != 0, 10.0)
	b = peer_named("b")
	await ask("b", "ready")
	await expect("wyjscie z gry nie skraca odsiadki", func(): return _in_cell(b) and _zul(b).jail_left > 200.0, 4.0)
	_zul(b).jail_left = 0.1
	await until(func(): return _at_exit(b), 3.0)


func _test_dog() -> void:
	var dog := _life().dog
	var yard := 0
	for node: Node3D in _life().spot_nodes:
		yard += 1 if GuardDog.in_yard(node.global_position) else 0
	check(yard >= 9, "u psa jest duzo miejsc na puszki (%d)" % yard)
	_zul(a).empties = { &"can": 10 }
	_zul(a).products = {}
	# Nie spi i nie wloczy sie, bo wtedy slyszy inaczej.
	dog._set_state(GuardDog.State.HOME)
	dog._left = 1000.0
	dog._walker.stop()
	dog._walker.position = dog._home
	await ask("a", "stand", [Vector3(56, 0.05, -23), Vector3(56, 1, -30)])
	await expect("Burek rzuca sie na intruza", func(): return dog.state == GuardDog.State.CHASE, 2.0)
	await expect("i zlapany gubi puszki", func(): return _zul(a).empties_count() == 5, 4.0)
	# Ucieczka za plot.
	dog._calm = 0.0
	dog._walker.position = Vector3(49, 0, -31)
	await expect("intruz dalej tam stoi, wiec znowu", func(): return dog.state == GuardDog.State.CHASE, 6.0)
	await ask("a", "stand", [Vector3(44, 0.05, -28), Vector3(40, 1, -28)])
	await expect("za plotem Burek odpuszcza", func(): return dog.state != GuardDog.State.CHASE, 2.0)
	check(_zul(a).empties_count() == 5, "i nic nie ginie")
	# Kielbasa.
	dog._walker.position = dog._home
	_zul(a).products = { &"sausage": 1 }
	_life().send_zul(a)
	await ask("a", "stand", [dog._home + Vector3(0, 0.05, 2.0), dog._home + Vector3.UP * 0.6])
	await ask("a", "ask_life", [{ "a": "feed" }])
	await expect("kielbasa go uspokaja", func(): return dog._calm > 80.0 and not _zul(a).products.has(&"sausage"), 2.0)
	await wait(1.0)
	check(dog.state != GuardDog.State.CHASE, "i mozna zbierac")


func _test_vow() -> void:
	var priest: Vector3 = _life().vow._priest.global_position
	var pay := DayRules.vow_pay(_life().day)
	_zul(a).promile = 0.0
	_zul(a).sober_seconds = 0.0
	_zul(a).money = 0
	_life().send_zul(a)
	await ask("a", "stand", [priest + Vector3(0, 0.05, 1.8), priest + Vector3.UP * 1.3])
	await wait(0.3)
	await ask("a", "tap", ["interact"])
	await wait(0.2)
	check(_zul(a).vow_pay == 0 and String(await ask("a", "hints")).contains("Przysięgnij"), "ksiadz najpierw proponuje")
	await ask("a", "tap", ["interact"])
	await expect("druga rozmowa to przysiega", func(): return _zul(a).vow_pay == pay, 2.0)
	_zul(a).vow_left = 0.1
	await expect("trzezwy dotrzymuje umowy", func(): return _zul(a).vow_is_kept(), 2.0)
	await wait(0.6)
	await ask("a", "tap", ["interact"])
	await expect("i dostaje pieniadze", func(): return _zul(a).money == pay, 2.0)
	check(not _zul(a).take_vow(pay), "druga umowa dopiero jutro")
	_zul(a).vow_used = false
	_zul(a).take_vow(pay)
	_zul(a).products = { &"harnol": 1 }
	await ask("a", "ask_life", [{ "a": "consume", "p": &"harnol" }])
	await expect("lyk piwa zrywa umowe", func(): return _zul(a).vow_pay == 0 and _zul(a).money == pay, 2.0)


func _in_cell(peer: int) -> bool:
	return main.world.player_of(peer).global_position.distance_to(_life().station._cell.global_position) < 2.5


func _at_exit(peer: int) -> bool:
	return not _zul(peer).is_jailed() and main.world.player_of(peer).global_position.distance_to(_life().station._exit.global_position) < 1.5


# --- Zlecenia -------------------------------------------------------------------

func do_hints() -> String:
	return str(me().hints)


func do_forget_guard() -> void:
	_life().theft._guard.clear()


func do_warned(seconds := 2.0) -> bool:
	return await until(func(): return main.theft_hud.is_shown(), seconds)


func do_click(result: Grab.Result) -> void:
	await until(func():
		var grab := _life().theft.grab
		return grab == null or (grab._time > Grab.GRACE + 0.1 and Grab.judge(grab.marker, grab.zone) == result), 4.0)
	await tap("use")
