extends RefCounted
## Jak gra robi się trudniejsza z każdym dniem. Dni liczymy od 1.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Crew := preload("res://scripts/gameplay/crew.gd")

const FLASK_PRICE := 1500
const FLASK_GROWTH := 1.2
const SOBERING_GROWTH := 0.15


## Cena wieczornej flaszki dla jednej osoby, zaokrąglona do 50 groszy.
static func flask_price(day: int) -> int:
	return roundi(FLASK_PRICE * pow(FLASK_GROWTH, day - 1) / 50.0) * 50


## Przyzwyczajenie: promile spadają szybciej, więc trzeba pić więcej.
static func sobering_multiplier(day: int) -> float:
	return 1.0 + SOBERING_GROWTH * (day - 1)


## Płaci za flaszkę najpierw z własnej kieszeni, a gdy brakuje, ze wspólnej kasy.
## Zwraca false, gdy noc jest na sucho.
static func settle_evening(player_id: int, zul: ZulState, crew: Crew, day: int) -> bool:
	if zul.is_out():
		return false
	var price := flask_price(day)
	if zul.money < price and crew != null:
		crew.take_out(player_id, zul, price - zul.money)
	var paid := zul.money >= price
	if paid:
		zul.add_money(-price)
	zul.sleep_through_night(paid)
	return paid
