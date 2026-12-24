extends "res://tests/game/living_test.gd"
## Interesy zula na dwoch kopiach gry: ulepszenia wozka, wyscig, bimbrownia i zdrapki. Uruchamia go tools/check.sh.

const ScratchCard := preload("res://scripts/gameplay/scratch_card.gd")


func judge() -> void:
	label = "interesy"
	await _start_with_one()
	await _test_gear()
	await _test_race()
	await _test_moonshine()
	await _test_scratch()
	finish()


func _test_gear() -> void:
	var life := _life()
	var shop := life.cart_shop
	_zul().promile = 1.0
	_zul().cart = true
	_zul().money = 10000
	life.send_zul(a)
	var point := shop.point_of(&"basket")
	await ask("a", "stand", [point + shop._stand.global_basis.z * 1.4 - Vector3.UP * 0.9, point])
	await wait(0.4)
	check(str(await ask("a", "seen_hints")).contains("większy kosz"), "na stojaku lezy wiekszy kosz")
	await ask("a", "tap", ["interact"])
	await expect("gosc go kupuje", func(): return _zul().cart_gear.has(&"basket") and _zul().bag_capacity() == 120, 2.0)
	for gear: StringName in [&"grease", &"lock", &"lock"]:
		await ask("a", "ask_life", [{ "a": "cart_gear", "k": gear }])
	await expect("smar i klodke tez, kazde raz", func(): return _zul().cart_gear.size() == 3 and _zul().money == 4000, 2.0)
	_zul().empties = {}
	check(not life.theft._tempts_rival(_zul()), "wozka z klodka Mietek nie rusza")
	_zul().scrap = { &"battery": 10 }
	check(_zul().speed_multiplier() > 0.8, "a na smarze ladunek mniej ciazy (%.2f)" % _zul().speed_multiplier())
	var cargo := _zul().take_cart()
	check(_zul().cart_gear.is_empty() and cargo.gear.size() == 3, "ulepszenia odjezdzaja z wozkiem")
	_zul().give_cart(cargo)
	check(_zul().cart_gear.has(&"lock"), "i z nim wracaja")
	_zul().scrap = {}
	_zul().cart_gear = {}


func _test_race() -> void:
	var life := _life()
	var race := life.race
	_zul().hunger = 0.0
	_zul().hangover = 0.0
	_zul().money = 500
	life.send_zul(a)
	await ask("a", "stand", [Race.BOARD + Vector3(0, 0.05, -1.8), Race.BOARD + Vector3.UP * 1.5])
	await wait(0.6)
	await ask("a", "tap", ["interact"])
	await expect("zapis na wyscig", func(): return race.phase == Race.Phase.SIGNUP and race.racers == [a] and _zul().money == 0, 2.0)
	race._left = 1.5
	await ask("a", "stand", [Race.START + Vector3(1, 0.05, 0), Race.START + Vector3(20, 1.5, 0)])
	await expect("start", func(): return race.phase == Race.Phase.RUN, 4.0)
	await wait(0.2)
	check((await ask("a", "race_state"))[0] == Race.Phase.RUN, "gosc tez go widzi")
	await ask("a", "walk", [-PI / 2.0, 3.0])
	var state: Array = await ask("a", "race_state")
	check(float(state[1]) > 1.2, "wozek sie rozpedza (x%.2f)" % float(state[1]))
	await ask("a", "stand", [Vector3(Race.FINISH_X + 0.5, 0.05, 0), Vector3(60, 1.5, 0)])
	await expect("meta przed rekordem: nagroda", func(): return race.phase == Race.Phase.IDLE and _zul().money == 500 and race.record < Race.START_RECORD, 3.0)
	_zul().cart = false


