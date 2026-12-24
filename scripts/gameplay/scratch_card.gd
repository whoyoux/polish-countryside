extends RefCounted
## Zdrapka od pani Magdy: dziewiec pol, a trzy takie same znaczki to wygrana. Same zasady, bez scen i sieci.
## Wynik zapada przy zakupie. Zdrapywanie tylko go odslania.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")

const CELLS := 9
const MATCH := 3
## Ceny rosna razem z flaszka, wiec zdrapka oplaca sie tak samo malo kazdego dnia.
const PRICE_SHARE := 0.2
const REFUND := &"refund"
const CASH := &"cash"
const FLASK := &"flask"
## Gotowka to tyle cen zdrapki.
const CASH_TIMES := 3
## Szanse na kazda wygrana, w promilach (a jakze). Reszta zdrapek przegrywa.
const CHANCES := { &"roll": 110, REFUND: 120, &"harnol": 80, CASH: 60, FLASK: 30 }


static func price(day: int) -> int:
	return roundi(DayRules.flask_price(day) * PRICE_SHARE / 10.0) * 10


## Ile warta jest wygrana, w groszach.
static func worth(prize: StringName, day: int) -> int:
	match prize:
		REFUND:
			return price(day)
		CASH:
			return price(day) * CASH_TIMES
		FLASK:
			return DayRules.flask_price(day)
	return Catalog.price_of(prize) if Catalog.PRODUCTS.has(prize) else 0


## Nowa zdrapka: znaczki "c", wygrana "p" (pusta, gdy nic) i jej wartosc "w" z dnia zakupu.
static func draw(day: int, random := RandomNumberGenerator.new()) -> Dictionary:
	var roll := random.randi_range(1, 1000)
	var prize := &""
	for kind: StringName in CHANCES:
		roll -= CHANCES[kind]
		if roll <= 0:
			prize = kind
			break
	return make(prize, day, random)


static func make(prize: StringName, day: int, random := RandomNumberGenerator.new()) -> Dictionary:
	var cells: Array[StringName] = []
	if prize != &"":
		for i in MATCH:
			cells.append(prize)
	# Innych znaczkow jest najwyzej po dwa, zeby zadne nie wygladaly na druga wygrana.
	var rest: Array[StringName] = []
	for kind: StringName in CHANCES:
		if kind != prize:
			for i in MATCH - 1:
				rest.append(kind)
	_shuffle(rest, random)
	cells.append_array(rest.slice(0, CELLS - cells.size()))
	_shuffle(cells, random)
	return { "c": cells, "p": prize, "w": worth(prize, day) }


static func _shuffle(cells: Array[StringName], random: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var kept := cells[i]
		cells[i] = cells[other]
		cells[other] = kept


static func buy(zul: ZulState, day: int, random := RandomNumberGenerator.new()) -> bool:
	if not zul.can_act() or not zul.scratch_card.is_empty() or zul.money < price(day):
		return false
	zul.scratch_card = draw(day, random)
	zul.add_money(-price(day))
	return true


## Oddaje wygrana i wyrzuca zdrapke. Zwraca, co bylo do wygrania (pusto, gdy nic).
static func cash_in(zul: ZulState) -> StringName:
	var prize: StringName = zul.scratch_card.p
	var value: int = zul.scratch_card.w
	zul.scratch_card = {}
	if prize == FLASK and zul.flask_halves == 0:
		zul.flask_halves = 2
	elif Catalog.PRODUCTS.has(prize):
		zul.add_product(prize)
	elif value > 0:
		# Kto ma juz flaszke na wieczor, dostaje jej rownowartosc.
		zul.add_money(value)
	return prize


## Oczekiwana wygrana z jednej zdrapki, w groszach.
static func expected_win(day: int) -> float:
	var total := 0.0
	for prize: StringName in CHANCES:
		total += CHANCES[prize] / 1000.0 * worth(prize, day)
	return total
