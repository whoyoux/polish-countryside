extends "res://tests/game/living_test.gd"
## To, co robi sie razem: melina, podwozka kumpla w wozku i skok we dwoch. Dwie kopie gry.
## Uruchamia go tools/check.sh.

const HOUSE := 0


func judge() -> void:
	label = "ekipa"
	await _start_with_one()
	await _test_den()
	await _test_haul()
	await _test_barrow()
	await _test_heist()
	await _test_wardrobe()
	finish()


func _mine() -> ZulState:
	return _life().local_zul()


func _test_den() -> void:
	var den := _life().den
	var at := den._center.global_position
	_zul().money = 2300
	_mine().money = 3000
	await ask("a", "stand", [at + Vector3(0, 0.05, 0), den.point_of(&"mattress") + Vector3.UP * 0.7])
	await wait(0.6)
	check(str(await ask("a", "seen_hints")).contains("Dorzuć się na materac"), "na materac mozna sie dorzucic")
	await ask("a", "tap", ["interact"])
	await expect("po piec zlotych", func(): return den.paid.get(&"mattress", 0) == Den.PAYMENT and _zul().money == 1800, 2.0)
	for i in 3:
		await ask("a", "ask_life", [{ "a": "den_pay", "k": &"mattress" }])
	await expect("uzbierany materac stoi", func(): return den.has(&"mattress") and _zul().money == 300, 2.0)
	await do_stand(at + Vector3(0.6, 0.05, 0.3), at)
	for i in 6:
		_life().request({ "a": "den_pay", "k": &"stash" })
	await wait(0.3)
	check(den.has(&"stash") and _mine().money == 0, "schowek kupuje kto inny")
	check((await ask("a", "den_paid")) == den.paid, "gosc widzi te same wplaty")
	_zul().empties = { &"can": 7 }
	_zul().scrap = { &"battery": 1 }
	_zul().stolen_scrap = { &"battery": 1 }
	await ask("a", "ask_life", [{ "a": "den_put" }])
	await expect("puszki i zlom ida do schowka", func(): return den.stash_count() == 8 and _zul().empties_count() == 0 and _zul().scrap.is_empty(), 2.0)
	_life().request({ "a": "den_get" })
	check(_mine().empties_count() == 7 and _mine().scrap.has(&"battery"), "wyjac moze je kazdy")
	check(_mine().stolen_scrap.is_empty() and den.stash_count() == 0, "a zlom juz nie jest kradziony")
	den.paid[&"stove"] = Den.GEAR[&"stove"]["price"]
	_zul().products = { &"sausage": 1 }
	_zul().hunger = 90.0
	_zul().hangover = 80.0
	await ask("a", "ask_life", [{ "a": "den_cook" }])
	await expect("piecyk karmi i leczy", func(): return _zul().hunger < 2.0 and _zul().hangover <= 30.0, 2.0)
	await do_stand(at + Vector3(0, 0.05, -20), at)
	_life().day_cycle.host_night()
	check(is_equal_approx(_zul().hangover, 50.0) and is_equal_approx(_mine().hangover, 100.0), "na materacu kac jest o polowe mniejszy")
	_zul().hangover = 0.0
	_mine().hangover = 0.0


func _test_haul() -> void:
	var life := _life()
	var den := life.den
	var start := Vector3(-14, 0.05, 45)
	_mine().promile = 1.0
	_mine().empties = {}
	_mine().scrap = {}
	_mine().cart = true
	_zul().empties = { &"can": 10 }
	_zul().promile = 1.0
	_zul().blackout_left = 6.0
	life.send_zul(a)
	await ask("a", "stand", [start, start + Vector3(0, 1, -5)])
	await do_stand(start + Vector3(0, 0, 2.2), start + Vector3.UP * 0.95)
	check(do_seen_hints().contains("Wrzuć do wózka: a"), "nieprzytomnego da sie wrzucic do wozka")
	await do_tap("interact")
	await expect("i jedzie", func(): return life.haul.rides.get(a, 0) == Net.local_id(), 2.0)
	await do_walk(0.0, 0.8)
	await wait(0.4)
	var rider := main.world.player_of(a) as Player
	check(rider.global_position.distance_to(life.cart.place_of(Net.local_id())) < 1.6, "razem z wozkiem (%.1f m)" % rider.global_position.distance_to(life.cart.place_of(Net.local_id())))
	var at := den._center.global_position
	await do_stand(at + Vector3(0, 0.05, 0.6), at + Vector3(0, 1.6, -6))
	await wait(0.4)
	check(_zul().is_passed_out(), "w wozku spi dalej")
	life.request({ "a": "haul_drop" })
	await expect("wylozony budzi sie w melinie", func(): return not _zul().is_passed_out(), 6.0)
	await wait(0.4)
	check(den.is_inside(rider.global_position) and _zul().empties_count() == 10, "na miejscu i z calym dobytkiem")
	_mine().cart = false


