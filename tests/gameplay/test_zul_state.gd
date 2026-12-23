extends SceneTree
## godot --headless --path . --script res://tests/gameplay/test_zul_state.gd

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")

var _failures := 0


func _init() -> void:
	_test_loop()
	_test_no_money()
	_test_bag_limit()
	_test_hangover()
	_test_blackout()
	_test_copy()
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
	_check(zul.buy(&"beer") and zul.money == 1, "beer costs 3.99")
	_check(zul.consume(&"beer") and is_equal_approx(zul.promile, 0.3), "beer adds promile")
	_check(zul.empties.get(&"can", 0) == 1, "beer leaves a can")
	_check(not zul.consume(&"beer"), "the same beer cannot be drunk twice")
	zul.money = 120
	zul.hunger = 50.0
	_check(zul.buy(&"roll") and zul.consume(&"roll") and is_equal_approx(zul.hunger, 30.0), "food helps")
	_check(Catalog.format_money(1205) == "12,05 zł", "money format")


func _test_no_money() -> void:
	var zul := ZulState.new()
	zul.money = 398
	_check(not zul.buy(&"beer") and zul.money == 398 and zul.products.is_empty(), "no credit")
	_check(not zul.buy(&"nope") and not zul.collect(&"nope"), "unknown kinds are refused")


func _test_bag_limit() -> void:
	var zul := ZulState.new()
	for i in ZulState.BAG_CAPACITY:
		zul.collect(&"can")
	_check(not zul.collect(&"can") and zul.empties_count() == ZulState.BAG_CAPACITY, "bag is full")


func _test_hangover() -> void:
	var zul := ZulState.new()
	_run(zul, 60)
	_check(zul.hangover > 15.0 and zul.speed_multiplier() < 1.0, "sober means hangover")
	zul.promile = 1.0
	_run(zul, 20)
	_check(zul.promile < 1.0 and zul.hangover == 0.0, "drinking cures hangover")
	_run(zul, 1000)
	_check(zul.promile == 0.0 and zul.hangover == 100.0 and zul.hunger == 100.0, "stats stay in range")


func _test_blackout() -> void:
	var zul := ZulState.new()
	var events: Array[String] = []
	zul.passed_out.connect(func() -> void: events.append("out"))
	zul.woke_up.connect(func() -> void: events.append("up"))
	zul.products = {&"vodka_small": 5}
	for i in 5:
		zul.consume(&"vodka_small")
	_check(zul.is_passed_out() and zul.products[&"vodka_small"] == 1, "the 4th vodka ends the night")
	_check(not zul.collect(&"can") and zul.speed_multiplier() == 0.0, "cannot act when passed out")
	_run(zul, 11)
	_check(not zul.is_passed_out() and zul.hangover > 30.0, "wakes up with a hangover")
	_check(events == ["out", "up"], "signals fire once each")


func _test_copy() -> void:
	var zul := ZulState.new()
	zul.collect(&"can")
	zul.money = 777
	var copy := ZulState.new()
	copy.from_dict(zul.to_dict())
	zul.collect(&"can")
	_check(copy.money == 777 and copy.empties_count() == 1, "copy is independent")
