extends RefCounted
## Jak gra robi sie trudniejsza z kazdym dniem. Dni liczymy od 1.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Crew := preload("res://scripts/gameplay/crew.gd")

const DAY_SECONDS := 600.0
const FLASK_PRICE := 1500
const FLASK_GROWTH := 1.2
const SOBERING_GROWTH := 0.15
const FINE := 1500
const BAIL := 3000
const VOW_PAY := 2000


## Prawo nowego soltysa (Election) potrafi obnizyc cene flaszki.
static var flask_rate := 1.0


## Cena wieczornej flaszki, zaokraglona do 50 groszy.
static func flask_price(day: int) -> int:
	return roundi(_grown(FLASK_PRICE, day) * flask_rate / 50.0) * 50


static func fine(day: int) -> int:
	return _grown(FINE, day)


## Tyle kosztuje wyciagniecie kumpla z izby wytrzezwien.
static func bail(day: int) -> int:
	return _grown(BAIL, day)


## Tyle placi ksiadz za trzezwosc.
static func vow_pay(day: int) -> int:
	return _grown(VOW_PAY, day)


static func _grown(amount: int, day: int) -> int:
	return roundi(amount * pow(FLASK_GROWTH, day - 1) / 50.0) * 50


## Przyzwyczajenie: promile spadaja szybciej, wiec trzeba pic wiecej.
static func sobering_multiplier(day: int) -> float:
	return 1.0 + SOBERING_GROWTH * (day - 1)


## Placi najpierw z wlasnej kieszeni, a gdy brakuje, doklada ze wspolnej kasy.
static func buy_flask(player_id: int, zul: ZulState, crew: Crew, day: int) -> bool:
	if not zul.can_act() or zul.flask_halves > 0:
		return false
	var price := flask_price(day)
	if zul.money < price:
		crew.take_out(player_id, zul, price - zul.money)
	if zul.money < price:
		return false
	zul.flask_halves = 2
	zul.add_money(-price)
	return true