func _test_moonshine() -> void:
	var life := _life()
	var still := life.moonshine
	life.den.paid = { &"still": Den.GEAR[&"still"]["price"] }
	life.den._send()
	_zul().money = 2000
	await ask("a", "stand", [MAGDA_FRONT, MAGDA])
	for product: StringName in [&"sugar", &"sugar", &"yeast", &"moonshine"]:
		await ask("a", "ask_life", [{ "a": "buy", "p": product }])
	await expect("cukier i drozdze sa u Magdy, a bimbru nie ma", func(): return _zul().products == { &"sugar": 2, &"yeast": 1 }, 2.0)
	check(not _zul().consume(&"yeast"), "drozdzy sie nie je")
	var at := still._place()
	await ask("a", "stand", [life.den._center.global_position + Vector3(0, 0.05, -0.6), at + Vector3.UP])
	await ask("a", "ask_life", [{ "a": "brew" }])
	await expect("zacier bulgocze", func(): return still.stage == Moonshine.Stage.COOKING and _zul().products.is_empty(), 2.0)
	still.heat = 0.9
	await ask("a", "ask_life", [{ "a": "brew" }])
	await expect("skrecony gaz chlodzi", func(): return still.heat < 0.7, 1.0)
	life.officer._set_state(Officer.State.PATROL)
	life.officer._tip = Vector3.INF
	still._smell_in = 0.0
	await expect("dzielnicowy czuje zapach", func(): return still.raid and life.officer.is_checking(), 3.0)
	await ask("a", "ask_life", [{ "a": "brew_cover" }])
	await expect("aparatura pod plandeka", func(): return still.covered, 2.0)
	life.officer._walker.stop()
	life.officer._walker.position = life.den._center.global_position + Vector3(0, 0, -5)
	await expect("wiec nic nie znajduje", func(): return not still.raid and still.stage == Moonshine.Stage.COOKING, 3.0)
	await ask("a", "ask_life", [{ "a": "brew_cover" }])
	await wait(0.2)
	still.progress = 0.995
	still.heat = 0.5
	await expect("gotowe", func(): return still.stage == Moonshine.Stage.READY, 3.0)
	await ask("a", "ask_life", [{ "a": "brew" }])
	await expect("trzy butelki", func(): return _zul().products.get(&"moonshine", 0) == 3 and still.stage == Moonshine.Stage.EMPTY, 2.0)
	var zdzisiek := _npc(&"zdzisiek").position
	_zul().money = 0
	await ask("a", "stand", [zdzisiek + Vector3(0, 0.05, -1.6), zdzisiek + Vector3.UP * 0.7])
	await wait(0.6)
	check(str(await ask("a", "seen_hints")).contains("Sprzedaj bimber"), "pan Zdzisiek kupuje")
	await ask("a", "tap", ["interact"])
	await expect("po pietnascie zlotych", func(): return _zul().money == Moonshine.SELL_PRICE, 2.0)
	still.stage = Moonshine.Stage.COOKING
	still.heat = 0.999
	await expect("nieupilnowany zacier wybucha", func(): return still.stage == Moonshine.Stage.EMPTY, 2.0)


func _test_scratch() -> void:
	var life := _life()
	var price := ScratchCard.price(life.day)
	_zul().promile = 1.0
	_zul().products = {}
	_zul().flask_halves = 0
	_zul().money = price * 2
	life.send_zul(a)
	await ask("a", "ask_life", [{ "a": "scratch_buy" }])
	await wait(0.3)
	check(_zul().scratch_card.is_empty() and _zul().money == price * 2, "z daleka nie da sie kupic zdrapki")
	await ask("a", "stand", [Vector3(-12, 0.05, -12), Vector3(-12, 1.3, -14.4)])
	await ask("a", "tap", ["interact"])
	await ask("a", "ask_life", [{ "a": "scratch_buy" }])
	await expect("gosc kupuje zdrapke, a gospodarz zna wynik", func(): return _zul().scratch_card.has("p") and _zul().money == price, 2.0)
	check(life.is_busy(a), "kto drapie, ten jest zajety")
	await wait(0.3)
	check(await ask("a", "scratch_state") == [true, false], "zdrapka zaslania sklep")
	check(life.find_children("Card", "Node3D", true, false).size() == 1, "a kumpel obok widzi ja w jego rekach")
	_zul().scratch_card = ScratchCard.make(ScratchCard.FLASK, life.day)
	await ask("a", "rejoin")
	await expect("gosc wychodzi w polowie drapania", func(): return peer_named("a") == 0, 5.0)
	await expect("i wraca", func(): return peer_named("a") != 0, 10.0)
	await ask("a", "ready")
	a = peer_named("a")
	await wait(0.7)
	check((await ask("a", "scratch_state"))[0], "zdrapka na niego czeka")
	var heard: Array[String] = []
	var listen := func(_speaker: String, text: String) -> void: heard.append(text)
	life.subtitle.connect(listen)
	var at: Vector3 = main.world.player_of(a).global_position
	await do_stand(at + Vector3(2, 0.1, 0), at)
	await ask("a", "tap", ["interact"])
	await expect("odslania reszte i ma flaszke", func(): return _zul().flask_halves == 2 and _zul().scratch_card.is_empty(), 2.0)
	check(_zul().money == price, "tylko flaszke")
	check(heard.any(func(text: String) -> bool: return text.contains("FLASZK")), "a obok slychac, co to za wygrana")
	life.subtitle.disconnect(listen)
	await ask("a", "ask_life", [{ "a": "scratch_done" }])
	await wait(0.3)
	check(_zul().flask_halves == 2 and _zul().money == price, "ta sama zdrapka nie wyplaca dwa razy")


func do_race_state() -> Array:
	return [_life().race.phase, _life().race.speed_boost()]


## [czy widac zdrapke, czy widac sklep]
func do_scratch_state() -> Array:
	return [main.shop.find_children("*", "ScratchMenu", true, false)[0].is_open, main.shop.is_open]
