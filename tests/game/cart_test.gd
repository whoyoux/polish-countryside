extends "res://tests/game/law_test.gd"
## Wozek na trzech kopiach gry: zakup, kradziez przez gracza i przez Mietka, odbicie i konfiskata.
## Uruchamia go tools/check.sh.


func judge() -> void:
	label = "wozek"
	await _start()
	await _test_cart()
	await _test_cart_stolen()
	await _test_rival_takes_cart()
	await _test_confiscation()
	finish()


func _test_cart() -> void:
	var shop: Vector3 = _life().cart._shop.global_position
	_zul(a).money = Cart.PRICE - 1
	await ask("a", "stand", [shop + Vector3(1.6, 0.05, 0), shop + Vector3.UP * 0.6])
	await wait(0.6)
	check(String(await ask("a", "hints")).contains("Kup wózek"), "w skupie zlomu stoi wozek")
	await ask("a", "tap", ["interact"])
	await wait(0.3)
	check(not _zul(a).cart, "na kredyt go nie dostanie")
	_zul(a).money = Cart.PRICE
	await ask("a", "tap", ["interact"])
	await expect("gosc kupuje wozek", func(): return _zul(a).cart and _zul(a).money == 0, 2.0)
	await wait(0.4)
	check(await ask("b", "carts") == 1 and _life().cart._carts.has(a), "wszyscy widza, jak go pcha")
	_zul(a).empties = { &"can": 79 }
	check(_zul(a).collect(&"can") and not _zul(a).collect(&"can"), "miesci sie 80 puszek")
	_zul(a).empties = {}


func _test_cart_stolen() -> void:
	await _set_up_rival(50, Vector3(0, 1.6, 40))
	_life().rival.next_theft = INF
	_life().rival._walker.position = Vector3(-50, 0, 50)
	_zul(b).empties = {}
	_life().send_zul(b)
	await ask("b", "stand", [VICTIM_AT + Vector3(1.3, 0, 0.6), VICTIM_AT + Vector3(0, 0.55, -0.95)])
	await wait(0.4)
	check(String(await ask("b", "hints")).contains("Ukradnij wózek: a"), "z boku da sie siegnac po wozek")
	await ask("b", "tap", ["interact"])
	check(await ask("a", "warned") == true, "wlasciciel dostaje ostrzezenie")
	await ask("a", "click", [Grab.Result.SAVED])
	await wait(0.4)
	check(_zul(a).cart and not _zul(b).cart and _zul(a).empties_count() == 50, "i broni wozka")
	await ask("b", "forget_guard")
	do_forget_guard()
	await ask("b", "tap", ["interact"])
	await expect("kto nie kliknie, traci wozek z nadmiarem", func(): return _zul(b).cart and not _zul(a).cart and _zul(b).empties_count() == 30 and _zul(a).empties_count() == 20, 5.0)
	await wait(0.4)
	check(await ask("a", "carts") == 1 and _life().cart._carts.has(b), "wszyscy widza wozek u zlodzieja")


func _test_rival_takes_cart() -> void:
	var rival := _life().rival
	_zul(b).cart = false
	_zul(b).empties = {}
	_zul(a).cart = true
	await _set_up_rival(30, BEHIND + Vector3.UP)
	_zul(a).scrap = { &"radiator": 3 }
	_zul(a).blackout_left = 9.0
	_life().send_zul(a)
	await expect("Mietek zabiera nieprzytomnemu wozek", func(): return rival.cart and not _zul(a).cart and rival.cans == 10, 7.0)
	rival.next_theft = INF
	await wait(0.3)
	check(await ask("b", "carts") == 1, "i wszyscy widza, jak go pcha")
	await until(func(): return not _zul(a).is_passed_out(), 10.0)
	_zul(a).promile = 1.0
	rival._set_state(Rival.State.TIRED, 60.0)
	rival._walker.stop()
	await ask("a", "stand", [rival._walker.position + Vector3(1.2, 0.05, 0), rival._walker.position + Vector3.UP])
	await wait(0.5)
	await ask("a", "ask_life", [{ "a": "duel" }])
	await until(func(): return rival.state == Rival.State.DUEL, 2.0)
	await ask("a", "win_duel")
	await expect("w pojedynku da sie go odbic", func(): return _zul(a).cart and not rival.cart and rival.cans == 0, 3.0)
	check(_zul(a).scrap.get(&"radiator", 0) == 3, "razem ze zlomem")


func _test_confiscation() -> void:
	var officer := _life().officer
	_zul(a).empties = {}
	_zul(a).scrap = { &"pot": 1 }
	_zul(a).stolen_scrap = {}
	_life().send_zul(a)
	await ask("b", "stand", [Vector3(-55, 0.05, 55), Vector3(-55, 1, 60)])
	await do_stand(Vector3(-55, 0.05, 53), Vector3(-60, 1, 53))
	await ask("a", "stand", [Vector3(17, 0.05, 45), Vector3(12, 1.6, 45)])
	officer._calm.clear()
	officer._set_state(Officer.State.PATROL)
	officer._walker.position = Vector3(12, 0, 45)
	officer._look_yaw = PI / 2.0
	officer._left = Officer.PAUSE_SECONDS
	await wait(1.0)
	check(officer.state == Officer.State.PATROL, "znaleziony zlom nie jest przestepstwem")
	_zul(a).add_scrap(&"gutter", true)
	officer._look_yaw = PI / 2.0
	officer._left = Officer.PAUSE_SECONDS
	await expect("skradziona rynna juz tak", func(): return officer.state == Officer.State.SHOUT, 4.0)
	check(_zul(a).cart, "jest jeszcze czas uciec")
	await expect("zlapany traci rynne i wozek", func(): return not _zul(a).cart and _zul(a).scrap == { &"pot": 1 }, 8.0)
	await wait(0.2)
	check(await ask("b", "carts") == 0, "wozka juz nikt nie widzi")


# --- Zlecenia -------------------------------------------------------------------

func do_win_duel() -> void:
	if await until(func(): return _life().rival.duel != null, 2.0):
		_life().rival._finish_duel(true)


func do_carts() -> int:
	return _life().cart._carts.size()
