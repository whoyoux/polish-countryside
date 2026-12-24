extends SceneTree
## godot --headless --path . --script res://tests/gameplay/test_zul_state.gd

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Duel := preload("res://scripts/gameplay/duel.gd")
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
	_test_scrap()
	_test_duel()
	_test_cart()
	_test_cart_moves()
	_test_jail()
	_test_vow()
	_test_cheer()
	print("zul_state: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _run(zul: ZulState, seconds: int) -> void:
	for i in seconds * 10:
		zul.tick(0.1)


func _test_cart() -> void:
	var zul := ZulState.new()
	zul.cart = true
	for i in 100:
		zul.collect(&"can")
		zul.add_scrap(&"radiator")
	_check(zul.empties_count() == 80 and zul.scrap_weight() > 100 and zul.scrap_weight() <= 120, "a cart holds much more")
	_check(zul.speed_multiplier() > 0.65, "a full cart can still be pushed")
	var copy := ZulState.new()
	copy.from_dict(zul.to_dict())
	_check(copy.cart, "the cart is copied")
	zul.reset()
	_check(not zul.cart and zul.bag_capacity() == 20, "a new start is without the cart")


func _test_cart_moves() -> void:
	var victim := ZulState.new()
	var thief := ZulState.new()
	victim.cart = true
	victim.empties = {&"can": 70}
	victim.add_scrap(&"radiator", true)
	victim.add_scrap(&"radiator", true)
	victim.add_scrap(&"pipe")
	var weight := victim.scrap_weight()
	thief.empties = {&"can": 20}
	_check(thief.give_cart(victim.take_cart()), "the cart changes hands")
	_check(victim.empties_count() == 20 and thief.empties_count() == 70, "the bag stays, the rest goes with the cart")
	_check(victim.scrap_weight() <= ZulState.SCRAP_CAPACITY and victim.scrap_weight() + thief.scrap_weight() == weight, "no scrap is lost or made")
	_check(thief.stolen_scrap.size() > 0, "stolen scrap stays stolen")
	_check(victim.take_cart().is_empty() and not thief.give_cart({"empties": {}, "scrap": {}, "stolen": {}}), "one cart each")
	thief.add_scrap(&"pot")
	_check(thief.confiscate() and not thief.cart and thief.stolen_scrap.is_empty() and thief.scrap == {&"pot": 1}, "the officer takes only what is stolen and the cart")
	_check(not victim.confiscate() or victim.stolen_scrap.is_empty(), "nothing stolen is left")


func _test_jail() -> void:
	var zul := ZulState.new()
	_check(not zul.warn() and not zul.warn() and zul.can_act(), "two warnings are fine")
	zul.sleep_through_night()
	_check(zul.warnings == 0, "a new day forgets warnings")
	_check(not zul.warn() and not zul.warn() and zul.warn(), "the third one locks up")
	_check(zul.is_jailed() and not zul.can_act() and not zul.is_down() and not zul.collect(&"can"), "no actions in the cell")
	zul.promile = 0.0
	zul.sober_seconds = 100.0
	_run(zul, 299)
	_check(zul.is_jailed() and not zul.warn() and zul.sober_seconds == 100.0, "the sober clock waits")
	_run(zul, 2)
	_check(zul.can_act() and zul.warnings == 0, "free after 5 minutes")


func _test_vow() -> void:
	var zul := ZulState.new()
	_check(zul.take_vow(2000) and not zul.take_vow(2000), "one vow at a time")
	_run(zul, 60)
	_check(zul.vow_left == ZulState.VOW_SECONDS, "drunk time does not count")
	zul.promile = 0.0
	_run(zul, 170)
	_check(zul.finish_vow() == 0, "too early for the money")
	_run(zul, 11)
	_check(zul.finish_vow() == 2000 and zul.money == 2000 and zul.finish_vow() == 0, "paid once")
	_check(not zul.can_vow(), "one vow a day")
	zul.sleep_through_night()
	zul.take_vow(2000)
	zul.products = {&"harnol": 1}
	zul.consume(&"harnol")
	_check(zul.vow_pay == 0, "a beer breaks the vow")
	_check(DayRules.vow_pay(3) > DayRules.vow_pay(2) and DayRules.vow_pay(2) > DayRules.vow_pay(1), "sobriety pays more each day")
	var late := ZulState.new()
	late.promile = 0.0
	late.sober_seconds = 200.0
	_check(not late.can_vow(), "no vow that cannot be kept")


func _test_cheer() -> void:
	var zul := ZulState.new()
	zul.promile = 1.0
	zul.hangover = 40.0
	_check(zul.cheer() and is_equal_approx(zul.promile, 1.1) and zul.hangover == 25.0, "a toast helps a bit")
	zul.promile = 3.95
	zul.cheer()
	_check(zul.promile == 3.95 and not zul.is_passed_out(), "but never knocks anyone out")
	var sober := ZulState.new()
	sober.promile = 0.0
	sober.take_vow(2000)
	sober.cheer()
	_check(sober.promile == 0.0 and sober.vow_pay == 2000, "a vow survives a toast")
	sober.lock_up()
	_check(not sober.cheer(), "no toasts in jail")


func _test_loop() -> void:
	var zul := ZulState.new()
	for i in 8:
		_check(zul.collect(&"can"), "collects a can")
	_check(zul.sell_empties() == 400, "8 cans are worth 4 zl")
	_check(zul.empties_count() == 0 and zul.sell_empties() == 0, "empties sell only once")
	_check(zul.buy(&"harnol") and zul.money == 71, "Harnol costs 2.79 + 0.50 deposit")
	_check(zul.consume(&"harnol") and is_equal_approx(zul.promile, 1.2), "beer adds promile")
	_check(zul.empties.get(&"can", 0) == 1, "beer leaves a can")
	_check(not zul.consume(&"harnol"), "the same beer cannot be drunk twice")
	zul.money = 120
	zul.hunger = 50.0
	_check(zul.buy(&"roll") and zul.consume(&"roll") and is_equal_approx(zul.hunger, 30.0), "food helps")
	_check(Catalog.format_money(1205) == "12,05 zł", "money format")


func _test_no_money() -> void:
	var zul := ZulState.new()
	zul.money = 328
	_check(not zul.buy(&"harnol") and zul.money == 328 and zul.products.is_empty(), "no credit")
	_check(not zul.buy(&"nope") and not zul.collect(&"nope"), "unknown kinds are refused")


func _test_bag_limit() -> void:
	var zul := ZulState.new()
	for i in ZulState.BAG_CAPACITY:
		zul.collect(&"can")
	_check(not zul.collect(&"can") and zul.empties_count() == ZulState.BAG_CAPACITY, "bag is full")
	zul.empties = { &"can": ZulState.BAG_CAPACITY - 1 }
	var rest := zul.add_empties({ &"can": 2, &"glass_bottle": 1 })
	_check(zul.empties == { &"can": ZulState.BAG_CAPACITY } and rest == { &"can": 1, &"glass_bottle": 1 }, "won empties that do not fit are left over")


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
		if beer != &"harnol" and beer != &"zuber":
			for cheap: StringName in [&"harnol", &"zuber"]:
				_check(Catalog.price_of(cheap) < Catalog.price_of(beer), "%s is cheaper than %s" % [cheap, beer])
				_check(Catalog.PRODUCTS[cheap]["promile"] < Catalog.PRODUCTS[beer]["promile"], "%s is weaker than %s" % [cheap, beer])


func _test_sober_ends_game() -> void:
	var zul := ZulState.new()
	var ends: Array[int] = []
	zul.went_sober.connect(func() -> void: ends.append(1))
	zul.promile = 0.0
	_run(zul, 290)
	_check(not zul.is_out(), "still in the game before 5 minutes")
	zul.products = {&"zuber": 1}
	zul.consume(&"zuber")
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
	_check(not DayRules.buy_flask(1, zul, crew, 1) and zul.money == 1000, "no flask outside the crew")
	crew.join(1)
	_check(DayRules.buy_flask(1, zul, crew, 1) and crew.fund == 100 and zul.money == 0, "crew covers the rest")
	zul.money = 5000
	_check(not DayRules.buy_flask(1, zul, crew, 1), "one flask is enough")
	var friend := ZulState.new()
	_check(zul.give_flask_half(friend) and zul.flask_halves == 1 and friend.flask_halves == 1, "flask can be split")
	var dry := ZulState.new()
	_check(not dry.give_flask_half(friend), "nothing to share")
	zul.promile = 0.1
	zul.sleep_through_night()
	dry.sleep_through_night()
	_check(zul.promile == 0.7 and zul.hangover == 40.0 and zul.flask_halves == 0, "half a flask, so-so morning")
	_check(dry.promile == 0.0 and dry.hangover == 100.0, "dry night")
	zul.flask_halves = 2
	zul.sleep_through_night()
	_check(zul.promile == 1.5 and zul.hangover == 0.0, "whole flask, good morning")


func _test_scrap() -> void:
	var zul := ZulState.new()
	_check(zul.add_scrap(&"radiator") and zul.add_scrap(&"battery") and zul.scrap_weight() == 24, "carries 24 kg")
	_check(not zul.add_scrap(&"pot"), "too heavy")
	_check(zul.speed_multiplier() < 0.75, "scrap slows down")
	zul.remove_scrap(&"battery")
	_check(zul.sell_scrap() == 1000 and zul.money == 1000 and zul.scrap_weight() == 0, "sells scrap")


func _test_duel() -> void:
	var duel := Duel.new()
	for i in Duel.WIN_HITS:
		for step in 600:
			if duel.in_zone():
				duel.press()
				break
			duel.tick(0.01)
		for step in 60:
			duel.tick(0.01)
	_check(duel.is_won() and duel.his_hits == 0, "good timing wins")
	duel = Duel.new()
	for step in 1300:
		duel.tick(0.01)
	_check(duel.is_over() and not duel.is_won(), "waiting loses")
