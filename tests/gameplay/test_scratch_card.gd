extends SceneTree
## godot --headless --path . --script res://tests/gameplay/test_scratch_card.gd

const ScratchCard := preload("res://scripts/gameplay/scratch_card.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")

const DRAWS := 40000

var _failures := 0
var _random := RandomNumberGenerator.new()


func _init() -> void:
	# Stale ziarno: rozklad ma wychodzic tak samo za kazdym razem.
	_random.seed = 2026
	_test_odds()
	_test_cells()
	_test_buy()
	_test_cash_in()
	print("scratch_card: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _test_odds() -> void:
	var hits := {}
	var paid := 0
	for i in DRAWS:
		var card := ScratchCard.draw(1, _random)
		hits[card.p] = hits.get(card.p, 0) + 1
		paid += card.w
	var losing := 1000
	for prize: StringName in ScratchCard.CHANCES:
		var chance: int = ScratchCard.CHANCES[prize]
		losing -= chance
		var seen: float = hits.get(prize, 0) * 1000.0 / DRAWS
		_check(absf(seen - chance) < 8.0, "%s wypada %.1f razy na tysiac zamiast %d" % [prize, seen, chance])
	_check(absf(hits[&""] * 1000.0 / DRAWS - losing) < 10.0, "reszta przegrywa")
	_check(losing > 500, "czesciej sie przegrywa, niz wygrywa")
	_check(absf(float(paid) / DRAWS - ScratchCard.expected_win(1)) < 10.0, "srednia wygrana zgadza sie z losowaniem")
	for day in range(1, 31):
		var share := ScratchCard.expected_win(day) / ScratchCard.price(day)
		_check(share > 0.35 and share < 0.8, "dzien %d: srednio wraca %.2f ceny" % [day, share])
		_check(ScratchCard.worth(ScratchCard.FLASK, day) == DayRules.flask_price(day), "dzien %d: do wygrania cala flaszka" % day)


func _test_cells() -> void:
	for prize: StringName in [&""] + ScratchCard.CHANCES.keys():
		for i in 200:
			var card := ScratchCard.make(prize, 1, _random)
			_check(card.c.size() == ScratchCard.CELLS, "dziewiec pol")
			for kind: StringName in ScratchCard.CHANCES:
				var same: int = card.c.count(kind)
				_check(same == ScratchCard.MATCH if kind == prize else same < ScratchCard.MATCH, "wygrana \"%s\", a %s jest %d razy" % [prize, kind, same])


func _test_buy() -> void:
	var zul := ZulState.new()
	zul.money = ScratchCard.price(1) - 1
	_check(not ScratchCard.buy(zul, 1, _random) and zul.scratch_card.is_empty(), "bez pieniedzy nie ma zdrapki")
	zul.money = 1000
	_check(ScratchCard.buy(zul, 1, _random) and zul.money == 1000 - ScratchCard.price(1), "zdrapka kosztuje")
	_check(not ScratchCard.buy(zul, 1, _random) and zul.money == 1000 - ScratchCard.price(1), "najpierw zdrap te, ktora masz")
	var copy := ZulState.new()
	copy.from_dict(zul.to_dict())
	_check(copy.scratch_card == zul.scratch_card, "zdrapka idzie z graczem")


func _test_cash_in() -> void:
	var expected := { &"": 0, ScratchCard.REFUND: ScratchCard.price(1), ScratchCard.CASH: ScratchCard.price(1) * 3 }
	for prize: StringName in expected:
		var zul := _with_card(prize)
		_check(ScratchCard.cash_in(zul) == prize and zul.money == expected[prize], "\"%s\" to %d gr" % [prize, expected[prize]])
		_check(zul.scratch_card.is_empty(), "zdrapana zdrapka znika")
	for product: StringName in [&"roll", &"harnol"]:
		var zul := _with_card(product)
		ScratchCard.cash_in(zul)
		_check(zul.products == { product: 1 } and zul.money == 0, "%s trafia do kieszeni" % product)
	var lucky := _with_card(ScratchCard.FLASK)
	ScratchCard.cash_in(lucky)
	_check(lucky.flask_halves == 2 and lucky.money == 0, "cala flaszka na wieczor")
	lucky.scratch_card = ScratchCard.make(ScratchCard.FLASK, 1, _random)
	ScratchCard.cash_in(lucky)
	_check(lucky.flask_halves == 2 and lucky.money == DayRules.flask_price(1), "druga flaszka zamienia sie w pieniadze")


func _with_card(prize: StringName) -> ZulState:
	var zul := ZulState.new()
	zul.money = 0
	zul.products = {}
	zul.scratch_card = ScratchCard.make(prize, 1, _random)
	return zul
