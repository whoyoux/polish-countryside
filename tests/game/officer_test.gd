extends "res://tests/game/life_test.gd"
## Dzielnicowy na trzech kopiach gry: obchod, picie na widoku, ucieczka, kryjowki, mandat, pusta kieszen
## i wyjscie w trakcie. Uruchamia go tools/check.sh.

const OfficerRules := preload("res://scripts/npc/officer_rules.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
## Laka obok zboza, daleko od domow. Dzielnicowy patrzy w strone +X, czyli na zboze.
const POST := Vector3(12, 0, 45)
const AHEAD := Vector3(17, 0.05, 45)
const IN_FIELD := Vector3(27, 0.05, 45)
const FAR := Vector3(-55, 0.05, 55)


func judge() -> void:
	label = "dzielnicowy"
	await start_with_two()
	await expect("dzielnicowy wychodzi na obchod", func(): return _officer()._walker != null, 3.0)
	await _test_patrol()
	await _test_ignores()
	await _test_fine()
	await _test_no_money()
	await _test_escape()
	await _test_hiding()
	await _test_shop_hides()
	await _test_leaving()
	finish()


func _officer() -> Officer:
	return _life().officer


func _zul(who: String) -> ZulState:
	return _life().zul_of(peer_named(who))


## Dzielnicowy na posterunku, `who` przed nim, reszta daleko. Nikt nic jeszcze nie zrobil.
func _set_up(who: String, at := AHEAD) -> void:
	for other: String in [_my_name(), "a", "b"]:
		if other != who:
			await ask(other, "stand", [FAR, FAR + Vector3.UP])
		_zul(other).promile = 1.0
		_zul(other).products = { &"harnol": 3 }
		_life().send_zul(peer_named(other))
	_post()
	await ask(who, "stand", [at, POST + Vector3.UP * 1.6])
	await wait(0.4)
	_post()


func _post() -> void:
	var officer := _officer()
	officer._drinking.clear()
	officer._notice.clear()
	officer._calm.clear()
	officer._set_state(Officer.State.PATROL, 0, 60.0)
	officer._walker.stop()
	officer._walker.position = POST
	officer._walker.yaw = PI / 2.0
	officer._look_yaw = PI / 2.0
	# Na przystanku rozglada sie na boki, a tu ma patrzec prosto.
	officer._left = Officer.PAUSE_SECONDS


func _is(state: Officer.State) -> bool:
	return _officer().state == state


func _everyone_sees(what: String) -> void:
	await wait(0.3)
	var mine := do_officer()
	for who: String in ["a", "b"]:
		var theirs: Dictionary = await ask(who, "officer")
		check(theirs.state == mine.state and theirs.target == mine.target and theirs.mark == mine.mark and theirs.at.distance_to(mine.at) < 1.5,
			"%s: %s widzi to samo %s" % [what, who, "" if theirs.state == mine.state else str([theirs, mine])])


func _test_patrol() -> void:
	for who: String in [_my_name(), "a", "b"]:
		await ask(who, "stand", [FAR, FAR + Vector3.UP])
	var officer := _officer()
	var lost := []
	for stop: Vector3 in Officer.ROUTE:
		var path: PackedVector3Array = _life().nav.path(FAR, stop)
		if path.is_empty() or path[-1].distance_to(stop) > 1.5:
			lost.append(stop)
	check(lost.is_empty(), "droga prowadzi do kazdego przystanku %s" % str(lost))
	var from := officer._walker.position
	var stop := officer._stop
	Engine.time_scale = 6.0
	await expect("chodzi po wsi", func(): return officer._walker.position.distance_to(from) > 8.0, 10.0)
	await expect("od przystanku do przystanku", func(): return officer._stop != stop, 10.0)
	Engine.time_scale = 1.0
	await _everyone_sees("obchod")


func _test_ignores() -> void:
	await _set_up("a")
	_zul("a").promile = OfficerRules.TOO_DRUNK - 0.2
	await wait(1.0)
	check(_is(Officer.State.PATROL), "lekko pijany nikomu nie wadzi")
	# Picie za plecami dzielnicowego.
	await _set_up("a", POST + Vector3(-6, 0.05, 0))
	await ask("a", "tap", ["drink"])
	await wait(1.0)
	check(_zul("a").products[&"harnol"] == 2 and _is(Officer.State.PATROL), "za plecami mozna pic")


func _test_fine() -> void:
	await _set_up("a")
	_zul("a").money = 2000
	_life().send_zul(peer_named("a"))
	await ask("a", "tap", ["drink"])
	await expect("picie na widoku: najpierw okrzyk", func(): return _is(Officer.State.SHOUT) and _officer().target == peer_named("a"), 3.0)
	check(_zul("a").money == 2000, "jeszcze bez mandatu")
	await _everyone_sees("okrzyk")
	check(not String(await ask("a", "subtitle")).is_empty(), "gracz slyszy okrzyk")
	check(await ask("b", "subtitle") == "", "a daleki gracz nie")
	var at := _officer()._walker.position
	check(at.distance_to(POST) < 0.1, "w czasie okrzyku dzielnicowy stoi")
	await expect("potem goni", func(): return _is(Officer.State.CHASE), 3.0)
	await expect("i wypisuje mandat", func(): return _is(Officer.State.TICKET), 5.0)
	check(_zul("a").money == 500, "mandat to 15 zl")
	await wait(0.2)
	check(await ask("a", "fined") == 1500, "gracz widzi kwote")
	var before: Vector3 = main.world.player_of(peer_named("a")).global_position
	await ask("a", "walk", [0.0, 0.4])
	check(main.world.player_of(peer_named("a")).global_position.distance_to(before) < 0.3, "przy wypisywaniu gracz stoi")
	await expect("potem wraca na obchod", func(): return _is(Officer.State.PATROL), 4.0)
	await ask("a", "tap", ["drink"])
	await wait(1.5)
	check(_is(Officer.State.PATROL) and _zul("a").money == 500, "i przez chwile daje spokoj")


func _test_no_money() -> void:
	await _set_up("b")
	_zul("b").money = 700
	await ask("b", "tap", ["drink"])
	await expect("biedny tez wpada", func(): return _is(Officer.State.TICKET), 9.0)
	check(_zul("b").money == 0 and _zul("b").warnings == 0, "mandat zabiera tyle, ile jest, i nie ma pouczenia")
	await _set_up("b")
	await ask("b", "tap", ["drink"])
	await expect("bez grosza jest dlugie pouczenie", func(): return _is(Officer.State.TICKET) and _officer()._left > Officer.TICKET_SECONDS, 9.0)
	check(_zul("b").money == 0 and _zul("b").warnings == 1, "zapisane jako pierwsze")
	# Za zygzaki sa same pouczenia, a trzecie to izba wytrzezwien.
	_zul("b").money = 5000
	for warning: int in [2, 3]:
		await _set_up("b")
		_zul("b").promile = OfficerRules.TOO_DRUNK + 0.5
		await expect("zbyt pijany tez wpada", func(): return _is(Officer.State.SHOUT) and _officer().target == peer_named("b"), 3.0)
		if warning == 2:
			await expect("i dostaje pouczenie", func(): return _is(Officer.State.TICKET) and _zul("b").warnings == 2, 6.0)
		else:
			await expect("trzecie pouczenie konczy sie w izbie", func(): return _zul("b").is_jailed(), 6.0)
	check(_zul("b").money == 5000, "za zygzaki sie nie placi")
	await wait(1.0)
	check(_is(Officer.State.PATROL), "a dzielnicowy wraca na obchod i nie goni nikogo w celi")
	_zul("b").jail_left = 0.0
	await wait(1.0)
	# Gospodarz nie idzie przez siec, wiec to osobna droga w kodzie.
	await _set_up(_my_name())
	_life().local_zul().money = 1600
	await tap("drink")
	await expect("gospodarz tez placi", func(): return _is(Officer.State.TICKET) and _life().local_zul().money == 100, 8.0)


func _test_escape() -> void:
	await _set_up("a")
	_zul("a").money = 1500
	await ask("a", "tap", ["drink"])
	await expect("dzielnicowy krzyczy", func(): return _is(Officer.State.SHOUT), 3.0)
	await expect("i goni", func(): return _is(Officer.State.CHASE), 3.0)
	# Uciekinier znika za stodola.
	await ask("a", "stand", [Vector3(-8, 0.05, 30), Vector3(-20, 1, 30)])
	await expect("szuka tam, gdzie go widzial", func(): return _is(Officer.State.SEARCH), 6.0)
	await _everyone_sees("szukanie")
	# Szuka jeszcze chwile i na pusto. Reszty nie ma po co czekac.
	await wait(1.0)
	check(_is(Officer.State.SEARCH), "rozglada sie i go nie widzi")
	_officer()._left = 0.1
	await expect("i odpuszcza", func(): return _is(Officer.State.PATROL), 8.0)
	check(_zul("a").money == 1500, "bez mandatu")
	check(_officer()._calm.has(peer_named("a")), "uciekinier ma chwile spokoju")


func _test_hiding() -> void:
	# Ten sam gracz w tym samym miejscu: stojacego widac, kucajacego w zbozu nie.
	await _set_up("a", IN_FIELD)
	await ask("a", "crouch", [true])
	await wait(0.4)
	_zul("a").promile = 3.0
	await wait(1.5)
	check(_is(Officer.State.PATROL), "kucajacego w zbozu nie widac")
	await ask("a", "crouch", [false])
	_officer()._left = Officer.PAUSE_SECONDS
	_officer()._look_yaw = PI / 2.0
	await expect("a stojacego tak", func(): return _is(Officer.State.SHOUT), 5.0)
	await expect("wiec go goni", func(): return _is(Officer.State.CHASE), 3.0)
	# Najpierw znika mu z oczu, a dopiero potem zmienia miejsce.
	await ask("a", "crouch", [true])
	await wait(0.3)
	await ask("a", "stand", [IN_FIELD + Vector3(8, 0, 6), IN_FIELD + Vector3(20, 0, 12)])
	await expect("ale w zbozu go gubi", func(): return _is(Officer.State.SEARCH), 8.0)
	# Szuka jeszcze chwile i na pusto. Reszty nie ma po co czekac.
	await wait(1.0)
	check(_is(Officer.State.SEARCH), "rozglada sie i go nie widzi")
	_officer()._left = 0.1
	await expect("i odpuszcza", func(): return _is(Officer.State.PATROL), 8.0)
	await ask("a", "crouch", [false])


func _test_shop_hides() -> void:
	await _set_up("b", MAGDA_FRONT)
	_officer()._walker.position = Vector3(-16.5, 0, -5)
	_officer()._look_yaw = PI
	_officer()._left = Officer.PAUSE_SECONDS
	_zul("b").promile = 3.0
	await wait(1.5)
	check(_is(Officer.State.PATROL), "w sklepie nikt nie sprawdza trzezwosci")


func _test_leaving() -> void:
	await _set_up("b")
	await ask("b", "tap", ["drink"])
	await expect("goni drugiego gracza", func(): return _is(Officer.State.SHOUT), 3.0)
	await ask("b", "rejoin")
	await expect("ktory wychodzi z gry", func(): return peer_named("b") == 0, 3.0)
	await expect("wiec dzielnicowy wraca na obchod", func(): return _is(Officer.State.PATROL), 1.0)
	await _set_up_alone("a")
	await expect("i goni nastepnego", func(): return _is(Officer.State.SHOUT), 4.0)
	await expect("drugi gracz wraca w trakcie", func(): return peer_named("b") != 0, 10.0)
	await ask("b", "ready")
	# Zatrzymany w pol kroku, zeby bylo co porownac.
	_officer()._set_state(Officer.State.SEARCH, peer_named("a"), 30.0)
	await _everyone_sees("po powrocie")
	_life().day_cycle.host_night()
	check(_is(Officer.State.PATROL), "noc konczy poscig")


## Jak _set_up, ale gdy "b" wlasnie wchodzi do gry.
func _set_up_alone(who: String) -> void:
	_post()
	_zul(who).promile = 3.0
	await ask(who, "stand", [AHEAD, POST + Vector3.UP * 1.6])


# --- Zlecenia -------------------------------------------------------------------

var _subtitle := ""
var _fined := 0


func do_ready() -> bool:
	var ready: bool = await super()
	if ready:
		_life().subtitle.connect(func(who: String, text: String): _subtitle = "%s: %s" % [who, text])
		_life().fined.connect(func(amount: int): _fined += amount)
	return ready


func do_subtitle() -> String:
	return _subtitle


func do_fined() -> int:
	return _fined


func do_crouch(on: bool) -> void:
	if on:
		press("crouch")
	else:
		let_go("crouch")


func do_officer() -> Dictionary:
	var officer := _officer()
	return { "state": officer.state, "target": officer.target, "mark": officer._mark.visible, "at": officer.npc_body().global_position }
