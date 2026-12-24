extends "res://tests/game/living_test.gd"
## Kurs PKS-em do miasta na dwoch kopiach gry: wsiadanie, jazda, kanar, miasto, powrot, wyjscie z gry i koniec dnia
## w polowie wycieczki. Uruchamia go tools/check.sh.

const TownRules := preload("res://scripts/gameplay/town_rules.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")

var _trip: BusTrip


func judge() -> void:
	label = "miasto"
	await _start_with_one()
	_trip = _life().trip
	_trip.inspector_chance = 0.0
	await _test_refusals()
	await _test_board()
	await _test_ride()
	await _test_town()
	await _test_rejoin()
	await _test_return()
	await _test_inspector()
	await _test_blackout()
	await _test_night()
	finish()


func _mine() -> ZulState:
	return _life().local_zul()


## Ta sama sekunda dnia u wszystkich.
func _set_time(time: float) -> void:
	_life().day_cycle.time = time
	_life().broadcast(_life().day_cycle._day_message())


func _door(place: Vector3) -> Vector3:
	return _life().bus.seat(place)


## Gosc staje przy drzwiach i naciska E.
func _enter(place: Vector3) -> void:
	var door := _door(place)
	await ask("a", "stand", [Vector3(door.x, 0.05, door.z + 1.2), door])
	await wait(0.2)
	await ask("a", "tap", ["interact"])


func _board_both(run: int) -> void:
	_set_time(Bus.stands(run).x + 0.5)
	await wait(0.3)
	await _enter(BusTrip.FRONT_DOOR)
	var door := _door(BusTrip.REAR_DOOR)
	await do_stand(Vector3(door.x, 0.05, door.z + 1.2), door)
	await do_ask_life({ "a": "bus", "f": true })
	await expect("oboje wsiadaja", func(): return not _zul().trip.is_empty() and not _mine().trip.is_empty(), 2.0)


func _test_refusals() -> void:
	var life := _life()
	_zul().money = 0
	_set_time(Bus.stands(1).x + 1.0)
	await wait(0.2)
	await _enter(BusTrip.FRONT_DOOR)
	await wait(0.2)
	check(_zul().trip.is_empty(), "wracajacy z miasta nikogo nie zabiera")
	_set_time(Bus.stands(0).x + 0.5)
	await wait(0.3)
	await _enter(BusTrip.FRONT_DOOR)
	await wait(0.2)
	check(_zul().trip.is_empty(), "bez pieniedzy nie ma biletu")
	var hints := str(await ask("a", "seen_hints"))
	check(hints.contains("Jedź do miasta"), "przy przednich drzwiach widac cene biletu %s" % hints)
	life.quests.hen_holder = a
	await ask("a", "ask_life", [{ "a": "bus", "f": true }])
	await wait(0.2)
	check(_zul().trip.is_empty(), "z kura nie wpuszczaja")
	life.quests.hen_holder = 0
	life.haul.rides = { 1: a }
	await ask("a", "ask_life", [{ "a": "bus", "f": true }])
	await wait(0.2)
	check(_zul().trip.is_empty(), "z nieprzytomnym w wozku tez nie")
	life.haul.rides = {}


func _test_board() -> void:
	_zul().money = 2000
	_zul().cart = true
	_zul().empties = { &"can": 40 }
	_set_time(Bus.stands(0).x + 0.5)
	await wait(0.3)
	await _enter(BusTrip.FRONT_DOOR)
	await expect("E przy przednich drzwiach kupuje bilet, a wozek placi za siebie", func(): return not _zul().trip.is_empty() and _zul().money == 1200, 2.0)
	await wait(0.3)
	check(await ask("a", "rides", [BusTrip.Stage.OUT]) == true, "gosc siedzi w autobusie")
	check(not _life().cart._carts.has(a), "a wozek jest w luku")
	check(str(await ask("a", "seen_hints")).contains("Wysiądź"), "poki stoi, mozna wysiasc")
	await ask("a", "tap", ["interact"])
	await expect("i wysiada", func(): return _zul().trip.is_empty(), 2.0)
	await wait(0.4)
	check(_life().cart._carts.has(a) and _life().world.player_of(a).global_position.z > Bus.LANE + Bus.HALF_WIDTH, "z wozkiem na poboczu")


