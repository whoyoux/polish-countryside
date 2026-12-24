extends "res://tests/game/life_test.gd"
## Podkradanie puszek na trzech kopiach gry: ostrzezenie, klikniecie w dobrym i zlym momencie, nieprzytomny,
## odmowy i wyjscie w trakcie. Uruchamia go tools/check.sh.

const Grab := preload("res://scripts/theft/grab.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
## Pusta laka, daleko od puszek i Mietka. Okradany stoi tylem do zlodzieja.
const VICTIM_AT := Vector3(0, 0.05, 55)
const THIEF_AT := Vector3(0, 0.05, 56.3)
const AWAY := Vector3(0, 1.6, 40)


func judge() -> void:
	label = "kradziez"
	await start_with_two()
	await _test_good_click()
	await _test_bad_clicks()
	await _test_refusals()
	await _test_asleep()
	await _test_host_robbed()
	await _test_shop()
	await _test_night()
	await _test_leaving()
	finish()


func _theft() -> Theft:
	return _life().theft


func _zul(who: String) -> ZulState:
	return _life().zul_of(peer_named(who))


## Obaj na miejscach, z podana liczba puszek, a nikt nie pilnuje jeszcze reklamowki.
func _set_up(thief: String, victim: String, thief_cans: int, victim_cans: int) -> void:
	# Bez czekania na kazdego z osobna, bo to powtarza sie przed kazda proba.
	for who: String in ["a", "b", _my_name()]:
		ask(who, "forget_guard")
		if who != thief and who != victim:
			ask(who, "stand", [VICTIM_AT + Vector3(8, 0, 0), VICTIM_AT + Vector3(20, 1, 0)])
	_zul(thief).empties = { &"can": thief_cans } if thief_cans > 0 else {}
	_zul(victim).empties = { &"can": victim_cans } if victim_cans > 0 else {}
	for who: String in [thief, victim]:
		_zul(who).promile = 1.0
		_life().send_zul(peer_named(who))
	ask(victim, "stand", [VICTIM_AT, AWAY])
	await ask(thief, "stand", [THIEF_AT, VICTIM_AT + Vector3.UP * 0.65])
	await wait(0.3)


func _cans(who: String) -> int:
	return _zul(who).empties_count()


func _same_cans(what: String) -> void:
	await wait(0.2)
	var mine := do_cans()
	for who: String in ["a", "b"]:
		var theirs: Variant = await ask(who, "cans")
		check(theirs == mine, "%s: %s widzi te same puszki %s" % [what, who, "" if theirs == mine else str([theirs, mine])])
		check(await ask(who, "thefts") == 0, "%s: u %s nic juz nie trwa" % [what, who])


func _test_good_click() -> void:
	await _set_up("a", "b", 2, 10)
	check(String(await ask("a", "hints")).contains("Podkradnij puszki: b"), "za plecami drugiego gracza jest podpowiedz")
	await ask("a", "tap", ["interact"])
	await expect("zlodziej siega do reklamowki", func(): return _theft().is_busy(peer_named("b")), 2.0)
	check(_cans("b") == 10, "ale jeszcze nic nie zabral")
	check(await ask("b", "warned") == true, "okradany widzi ostrzezenie")
	check(await ask("a", "warned", [0.0]) == false and not main.theft_hud.is_shown(), "a nikt inny")
	var at: Vector3 = main.world.player_of(peer_named("a")).global_position
	await ask("a", "walk", [0.0, 0.3])
	check(main.world.player_of(peer_named("a")).global_position.distance_to(at) < 0.3, "zlodziej stoi w miejscu")
	await ask("b", "click", [Grab.Result.SAVED])
	await expect("klikniecie na zielonym konczy sprawe", func(): return not _theft().is_busy(peer_named("b")), 2.0)
	check(_cans("a") == 2 and _cans("b") == 10, "i ratuje puszki")
	check(String(await ask("b", "subtitle")).contains("Łapy precz, a!"), "okradany wie, kogo zlapal")
	await _same_cans("po ratunku")
	check(await ask("b", "warned", [0.0]) == false, "ostrzezenie znika")
	check(String(await ask("a", "hints")).contains("Pilnuje reklamówki"), "teraz okradany pilnuje reklamowki")
	await ask("a", "ask_life", [{ "a": "theft", "o": peer_named("b") }])
	await wait(0.3)
	check(not _theft().is_busy(peer_named("b")), "wiec nie da sie od razu probowac znowu")


func _test_bad_clicks() -> void:
	for case: Array in [[Grab.Result.EARLY, "za wczesne", "Za wcześnie!"], [Grab.Result.LATE, "spoznione", "Za późno!"], [Grab.Result.WAITING, "zadne", "Za późno!"]]:
		await _set_up("a", "b", 2, 10)
		await ask("a", "tap", ["interact"])
		await ask("b", "warned")
		if case[0] != Grab.Result.WAITING:
			await ask("b", "click", [case[0]])
		await expect("%s klikniecie traci puszki" % case[1], func(): return _cans("a") == 5 and _cans("b") == 7, 4.5)
		var said := String(await ask("b", "subtitle"))
		check(said.contains(case[2]) and said.contains("3"), "okradany wie dlaczego: %s" % said)
		await _same_cans("po kliknieciu: %s" % case[1])


func _test_refusals() -> void:
	var b := peer_named("b")
	await _set_up("a", "b", 0, 10)
	await ask("b", "stand", [VICTIM_AT, THIEF_AT + Vector3.UP])
	await wait(0.3)
	check(String(await ask("a", "hints")).contains("Patrzy na ciebie"), "podpowiedz mowi, ze ofiara patrzy")
	await ask("a", "tap", ["interact"])
	await ask("a", "ask_life", [{ "a": "theft", "o": b }])
	await wait(0.3)
	check(not _theft().is_busy(b) and _cans("b") == 10, "gdy patrzy, nie da sie krasc")
	await _set_up("a", "b", 0, 10)
	await ask("a", "stand", [THIEF_AT + Vector3(0, 0, 8), VICTIM_AT])
	await ask("a", "ask_life", [{ "a": "theft", "o": b }])
	await wait(0.3)
	check(not _theft().is_busy(b), "z daleka tez nie")
	await _set_up("a", "b", 20, 10)
	await ask("a", "ask_life", [{ "a": "theft", "o": b }])
	await wait(0.3)
	check(not _theft().is_busy(b), "ani z pelna reklamowka")
	await _set_up("a", "b", 0, 0)
	check(not String(await ask("a", "hints")).contains("Podkradnij"), "pusta reklamowka nikogo nie kusi")
	await ask("a", "ask_life", [{ "a": "theft", "o": b }])
	await ask("a", "ask_life", [{ "a": "theft", "o": peer_named("a") }])
	await ask("a", "ask_life", [{ "a": "theft_click", "m": 0.5 }])
	await wait(0.3)
	check(not _theft().is_busy(b) and not _theft().is_busy(peer_named("a")), "bezsensowne prosby nic nie robia")
	# Dwoch naraz: drugi zlodziej nie wchodzi w trwajaca kradziez.
	await _set_up("a", "b", 0, 10)
	await do_stand(THIEF_AT + Vector3(0.8, 0, 0), VICTIM_AT + Vector3.UP * 0.65)
	await ask("a", "tap", ["interact"])
	await ask("b", "warned")
	_life().request({ "a": "theft", "o": b })
	check(_theft()._thefts.size() == 1 and _theft()._thefts[b].thief == peer_named("a"), "drugi zlodziej musi poczekac")
	await expect("a pierwszy konczy swoje", func(): return _cans("a") == 3 and _cans("b") == 7, 4.5)


func _test_asleep() -> void:
	await _set_up("a", "b", 0, 10)
	var warnings: int = await ask("b", "warnings")
	_zul("b").blackout_left = 4.0
	_life().send_zul(peer_named("b"))
	await ask("b", "stand", [VICTIM_AT, THIEF_AT + Vector3.UP])
	await ask("a", "stand", [THIEF_AT, VICTIM_AT + Vector3.UP * 0.3])
	await wait(0.3)
	await ask("a", "tap", ["interact"])
	await expect("nieprzytomny traci puszki od razu", func(): return _cans("a") == 3 and _cans("b") == 7, 1.0)
	check(_zul("a").deeds.get("from:b", 0) >= 3 and _zul("b").deeds.get("robbed", 0) >= 3, "a kronika wie, kto komu zabral")
	check(await ask("b", "warnings") == warnings, "i bez ostrzezenia")
	await _same_cans("po okradzeniu nieprzytomnego")
	await expect("po pobudce nie ginie mu juz nic wiecej", func(): return not _zul("b").is_passed_out(), 6.0)
	check(_cans("b") == 7, "ma dalej 7 puszek")
	# Film urywa sie w trakcie: nie ma juz kto pilnowac.
	await _set_up("a", "b", 0, 10)
	await ask("a", "tap", ["interact"])
	await ask("b", "warned")
	_zul("b").blackout_left = 1.0
	await expect("kto zasnie w trakcie, ten traci puszki", func(): return _cans("a") == 3 and _cans("b") == 7, 1.0)
	await wait(1.2)


## Gospodarz nie idzie przez siec, wiec to osobna droga w kodzie.
func _test_host_robbed() -> void:
	var host := _my_name()
	await _set_up("b", host, 0, 5)
	await ask("b", "tap", ["interact"])
	check(await do_warned(2.0), "gospodarz tez dostaje ostrzezenie")
	await do_click(Grab.Result.SAVED)
	await wait(0.2)
	check(_cans("b") == 0 and _cans(host) == 5, "i ratuje puszki")
	await _same_cans("po probie na gospodarzu")
	await _set_up(host, "b", 0, 2)
	await do_tap("interact")
	await ask("b", "warned")
	await ask("b", "click", [Grab.Result.EARLY])
	await expect("gospodarz bierze najwyzej tyle, ile jest", func(): return _cans(host) == 2 and _cans("b") == 0, 2.0)
	await _same_cans("po kradziezy gospodarza")


func _test_shop() -> void:
	await _set_up("a", "b", 0, 10)
	await ask("b", "open_shop")
	await ask("a", "tap", ["interact"])
	await ask("b", "warned")
	check(await ask("b", "shop_open") == false, "ostrzezenie zamyka sklep")
	await ask("b", "click", [Grab.Result.SAVED])
	await wait(0.3)
	check(_cans("b") == 10, "wiec zdaza uratowac puszki")


func _test_night() -> void:
	await _set_up("a", "b", 0, 10)
	await ask("a", "tap", ["interact"])
	await ask("b", "warned")
	_life().day_cycle.host_night()
	await wait(0.3)
	check(_cans("b") == 10, "noc przerywa kradziez")
	await _same_cans("po nocy")


func _test_leaving() -> void:
	await _set_up("a", "b", 0, 10)
	await ask("a", "tap", ["interact"])
	await ask("b", "warned")
	await ask("b", "rejoin")
	await expect("okradany wychodzi z gry", func(): return peer_named("b") == 0, 3.0)
	await wait(0.3)
	check(_cans("a") == 0 and await ask("a", "thefts") == 0, "zlodziej zostaje z niczym i moze isc dalej")
	await expect("okradany wraca", func(): return peer_named("b") != 0, 10.0)
	await ask("b", "ready")
	await wait(0.7)
	check(_cans("b") == 10, "i ma swoje puszki")
	await _same_cans("po powrocie")
	# Wychodzi zlodziej.
	await _set_up("a", "b", 0, 10)
	await ask("a", "tap", ["interact"])
	await ask("b", "warned")
	await ask("a", "rejoin")
	await expect("zlodziej ucieka z gry", func(): return peer_named("a") == 0, 3.0)
	await wait(0.3)
	check(_cans("b") == 10 and await ask("b", "warned", [0.0]) == false, "puszki zostaja, a ostrzezenie znika")


# --- Zlecenia -------------------------------------------------------------------

var _warnings := 0
var _subtitle := ""


func do_ready() -> bool:
	var ready: bool = await super()
	if ready and not _theft().warned.is_connected(_count_warning):
		_theft().warned.connect(_count_warning)
		_life().subtitle.connect(func(_who: String, text: String): _subtitle = tr(text))
	return ready


func _count_warning() -> void:
	_warnings += 1


func do_warnings() -> int:
	return _warnings


func do_subtitle() -> String:
	return _subtitle


func do_forget_guard() -> void:
	_theft()._guard.clear()


func do_hints() -> String:
	return str(me().hints)


## Czy przez `seconds` pojawi sie ostrzezenie.
func do_warned(seconds := 2.0) -> bool:
	return await until(func(): return main.theft_hud.is_shown(), seconds)


func do_cans() -> Dictionary:
	var cans := {}
	for peer: int in _life().zuls:
		cans[peer] = _life().zul_of(peer).empties_count()
	return cans


func do_thefts() -> int:
	return _theft()._thefts.size()


func do_open_shop() -> void:
	main.shop.open()


## Czeka na chwile, ktora da taki wynik, i klika.
func do_click(result: Grab.Result) -> void:
	await until(func():
		var grab := _theft().grab
		return grab == null or (grab._time > Grab.GRACE + 0.1 and Grab.judge(grab.marker, grab.zone) == result), 4.0)
	await tap("use")
