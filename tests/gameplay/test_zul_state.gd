extends SceneTree
## godot --headless --path . --script res://tests/gameplay/test_zul_state.gd

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Crew := preload("res://scripts/gameplay/crew.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")

var _failures := 0


func _init() -> void:
	_test_loop()
	_test_no_money()
	_test_bag_limit()
	_test_hangover()
	_test_blackout()
	_test_copy()
	_test_beers()
	_test_sober_ends_game()
	_test_theft()
	_test_crew()
	_test_evening()
	print("zul_state: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _run(zul: ZulState, seconds: int) -> void:
	for i in seconds * 10:
		zul.tick(0.1)


func _test_loop() -> void:
	var zul := ZulState.new()
	for i in 8:
		_check(zul.collect(&"can"), "collects a can")
	_check(zul.sell_empties() == 400, "8 cans are worth 4 zl")
	_check(zul.empties_count() == 0 and zul.sell_empties() == 0, "empties sell only once")
	_check(zul.buy(&"harnas") and zul.money == 71, "Harnas costs 2.79 + 0.50 deposit")
	_check(zul.consume(&"harnas") and is_equal_approx(zul.promile, 1.2), "beer adds promile")
	_check(zul.empties.get(&"can", 0) == 1, "beer leaves a can")
	_check(not zul.consume(&"harnas"), "the same beer cannot be drunk twice")
	zul.money = 120
	zul.hunger = 50.0
	_check(zul.buy(&"roll") and zul.consume(&"roll") and is_equal_approx(zul.hunger, 30.0), "food helps")
	_check(Catalog.format_money(1205) == "12,05 zł", "money format")


func _test_no_money() -> void:
	var zul := ZulState.new()
	zul.money = 328
	_check(not zul.buy(&"harnas") and zul.money == 328 and zul.products.is_empty(), "no credit")
	_check(not zul.buy(&"nope") and not zul.collect(&"nope"), "unknown kinds are refused")


func _test_bag_limit() -> void:
	var zul := ZulState.new()
	for i in ZulState.BAG_CAPACITY:
		zul.collect(&"can")
	_check(not zul.collect(&"can") and zul.empties_count() == ZulState.BAG_CAPACITY, "bag is full")


func _test_hangover() -> void:
	var zul := ZulState.new()
	zul.promile = 0.0
	_run(zul, 60)
	_check(zul.hangover > 15.0 and zul.speed_multiplier() < 1.0, "sober means hangover")
	zul.promile = 1.0
	_run(zul, 20)
	_check(zul.promile < 1.0 and zul.hangover == 0.0, "drinking cures hangover")
	_run(zul, 800)
	_check(zul.promile == 0.0 and zul.hangover == 100.0 and zul.hunger == 100.0, "stats stay in range")


func _test_blackout() -> void:
	var zul := ZulState.new()
	var events: Array[String] = []
	zul.passed_out.connect(func() -> void: events.append("out"))
	zul.woke_up.connect(func() -> void: events.append("up"))
	zul.empties = {&"can": 6, &"glass_bottle": 3}
	zul.products = {&"vodka_small": 4}
	for i in 4:
		zul.consume(&"vodka_small")
	_check(zul.is_passed_out() and zul.products[&"vodka_small"] == 1, "the 3rd vodka ends the night")
	_check(not zul.collect(&"can") and zul.speed_multiplier() == 0.0, "cannot act when passed out")
	_run(zul, 16)
	_check(not zul.is_passed_out() and zul.hangover > 30.0, "wakes up with a hangover")
	_check(zul.empties_count() == 4, "half of the bag is lost")
	_check(events == ["out", "up"], "signals fire once each")


func _test_copy() -> void:
	var zul := ZulState.new()
	zul.collect(&"can")
	zul.money = 777
	var copy := ZulState.new()
	copy.from_dict(zul.to_dict())
	zul.collect(&"can")
	_check(copy.money == 777 and copy.empties_count() == 1, "copy is independent")


func _test_beers() -> void:
	for beer in Catalog.BEERS:
		_check(Catalog.deposit_of(beer) == 50, "%s has a deposit" % beer)
		if beer != &"harnas" and beer != &"zubr":
			for cheap: StringName in [&"harnas", &"zubr"]:
				_check(Catalog.price_of(cheap) < Catalog.price_of(beer), "%s is cheaper than %s" % [cheap, beer])
				_check(Catalog.PRODUCTS[cheap]["promile"] < Catalog.PRODUCTS[beer]["promile"], "%s is weaker than %s" % [cheap, beer])


func _test_sober_ends_game() -> void:
	var zul := ZulState.new()
	var ends: Array[int] = []
	zul.went_sober.connect(func() -> void: ends.append(1))
	zul.promile = 0.0
	_run(zul, 290)
	_check(not zul.is_out(), "still in the game before 5 minutes")
	zul.products = {&"zubr": 1}
	zul.consume(&"zubr")
	_check(zul.sober_seconds == 0.0, "a beer resets the timer")
	zul.promile = 0.0
	_run(zul, 310)
	_check(zul.is_out() and ends.size() == 1 and not zul.collect(&"can"), "5 minutes sober ends the game")
	zul.reset()
	_check(not zul.is_out() and zul.collect(&"can"), "can start again")


func _test_theft() -> void:
	var thief := ZulState.new()
	var victim := ZulState.new()
	victim.empties = {&"can": 10}
	victim.blackout_left = 5.0
	_check(thief.steal_from(victim, 3) == 3 and thief.empties_count() == 3, "thief gets 3 cans")
	_run(victim, 6)
	_check(victim.empties_count() == 7, "a robbed player loses nothing more")
	thief.empties = {&"can": 19}
	_check(thief.steal_from(victim, 3) == 1 and victim.empties_count() == 6, "loot must fit in the bag")
	_check(thief.steal_from(thief, 3) == 0, "cannot rob yourself")


func _test_crew() -> void:
	var crew := Crew.new()
	var zul := ZulState.new()
	zul.money = 500
	_check(not crew.pay_in(1, zul, 100), "outsiders cannot pay in")
	crew.join(1)
	_check(crew.pay_in(1, zul, 300) and crew.fund == 300 and zul.money == 200, "pay in")
	_check(not crew.pay_in(1, zul, 201) and not crew.pay_in(1, zul, -5), "only what you have")
	_check(crew.take_out(1, zul, 100) and crew.fund == 200 and zul.money == 300, "take out")
	crew.leave(1)
	_check(not crew.take_out(1, zul, 100), "no access after leaving")


func _test_evening() -> void:
	_check(DayRules.flask_price(1) == 1500 and DayRules.flask_price(2) == 1800, "flask price")
	for day in range(1, 10):
		_check(DayRules.flask_price(day + 1) > DayRules.flask_price(day), "flask gets more expensive")
		_check(DayRules.sobering_multiplier(day + 1) > DayRules.sobering_multiplier(day), "need to drink more")
	var zul := ZulState.new()
	var crew := Crew.new()
	zul.money = 1000
	crew.fund = 600
	_check(not DayRules.settle_evening(1, zul, crew, 1) and zul.promile == 0.0 and zul.money == 1000, "dry night outside the crew")
	crew.join(1)
	_check(DayRules.settle_evening(1, zul, crew, 1) and crew.fund == 100 and zul.money == 0, "crew covers the rest")
	_check(zul.promile >= 1.5 and zul.hangover == 0.0, "good morning")