func _test_ride() -> void:
	_zul().money = 2000
	await _board_both(0)
	check(_mine().money == 0 and not _mine().trip.t and _zul().trip.t, "tylem wsiada sie na gape")
	_set_time(Bus.stands(0).y + 2.5)
	await wait(0.3)
	var bus := _life().bus
	check(bus.speed > 5.0, "PKS jedzie")
	for player: Player in _life().world.players():
		check(player.global_position.distance_to(bus.seat(BusTrip.SEATS[player.slot], true)) < 0.4, "%s jedzie razem z nim" % player.display_name)
		check(not player.is_fallen(), "i nikt nie wpada pod wlasny autobus")
	check(await ask("a", "rides", [BusTrip.Stage.OUT]) == true, "u goscia tak samo")
	check(await ask("a", "other_offset") < 0.4, "gosc widzi obok kumpla")
	check(not _life().officer.sees_from(_life().officer.npc_body(), _life().officer._walker, _life().world.player_of(a), true), "dzielnicowy do srodka nie zaglada")


func _test_town() -> void:
	_set_time(Bus.ends(0) + 1.0)
	await expect("w miescie otwiera sie ekran", func(): return main.town_menu.is_open, 2.0)
	check(await ask("a", "ready_in_town") == true, "u goscia tez")
	check(_life().is_busy(a) and not _life().theft.can_be_robbed(a), "nikt go nie okradnie")
	var cans := _life().finale.crew_cans
	await ask("a", "ask_life", [{ "a": "town", "k": &"buyback" }])
	await expect("gosc staje w kolejce do skupu", func(): return _zul().trip.k == &"buyback", 2.0)
	await ask("a", "ask_life", [{ "a": "town", "k": &"sing" }])
	await wait(0.2)
	check(_zul().trip.k == &"buyback" and _zul().empties_count() == 40, "jedno na raz, a pieniadze na koncu")
	_set_time(_zul().trip.u + 0.1)
	await expect("i dostaje poltora raza wiecej", func(): return _zul().empties_count() == 0 and _zul().money == 1200 + 3000, 2.0)
	check(_life().finale.crew_cans == cans + 40, "puszki z miasta licza sie do wyborow")
	await wait(0.2)
	check(str(await ask("a", "town_speech")).contains("30,00"), "a na ekranie widac, ile wpadlo")
	_set_time(BusTrip.returns_at(0) - 10.0)
	await wait(0.2)
	await ask("a", "ask_life", [{ "a": "town", "k": &"sing" }])
	await wait(0.2)
	check(_zul().trip.k == &"", "tuz przed odjazdem jest za pozno")


func _test_rejoin() -> void:
	_set_time(Bus.ends(0) + 20.0)
	await ask("a", "rejoin")
	await expect("gosc wychodzi w polowie wycieczki", func(): return Net.players.size() == 1, 5.0)
	check(main.town_menu.is_open and _trip.stage(1) == BusTrip.Stage.TOWN, "gospodarzowi to nie przeszkadza")
	await expect("i wraca", func(): return peer_named("a") != 0 and peer_named("a") != a, 10.0)
	a = peer_named("a")
	await ask("a", "ready_in_town")
	_life().officer._calm = { a: 600.0, 1: 600.0 }
	check(_trip.stage(a) == BusTrip.Stage.TOWN and await ask("a", "in_town") == true and _zul().money == 4200, "prosto do miasta, z pieniedzmi")


func _test_return() -> void:
	_set_time(BusTrip.returns_at(0) + 4.0)
	await expect("ekran sie zamyka", func(): return not main.town_menu.is_open and not Player.menu_open, 2.0)
	check(await ask("a", "rides", [BusTrip.Stage.BACK]) == true, "gosc wraca przy oknie")
	_set_time(Bus.stands(1).x + 0.1)
	await expect("na przystanku wysiadaja oboje", func(): return _zul().trip.is_empty() and _mine().trip.is_empty(), 3.0)
	await wait(1.0)
	for player: Player in _life().world.players():
		var at := player.global_position
		check(at.z < -Bus.LANE - Bus.HALF_WIDTH and absf(at.x - Bus.STOP_X) < 6.0 and at.y < 0.3, "%s stoi po drugiej stronie drogi %s" % [player.display_name, str(at)])
	await ask("a", "walk", [PI, 0.5])
	await wait(0.3)
	check(_life().world.player_of(a).global_position.z > BusTrip.CURB.z + 0.5, "i moze isc dalej")


