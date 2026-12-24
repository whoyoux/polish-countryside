extends "res://tests/game/life_test.gd"
## Zdarzenie dnia na trzech kopiach gry: to samo u kazdego, takze po powrocie do gry, a jego skutki
## licza sie u gospodarza. Uruchamia go tools/check.sh.

const DayEvent := preload("res://scripts/gameplay/day_event.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const Data := preload("res://scripts/quests/quest_data.gd")
## Pusta laka daleko od wszystkich.
const MEADOW := Vector3(-55, 0.05, 55)
const ROAD := Vector3(40, 0.05, 0)


func judge() -> void:
	label = "zdarzenie"
	await start_with_two()
	check(_today().id == &"" and _events()._scene == null, "pierwszy dzien jest zwykly")
	await _test_nights()
	await _test_promo()
	await _test_strike()
	await _test_inspection()
	await _test_harvest()
	await _test_rain()
	await _test_birthday()
	await _test_blackout_day()
	await _test_late()
	await _test_cleanup()
	finish()


func _events() -> DayEvents:
	return _life().events


func _today() -> DayEvent:
	return _events().today


func _start(id: StringName) -> void:
	_events().start(id)
	await _same(String(id))


func _same(what: String) -> void:
	await wait(0.4)
	for who: String in ["a", "b"]:
		check(await ask(who, "event") == do_event(), "%s: %s ma to samo zdarzenie" % [what if what != "" else "zwykly dzien", who])


func _test_nights() -> void:
	DayEvents.random_days = true
	var before := &""
	for night in 3:
		_life().day_cycle.host_night()
		check(_today().id != &"" and _today().id != before, "noc %d przynosi nowe zdarzenie: %s" % [night + 1, _today().id])
		before = _today().id
		await _same("noc")
	check(await ask("a", "paper") == _today().title(), "gazetka pisze o zdarzeniu")
	DayEvents.random_days = false


func _test_promo() -> void:
	await _start(DayEvent.PROMO)
	var beer := _today().product
	var a := peer_named("a")
	var zul := _life().zul_of(a)
	_sober_up()
	zul.money = 2000
	await ask("a", "stand", [MAGDA_FRONT, MAGDA])
	await ask("a", "ask_life", [{ "a": "buy", "p": beer }])
	await expect("piwo z promocji kosztuje mniej", func(): return zul.money == 2000 - _today().price_of(beer) and _today().price_of(beer) < Catalog.price_of(beer), 2.0)
	check(await ask("a", "shop_price", [beer]) == Catalog.format_money(_today().price_of(beer)), "i taka cena wisi w sklepie")


func _test_strike() -> void:
	await _start(DayEvent.STRIKE)
	check(_life().litter_count() > Life.MAX_LITTER, "w strajk puszek jest wiecej niz zwykle: %d" % _life().litter_count())
	check(await ask("b", "spots") == Array(_life().spots), "i kazdy widzi te same")
	await _nothing_in_the_way()


func _test_inspection() -> void:
	await _start(DayEvent.INSPECTION)
	check(await ask("a", "inspector") == true, "inspektor jest tez u goscia")
	var inspector := _life().inspector
	var officer := _life().officer
	await expect("inspektor wychodzi na obchod", func(): return inspector._walker != null, 3.0)
	_sober_up()
	for who: String in [_my_name(), "b"]:
		await ask(who, "stand", [MEADOW, MEADOW + Vector3.UP])
	officer._drinking.clear()
	officer._calm.clear()
	officer._set_state(Officer.State.PATROL, 0, 60.0)
	# Dzielnicowy stoi po drugiej stronie wsi, wiec sam nic nie zobaczy.
	officer._walker.stop()
	officer._walker.position = Vector3(-34, 0, 1)
	officer._left = 30.0
	inspector._walker.stop()
	inspector._walker.position = Vector3(12, 0, 45)
	inspector._walker.yaw = PI / 2.0
	inspector._left = 10.0
	_life().zul_of(peer_named("a")).products = { &"harnol": 2 }
	_life().send_zul(peer_named("a"))
	await ask("a", "stand", [Vector3(17, 0.05, 45), Vector3(12, 1.6, 45)])
	await ask("a", "tap", ["drink"])
	await expect("inspektor wola dzielnicowego", func(): return officer.state == Officer.State.CHASE and officer.target == peer_named("a"), 4.0)
	await wait(0.2)
	check(await ask("b", "inspector_mark") == true, "a nad nim wisi wykrzyknik")
	officer._set_state(Officer.State.PATROL, 0, 60.0)


func _test_harvest() -> void:
	await _start(DayEvent.HARVEST)
	await _nothing_in_the_way()
	_sober_up()
	var a := peer_named("a")
	var zul := _life().zul_of(a)
	zul.hunger = 80.0
	await ask("a", "ask_life", [{ "a": "treat" }])
	await wait(0.3)
	check(zul.hunger > 70.0, "z daleka nie ma poczestunku")
	await ask("a", "stand", [EventScene.STALL + Vector3(2.0, 0.05, 0), EventScene.STALL + Vector3.UP * 1.1])
	await ask("a", "tap", ["interact"])
	await expect("poczestunek syci", func(): return zul.hunger < 30.0, 2.0)
	zul.hunger = 80.0
	await ask("a", "ask_life", [{ "a": "treat" }])
	await wait(0.3)
	check(zul.hunger > 70.0, "ale tylko raz na glowe")
	check(await ask("a", "job_money", [&"posters"]) == Data.QUESTS[&"posters"]["money"] + DayEvent.JOB_BONUS, "fuchy placa wiecej")


func _test_rain() -> void:
	await _start(DayEvent.RAIN)
	var wet: float = await ask("a", "slide")
	_events().start(&"")
	await wait(0.4)
	var dry: float = await ask("a", "slide")
	check(wet > dry + 0.8, "na mokrej drodze hamuje sie dluzej: %.2f m zamiast %.2f m" % [wet, dry])


func _test_birthday() -> void:
	await _start(DayEvent.BIRTHDAY)
	var rival := _life().rival
	rival.cans = 5
	check(not rival.can_fight(), "w urodziny Mietek nie da sie sprowokowac")
	var b := peer_named("b")
	var zul := _life().zul_of(b)
	zul.products = {}
	var at := rival.npc_body().global_position
	await ask("b", "stand", [at + rival.npc_body().global_basis.z * 1.6 + Vector3.UP * 0.05, at + Vector3.UP * 1.3])
	for i in 2:
		await ask("b", "ask_life", [{ "a": "treat" }])
	await wait(0.4)
	check(zul.products == { &"harnol": 1 }, "za zyczenia jest jedno piwo, nie dwa")


func _test_blackout_day() -> void:
	await _start(DayEvent.BLACKOUT)
	check(await ask("b", "shop_dark") == true, "w sklepie gasna lampy")
	check(await ask("b", "shop_price", [&"sausage"]) == Catalog.format_money(_today().price_of(&"sausage")), "a kielbasa jest przeceniona")


## Kto wraca w trakcie dnia, trafia na to samo zdarzenie.
func _test_late() -> void:
	await ask("a", "rejoin")
	await expect("gosc wychodzi", func(): return peer_named("a") == 0, 5.0)
	await expect("gosc wraca", func(): return peer_named("a") != 0, 10.0)
	await ask("a", "ready")
	await _same("po powrocie")
	check(await ask("a", "shop_dark") == true, "i u niego tez jest ciemno")
	check(await ask("a", "badge") == _today().title(), "a pod data wisi plakietka")


func _test_cleanup() -> void:
	await _start(&"")
	check(await ask("a", "shop_dark") == false, "nastepnego dnia prad wraca")
	check(await ask("a", "shop_price", [&"sausage"]) == Catalog.format_money(Catalog.price_of(&"sausage")), "i stare ceny tez")
	check(await ask("b", "badge") == "", "a plakietka znika")
	check(await ask("b", "inspector") == false, "inspektor dawno pojechal")


## Zaden stol ani worek nie moze zagrodzic drogi ani przykryc puszki.
func _nothing_in_the_way() -> void:
	await wait(0.3)
	var lost := []
	for stop: Vector3 in Officer.ROUTE:
		var path: PackedVector3Array = _life().nav.path(MEADOW, stop)
		if path.is_empty() or path[-1].distance_to(stop) > 1.5:
			lost.append(stop)
	check(lost.is_empty(), "nic nie zagradza drogi %s" % str(lost))
	var query := PhysicsPointQueryParameters3D.new()
	query.collision_mask = Item.LAYER_WORLD
	var covered := []
	for spot: Node3D in _life().spot_nodes:
		query.position = spot.global_position + Vector3.UP * 0.15
		for hit in _life().get_world_3d().direct_space_state.intersect_point(query):
			if not _is_person(hit.collider):
				covered.append([spot.global_position, String(hit.collider.get_path())])
	check(covered.is_empty(), "ani nie przykrywa puszek %s" % str(covered))


## Mietek i dzielnicowy chodza, wiec akurat moga stac na puszce.
func _is_person(node: Node) -> bool:
	while node != null and not node.is_in_group("npc"):
		node = node.get_parent()
	return node != null


func _sober_up() -> void:
	for zul: RefCounted in _life().zuls.values():
		zul.promile = 1.0
		zul.hangover = 0.0


# --- Zlecenia -------------------------------------------------------------------

func do_event() -> Array:
	return [_today().id, _today().product]


func do_paper() -> String:
	return main.front_page._event_title.text


func do_badge() -> String:
	return main.life_hud._event.text if main.life_hud._event.is_visible_in_tree() else ""


func do_shop_price(product: StringName) -> String:
	for text: Label3D in _life().in_village("price_text"):
		if text.get_meta("product") == product:
			return text.text
	return ""


func do_shop_dark() -> bool:
	return _life().in_village("shop_light").all(func(lamp: Light3D) -> bool: return not lamp.visible)


func do_inspector() -> bool:
	return _life().inspector._npc != null


func do_inspector_mark() -> bool:
	return _life().inspector._mark != null and _life().inspector._mark.visible


func do_job_money(id: StringName) -> int:
	return _life().quests.money_for(id)


## Rozbieg po asfalcie i puszczenie klawisza: ile metrow gracz jeszcze przejedzie.
func do_slide() -> float:
	await do_stand(ROAD, ROAD + Vector3(-5, 1.5, 0))
	press("move_forward")
	await wait(1.6)
	let_go("move_forward")
	var from := me().global_position
	await wait(1.2)
	return me().global_position.distance_to(from)
