extends "res://tests/game/multi_test.gd"
## Zycie zula przez siec we wsi: puszki, sklep, picie, urwany film, koniec gry i powrot do gry.
## Uruchamia go tools/check.sh.

const MAGDA_FRONT := Vector3(-12, 0.05, -12)
const MAGDA := Vector3(-12, 1.3, -14.4)


func judge() -> void:
	label = "zycie"
	await start_with_two()
	await _test_cans()
	await _test_bin()
	await _test_shop()
	await _test_blackout()
	await _test_sober()
	await _test_return()
	finish()


func _life() -> Life:
	return main.world.life


func _test_cans() -> void:
	check(_life().litter_count() >= Life.START_LITTER, "po wsi leza puszki")
	await _same_spots("gosc widzi te same puszki")


## Nowa puszka moze spasc, gdy odpowiedz goscia jest w drodze, wiec wtedy pytamy jeszcze raz.
func _same_spots(what: String) -> void:
	for i in 5:
		if (await ask("a", "spots")) == Array(_life().spots):
			check(true, what)
			return
		await wait(0.3)
	check(false, what)
	var index := _full_spot()
	var spot: Vector3 = _life().spot_nodes[index].global_position
	var a := peer_named("a")
	await ask("b", "ask_life", [{ "a": "collect", "i": index }])
	await wait(0.3)
	check(_life().spots[index] != &"", "z daleka nie da sie podniesc puszki")
	await ask("a", "stand", [spot + Vector3(0, 0.05, 1.0), spot + Vector3.UP * 0.1])
	await ask("a", "tap", ["interact"])
	await expect("gosc podnosi puszke", func(): return _life().spots[index] == &"" and _life().zul_of(a).empties_count() == 1, 2.0)
	await wait(0.3)
	check((await ask("b", "spots"))[index] == &"", "drugi gosc przestaje ja widziec")
	check((await ask("a", "zul")).empties.size() == 1, "gosc ma ja w reklamowce")
	_life().zul_of(a).empties = { &"can": 20 }
	index = _full_spot()
	spot = _life().spot_nodes[index].global_position
	await ask("a", "stand", [spot + Vector3(0, 0.05, 1.0), spot + Vector3.UP * 0.1])
	await ask("a", "tap", ["interact"])
	await wait(0.3)
	check(_life().spots[index] != &"" and _life().zul_of(a).empties_count() == 20, "pelna reklamowka nie przyjmuje kolejnej")


func _test_bin() -> void:
	var bin: Vector3 = _life()._bin_nodes[0].global_position
	await do_stand(bin + Vector3(0, 0.05, 1.3), bin + Vector3.UP * 0.7)
	await do_tap("interact")
	check(_life().bins[0] > 0.0, "smietnik da sie przeszukac raz na jakis czas")


func _test_shop() -> void:
	var a := peer_named("a")
	var zul := _life().zul_of(a)
	await ask("a", "ask_life", [{ "a": "sell" }])
	await wait(0.3)
	check(zul.money == 0, "z daleka nie da sie nic sprzedac")
	await ask("a", "stand", [MAGDA_FRONT, MAGDA])
	await ask("a", "tap", ["interact"])
	check(await ask("a", "shop_open") == true, "rozmowa z pania Magda otwiera sklep")
	check(await ask("a", "magda_looks") == true, "a pani Magda patrzy na klienta")
	await ask("a", "ask_life", [{ "a": "sell" }])
	await expect("20 puszek to 10 zl", func(): return zul.money == 1000 and zul.empties_count() == 0, 2.0)
	await ask("a", "ask_life", [{ "a": "buy", "p": &"harnol" }])
	await expect("harnol kosztuje 3,29 z kaucja", func(): return zul.money == 671 and zul.products.get(&"harnol", 0) == 1, 2.0)
	await ask("a", "ask_life", [{ "a": "buy", "p": &"vodka_small" }])
	await wait(0.6)
	check(zul.money == 671 and int((await ask("a", "zul")).money) == 671, "bez pieniedzy nie ma malpki, a kasa zgadza sie u goscia")
	check(await ask("a", "close_shop") == true, "sklep da sie zamknac")
	var before := zul.promile
	await ask("a", "tap", ["drink"])
	await expect("gosc wypija piwo, a puszka zostaje", func(): return zul.promile > before + 0.15 and zul.empties.get(&"can", 0) == 1, 2.0)


func _test_blackout() -> void:
	var a := peer_named("a")
	var zul := _life().zul_of(a)
	zul.empties = { &"can": 10 }
	zul.products = { &"perelka": 1 }
	zul.promile = 3.9
	await ask("a", "ask_life", [{ "a": "consume", "p": &"perelka" }])
	await expect("po przesadzie urywa sie film", func(): return zul.is_passed_out(), 2.0)
	await wait(0.8)
	var at: Vector3 = main.world.player_of(a).global_position
	await ask("a", "walk", [0.0, 0.5])
	await wait(0.3)
	check(main.world.player_of(a).global_position.distance_to(at) < 0.3, "nieprzytomny nie chodzi")
	check(main.world.player_of(a).lying, "i inni widza, ze lezy")
	zul.blackout_left = 0.1
	await expect("budzi sie bez polowy puszek", func(): return not zul.is_passed_out() and zul.empties_count() == 5, 2.0)
	await expect("w innym miejscu", func(): return main.world.player_of(a).global_position.distance_to(at) > 1.5, 2.0)


func _test_sober() -> void:
	var a := peer_named("a")
	var zul := _life().zul_of(a)
	zul.promile = 0.0
	zul.sober_seconds = 299.5
	await expect("5 minut na trzezwo konczy gre", func(): return zul.is_out(), 3.0)
	await wait(0.8)
	check(not _life().zul_of(1).is_out(), "ale tylko temu graczowi")
	await ask("a", "tap", ["interact"])
	await expect("i mozna zaczac od nowa", func(): return not zul.is_out() and zul.money == 0 and zul.promile > 0.5, 2.0)


func _test_return() -> void:
	_life().zul_of(peer_named("a")).money = 1234
	await ask("a", "rejoin")
	await expect("gosc wychodzi", func(): return peer_named("a") == 0, 5.0)
	await expect("gosc wraca", func(): return peer_named("a") != 0, 10.0)
	await ask("a", "ready")
	await wait(0.7)
	check(int((await ask("a", "zul")).money) == 1234, "i ma swoje pieniadze")
	await _same_spots("i widzi te same puszki")


func _full_spot() -> int:
	for i in _life().spots.size():
		if _life().spots[i] != &"":
			return i
	return -1


# --- Zlecenia -------------------------------------------------------------------

func do_spots() -> Array:
	return Array(_life().spots)


func do_zul() -> Dictionary:
	return _life().local_zul().to_dict()


func do_magda_looks() -> bool:
	return _life().in_village("npc").any(func(npc: Node) -> bool: return npc.npc_id == &"magda" and npc._listener == main.world.local_player())


func do_ask_life(message: Dictionary) -> void:
	_life().request(message)


func do_shop_open() -> bool:
	return main.shop.is_open


func do_close_shop() -> bool:
	main.shop.close()
	return not Player.menu_open