func _test_inspector() -> void:
	_trip.inspector_chance = 1.0
	_zul().money = 1000
	await _board_both(2)
	_mine().money = 100
	_zul().trip.t = false
	_zul().money = DayRules.fine(1) + 200
	_set_time(Bus.stands(2).y + 2.0)
	await expect("kanar daje mandat temu, kto ma czym placic", func(): return _zul().money == 200, 6.0)
	check(not _zul().trip.is_empty(), "i pozwala jechac dalej")
	await expect("a kto nie ma, ten wylatuje na pobocze", func(): return _mine().trip.is_empty() and me().is_fallen(), 2.0)
	check(_mine().money == 100, "ale z kieszeni nic mu nie znika")
	await until(func(): return not me().is_fallen(), 4.0)
	await wait(0.5)
	check(me().global_position.y < 0.6 and me().global_position.y > -1.0 and me().global_position.x > BusTrip.CHECK_X, "laduje na ziemi %s" % str(me().global_position))


## Gosc jest dalej w autobusie z poprzedniego testu.
func _test_blackout() -> void:
	_set_time(BusTrip.arrives_at(2) - 1.0)
	_zul().blackout_left = 0.5
	await expect("budzi sie w trasie", func(): return not _zul().is_passed_out(), 2.0)
	await wait(0.3)
	check(not _zul().trip.is_empty() and await ask("a", "stage") != BusTrip.Stage.HOME, "i jedzie dalej, a nie laduje w rowie")


func _test_night() -> void:
	var life := _life()
	_set_time(Bus.ends(2) + 5.0)
	await wait(0.2)
	_zul().money = 5000
	await ask("a", "ask_life", [{ "a": "town", "k": &"flask" }])
	await expect("gosc kupuje flaszke w miescie", func(): return _zul().trip.k == &"flask", 2.0)
	_set_time(_zul().trip.u + 0.1)
	await expect("i ma ja na wieczor", func(): return _zul().flask_halves == 2, 2.0)
	life.day_cycle.host_night()
	await expect("nowy dzien zaczyna juz we wsi", func(): return _zul().trip.is_empty(), 2.0)
	await wait(0.6)
	check(await ask("a", "in_town") == false and life.world.player_of(a).global_position.distance_to(BusTrip.CURB) < 5.0, "a nie na dworcu")
	check(_zul().hangover < 1.0 and _zul().flask_halves == 0, "po wypitej flaszce")
	_set_time(Bus.ends(0) + 5.0)
	_zul().trip = { "r": 0, "d": life.day, "t": true, "k": &"", "u": 0.0, "j": false }
	_zul().promile = 0.0
	_zul().sober_seconds = ZulState.SOBER_LIMIT
	await expect("za trzezwy w miescie tez wraca do wsi", func(): return _zul().trip.is_empty(), 2.0)


# --- Zlecenia -------------------------------------------------------------------

func do_stage() -> int:
	return _life().trip.stage(Net.local_id())


func do_in_town() -> bool:
	return main.town_menu.is_open


func do_town_speech() -> String:
	return main.town_menu._speech.text


## Kto wrocil do gry w polowie wycieczki, nie stoi na ziemi.
func do_ready_in_town() -> bool:
	return await until(func(): return me() != null and main.town_menu != null and main.town_menu.is_open, 10.0)


## Czy gracz siedzi na swoim miejscu na tym etapie drogi.
func do_rides(stage: BusTrip.Stage) -> bool:
	return await until(func(): return do_stage() == stage and me().global_position.distance_to(_life().bus.seat(BusTrip.SEATS[me().slot])) < 0.05, 2.0)


func do_other_offset() -> float:
	var other: Player = _life().world.player_of(1)
	return other.global_position.distance_to(_life().bus.seat(BusTrip.SEATS[other.slot], true))