func _test_barrow() -> void:
	var life := _life()
	var barrow := life.barrow
	check(not barrow.exists, "bez szczescia na zlomowisku nie ma taczki")
	barrow._send(true, false, 0, Barrow.YARD, Barrow.YARD_YAW)
	_mine().promile = 1.0
	_mine().cart = false
	life.officer._calm = { a: 600.0, 1: 600.0 }
	await do_stand(Barrow.YARD + Vector3(1.3, 0.05, 1.3), Barrow.YARD + Vector3.UP * 0.5)
	check(do_seen_hints().contains("Zwiń taczkę"), "taczke ze zlomowiska da sie zwinac")
	await do_tap("interact")
	await expect("i jest kradziona", func(): return barrow.is_hot(1), 2.0)
	var start := Vector3(-14, 0.05, 45)
	_zul().empties = { &"can": 10 }
	_zul().promile = 1.0
	_zul().blackout_left = 6.0
	life.send_zul(a)
	await ask("a", "stand", [start, start + Vector3(0, 1, -5)])
	await do_stand(start + Vector3(0, 0, 2.4), start + Vector3.UP * 0.95)
	check(do_seen_hints().contains("Załaduj na taczkę: a"), "lezacego da sie na nia zaladowac")
	await do_tap("interact")
	await expect("i jedzie", func(): return life.haul.rides.get(a, 0) == 1, 2.0)
	await do_walk(0.0, 0.8)
	await wait(0.4)
	var rider := main.world.player_of(a) as Player
	check(rider.global_position.distance_to(barrow.place_of(1)) < 1.6, "razem z taczka")
	var there: Vector3 = await ask("a", "barrow_at")
	check(there.distance_to(barrow.place_of(1)) < 0.5, "pasazer widzi ja w tym samym miejscu")
	var at := life.den._center.global_position
	await do_stand(at + Vector3(0, 0.05, 0.6), at + Vector3(0, 1.6, -6))
	await wait(0.4)
	life.request({ "a": "haul_drop" })
	await expect("w melinie sie budzi", func(): return not _zul().is_passed_out(), 6.0)
	await wait(0.4)
	check(life.den.is_inside(rider.global_position) and _zul().empties_count() == 10, "z calym dobytkiem")
	life.request({ "a": "barrow_put" })
	check(barrow.holder == 0 and life.den.is_inside(barrow.at), "a taczka zostaje w melinie")
	await _test_sleeper()
	life.officer._calm.erase(1)
	life.request({ "a": "barrow_take" })
	await do_stand(Vector3(34, 0.05, 0), Vector3(30, 1, 0))
	barrow._send(true, true, 1, barrow.at, 0.0)
	_mine().promile = 1.0
	life.officer._walker.stop()
	life.officer._walker.position = Vector3(30, 0, 0)
	life.officer._walker.yaw = PI / 2.0
	await expect("dzielnicowy zabiera kradziona taczke", func(): return not barrow.exists, 8.0)
	life.officer._calm = { a: 600.0, 1: 600.0 }
	await until(func(): return life.officer.state == Officer.State.PATROL, 8.0)


## Nieprzytomnego na widoku dzielnicowy zabiera do izby, nawet gdy szedl wlasnie sprawdzic cos innego.
func _test_sleeper() -> void:
	var life := _life()
	await until(func(): return life.officer.state == Officer.State.PATROL, 5.0)
	_zul().promile = 1.0
	_zul().blackout_left = 14.0
	life.send_zul(a)
	await ask("a", "stand", [Vector3(26, 0.05, 0), Vector3(30, 1, 0)])
	life.officer._walker.stop()
	life.officer._walker.position = Vector3(31, 0, 0)
	life.officer._walker.yaw = -PI / 2.0
	life.officer._left = 2.0
	life.officer._look_yaw = -PI / 2.0
	life.officer._tip = Barrow.YARD
	life.officer._calm.erase(a)
	await expect("a lezacego na drodze zabiera do izby", func(): return _zul().is_jailed(), 8.0)
	_zul().jail_left = 0.1
	await until(func(): return not _zul().is_jailed(), 3.0)
	life.officer._calm = { a: 600.0, 1: 600.0 }


