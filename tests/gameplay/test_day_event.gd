extends SceneTree
## godot --headless --path . --script res://tests/gameplay/test_day_event.gd

const DayEvent := preload("res://scripts/gameplay/day_event.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const OfficerRules := preload("res://scripts/npc/officer_rules.gd")

var _failures := 0


func _init() -> void:
	_test_draw()
	_test_prices()
	_test_rules()
	print("day_event: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _event(id: StringName, product := &"") -> DayEvent:
	var event := DayEvent.new()
	event.id = id
	event.product = product
	return event


func _test_draw() -> void:
	var all := DayEvent.EVENTS.size()
	_check(all >= 6, "co najmniej szesc zdarzen")
	for game in 200:
		var past: Array[StringName] = []
		var days: Array[StringName] = []
		for day in all * 3:
			days.append(DayEvent.draw(past))
		for i in range(1, days.size()):
			_check(days[i] != days[i - 1], "nigdy dwa dni z rzedu to samo")
		var first := {}
		for id in days.slice(0, all):
			first[id] = true
		_check(first.size() == all, "najpierw kazde zdarzenie po razie")


func _test_prices() -> void:
	var quiet := _event(&"")
	var promo := _event(DayEvent.PROMO, &"tysiek")
	var blackout := _event(DayEvent.BLACKOUT)
	for product: StringName in Catalog.PRODUCTS:
		var price := Catalog.price_of(product)
		_check(quiet.price_of(product) == price and quiet.discount_of(product) == 0, "zwykly dzien: %s po staremu" % product)
		_check(promo.is_cheaper(product) == (product == &"tysiek"), "promocja tylko na jedno piwo: %s" % product)
		_check(blackout.is_cheaper(product) == (Catalog.BEERS.has(product) or product == &"sausage"), "awaria: %s" % product)
		for event: DayEvent in [promo, blackout]:
			# Inaczej dalo by sie zarabiac na kupowaniu i oddawaniu pustych.
			_check(event.price_of(product) <= price and event.price_of(product) > Catalog.deposit_of(product), "cena %s wyzsza niz kaucja" % product)
	_check(promo.discount_of(&"tysiek") == 40 and blackout.discount_of(&"sausage") == 50, "przeceny w procentach")


func _test_rules() -> void:
	_check(_event(DayEvent.STRIKE).litter() == 2 and _event(&"").litter() == 1, "strajk to dwa razy wiecej puszek")
	_check(_event(DayEvent.HARVEST).job_bonus() == 500 and _event(&"").job_bonus() == 0, "premia na dozynki")
	var rain := _event(DayEvent.RAIN)
	_check(rain.grip(true) < rain.grip(false) and rain.grip(false) < 1.0 and _event(&"").grip(true) == 1.0, "w deszczu slisko, najbardziej na drodze")
	var head := Vector3(0, 1.6, OfficerRules.VIEW_DISTANCE * 0.8)
	_check(OfficerRules.in_view(Vector3.UP, 0.0, head, 0.0, false, _event(&"").sight()), "w pogodny dzien dzielnicowy widzi")
	_check(not OfficerRules.in_view(Vector3.UP, 0.0, head, 0.0, false, rain.sight()), "a w ulewie z tej odleglosci juz nie")
	_check(_event(DayEvent.BIRTHDAY).is_rival_kind() and not rain.is_rival_kind(), "Mietek mily tylko w urodziny")
