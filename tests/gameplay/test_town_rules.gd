extends SceneTree
## godot --headless --path . --script res://tests/gameplay/test_town_rules.gd

const TownRules := preload("res://scripts/gameplay/town_rules.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")

const TRIES := 4000

var _failures := 0
var _random := RandomNumberGenerator.new()


func _init() -> void:
	_random.seed = 2026
	_test_balance()
	_test_refusals()
	_test_selling()
	_test_hotdog()
	_test_rest()
	_test_state()
	print("town_rules: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _traveller() -> ZulState:
	var zul := ZulState.new()
	zul.trip = { "r": 0, "d": 1, "t": true, "k": &"", "u": 0.0, "j": false }
	return zul


## Wyjazd ma sie oplacac na styk: z reklamowka ledwo zwraca bilet, a z pelnym wozkiem juz zarabia.
func _test_balance() -> void:
	var zul := _traveller()
	zul.empties = { &"can": ZulState.BAG_CAPACITY }
	var gain := TownRules.offer(&"buyback", zul) - zul.empties_value() - TownRules.ticket_price(zul)
	_check(gain >= 0 and gain <= 300, "z reklamowka zysk jest symboliczny (%d gr)" % gain)
	zul.cart = true
	zul.empties = { &"can": ZulState.CART_BAG_CAPACITY }
	gain = TownRules.offer(&"buyback", zul) - zul.empties_value() - TownRules.ticket_price(zul)
	_check(gain > 800 and gain < 2000, "z wozkiem wychodzi na flaszke, ale nie na dwie (%d gr)" % gain)
	var risk := TownRules.INSPECTOR_CHANCE * DayRules.fine(1)
	_check(risk > TownRules.TICKET and risk < TownRules.TICKET * 1.5, "gapa srednio kosztuje troche wiecej niz bilet (%d gr)" % risk)


func _test_refusals() -> void:
	var zul := _traveller()
	zul.money = 5000
	_check(TownRules.refusal(&"buyback", zul, 1, 100.0) != "", "bez puszek nie ma po co isc do skupu")
	_check(TownRules.refusal(&"pawn", zul, 1, 100.0) != "", "bez zlomu do lombardu tez")
	_check(TownRules.refusal(&"sing", zul, 1, 100.0) == "", "spiewac mozna zawsze")
	_check(TownRules.refusal(&"sing", zul, 1, 5.0) != "", "ale nie tuz przed odjazdem")
	_check(TownRules.refusal(&"skok_na_bank", zul, 1, 100.0) != "", "nieznane zajecie odpada")
	zul.promile = 3.0
	_check(TownRules.refusal(&"bar", zul, 1, 100.0) != "", "barman nie nalewa pijanym")
	zul.flask_halves = 1
	_check(TownRules.refusal(&"flask", zul, 1, 100.0) != "", "jedna flaszka na wieczor")
	zul.flask_halves = 0
	zul.money = TownRules.cost(&"flask", zul, 1) - 1
	_check(TownRules.refusal(&"flask", zul, 1, 100.0) != "", "bez kasy nie ma flaszki")
	TownRules.start(&"sing", zul, 1, 50.0)
	_check(TownRules.refusal(&"sing", zul, 1, 100.0) != "", "jedno na raz")
	_check(is_equal_approx(zul.trip.u, 50.0 + TownRules.PLACES[&"sing"]["seconds"]), "zajecie trwa tyle, ile ma")
	zul = _traveller()
	zul.blackout_left = 5.0
	_check(TownRules.refusal(&"sing", zul, 1, 100.0) != "", "nieprzytomny nie spiewa")
	zul.trip = {}
	_check(TownRules.refusal(&"sing", zul, 1, 100.0) != "", "a kto nie pojechal, ten nie jest w miescie")


func _test_selling() -> void:
	var zul := _traveller()
	zul.empties = { &"can": 10, &"crushed_can": 1 }
	zul.scrap = { &"battery": 1 }
	zul.stolen_scrap = { &"battery": 1 }
	TownRules.start(&"buyback", zul, 1, 0.0)
	var result := TownRules.finish(zul)
	_check(result[1] == 765 and zul.money == 765 and zul.empties.is_empty(), "skup placi poltora raza wiecej (%d)" % zul.money)
	_check(zul.stats["earned"] == 765 and zul.stats["cans"] == 11, "a utarg liczy sie do wyborow")
	TownRules.start(&"pawn", zul, 1, 0.0)
	_check(TownRules.finish(zul)[1] == 1680 and zul.scrap.is_empty() and zul.stolen_scrap.is_empty(), "lombard bierze zlom, kradziony tez")
	_check(zul.trip.k == &"", "po wszystkim jest wolna chwila")


func _test_hotdog() -> void:
	var jams := 0
	var doubles := 0
	for i in TRIES:
		var zul := _traveller()
		zul.money = TownRules.HOTDOG_PRICE
		zul.hunger = 100.0
		TownRules.start(&"hotdog", zul, 1, 0.0)
		_check(zul.money == 0, "automat bierze z gory")
		TownRules.finish(zul, _random)
		if not zul.trip.j:
			_check(is_equal_approx(zul.hunger, 100.0 - TownRules.HOTDOG_FOOD), "hot dog syci")
			continue
		jams += 1
		_check(zul.hunger == 100.0 and TownRules.cost(&"hotdog", zul, 1) == 0, "zaciety automat nic nie daje, ale kopniak jest darmowy")
		TownRules.start(&"hotdog", zul, 1, 0.0)
		TownRules.finish(zul, _random)
		_check(not zul.trip.j, "kopie sie raz")
		doubles += 1 if zul.hunger < 50.0 else 0
	_check(absf(float(jams) / TRIES - TownRules.JAM_CHANCE) < 0.03, "zacina sie tak czesto, jak ma")
	_check(absf(float(doubles) / jams - TownRules.KICK_CHANCE) < 0.05, "a kopniak czasem pomaga")


func _test_rest() -> void:
	var zul := _traveller()
	zul.money = 10000
	zul.promile = 0.0
	zul.vow_pay = 2000
	TownRules.start(&"flask", zul, 3, 0.0)
	TownRules.finish(zul)
	_check(zul.flask_halves == 2 and 10000 - zul.money > DayRules.flask_price(3), "flaszka w miescie jest drozsza niz u Magdy")
	TownRules.start(&"bar", zul, 1, 0.0)
	TownRules.finish(zul)
	_check(is_equal_approx(zul.promile, TownRules.BEER_PROMILE) and zul.vow_pay == 0, "piwo w barze to piwo, takze dla ksiedza")
	var before := zul.money
	TownRules.start(&"sing", zul, 1, 0.0)
	var result := TownRules.finish(zul, _random)
	_check(result[1] >= 80 and result[1] <= 320 and zul.money == before + result[1], "za spiew wpada pare groszy")


func _test_state() -> void:
	var zul := _traveller()
	var copy := ZulState.new()
	copy.from_dict(zul.to_dict())
	copy.trip.k = &"sing"
	_check(zul.trip.k == &"" and copy.trip.r == 0, "wycieczka idzie ze stanem gracza, ale jako kopia")
	zul.reset()
	_check(zul.trip.is_empty(), "od nowa zaczyna sie we wsi")