func do_barrow_at() -> Vector3:
	return _life().barrow.place_of(1)


func _test_heist() -> void:
	var life := _life()
	var house := life.scrap.house_node(HOUSE)
	life.scrap.lights[HOUSE] = true
	life.scrap._light_in[HOUSE] = INF
	_zul().scrap = {}
	_zul().stolen_scrap = {}
	var door := house.global_transform * Heist.DOOR
	await do_stand(door + house.global_basis.z * 1.2 + Vector3.UP * 0.05, house.global_transform * Vector3(0, 1.3, 4.05))
	check(do_seen_hints().contains("Zapukaj"), "do drzwi da sie zapukac")
	await do_tap("interact")
	check(life.heist.talks.get(HOUSE, 0) == Net.local_id(), "wlasciciel wychodzi pogadac")
	var spot := -1
	for i in life.scrap.spots.size():
		if life.scrap.house_of(i) == HOUSE:
			spot = i
	life.broadcast({ "a": "scrap_spot", "i": spot, "k": &"pipe" })
	await ask("a", "stand", [life.scrap._nodes[spot].global_position + Vector3(0, 0.05, 1), life.scrap._nodes[spot].global_position])
	await ask("a", "ask_life", [{ "a": "scrap", "i": spot }])
	await expect("drugi bierze zlom, choc swieci sie swiatlo", func(): return _zul().scrap.has(&"pipe"), 2.0)
	check(not life.scrap.is_chasing(HOUSE), "a zagadany go nie goni")
	var window := house.global_transform * Heist.WINDOW
	await ask("a", "stand", [Vector3(window.x, 0.05, window.z) - house.global_basis.z * 1.0, window])
	await wait(0.3)
	check(str(await ask("a", "seen_hints")).contains("Wynieś kaloryfer"), "z tylu jest okno z kaloryferem")
	await ask("a", "tap", ["interact"])
	await expect("kaloryfer wychodzi oknem", func(): return _zul().stolen_scrap.has(&"radiator") and life.heist.emptied.has(HOUSE), 2.0)
	await do_stand(door + house.global_basis.z * 9.0 + Vector3.UP * 0.05, door)
	await expect("koniec rozmowy, a zlodziej dalej pod domem: pogon", func(): return life.scrap.is_chasing(HOUSE), 2.0)


func _test_wardrobe() -> void:
	var life := _life()
	var wardrobe := life.wardrobe
	check(str(Wear.clean([&"pot", &"cone", &"nose", &"glowa"])) == str([&"pot", &"nose"]), "jedna rzecz na jedno miejsce, a nieznane odpadaja")
	check(Wear.owned().is_empty(), "szafa jest na poczatku pusta")
	await do_stand(Wardrobe.FRIDGE + Vector3(0, -0.95, 1.6), Wardrobe.FRIDGE)
	check(do_seen_hints().contains("Zajrzyj do lodówki"), "na wysypisku jest lodowka")
	await do_tap("interact")
	check(Wear.owned().size() == 1 and Wear.worn() == Wear.owned(), "a w niej ciuch, od razu zalozony")
	await do_tap("interact")
	check(Wear.owned().size() == 1, "raz dziennie")
	await expect("gosc widzi go na postaci", func(): return main.world.player_of(1).worn == Wear.worn(), 3.0)
	check(await ask("a", "worn_by", [1]) == Wear.worn(), "tak samo u siebie")
	_zul().money = Wardrobe.PARCEL_PRICE
	var mirror := wardrobe._mirror.global_position + Vector3.UP * 1.1
	await ask("a", "stand", [life.den._center.global_transform * (Wardrobe.MIRROR + Vector3(1.5, 0.05, 0)), mirror])
	await wait(0.3)
	check(str(await ask("a", "seen_hints")).contains("Przebierz się"), "w melinie jest lustro")
	await ask("a", "ask_life", [{ "a": "wear_parcel" }])
	await expect("paczka z lumpeksu kosztuje", func(): return _zul().money == 0, 2.0)
	await expect("a gospodarz widzi, co z niej wyszlo", func(): return (main.world.player_of(a) as Player).worn.size() == 1, 4.0)
	var skeleton := (main.world.player_of(a) as Player).model_root.get_child(0).get_node("Rig/Skeleton3D")
	check(skeleton.find_children("Wear_*", "BoneAttachment3D", false, false).size() == 1, "na postaci goscia")


func do_worn_by(peer: int) -> Array:
	return (main.world.player_of(peer) as Player).worn


func do_den_paid() -> Dictionary:
	return _life().den.paid
