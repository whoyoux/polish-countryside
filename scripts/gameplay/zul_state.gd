extends RefCounted
## Stan jednego żula: promile, kac, głód, kasa i to, co ma przy sobie.
##
## Nie zna scen ani sieci. W grze wieloosobowej zmienia go tylko gospodarz,
## a pozostali dostają kopię przez to_dict() i from_dict().

signal changed
signal passed_out
signal woke_up

const Catalog := preload("res://scripts/gameplay/catalog.gd")

const BAG_CAPACITY := 20
const MAX_STAT := 100.0

const SOBERING_PER_SEC := 0.006
## Poniżej tylu promili kac rośnie, od tylu wzwyż mija.
const HANGOVER_THRESHOLD := 0.2
const HANGOVER_GAIN_PER_SEC := 0.33
const HANGOVER_RELIEF_PER_SEC := 2.5
const HUNGER_PER_SEC := 0.17

const BLACKOUT_PROMILE := 4.0
const BLACKOUT_SECONDS := 10.0
const WAKE_UP_PROMILE := 1.0
const BLACKOUT_HANGOVER := 40.0

var promile := 0.0
var hangover := 0.0
var hunger := 0.0
var money := 0
## Ile sekund zostało do pobudki po urwanym filmie.
var blackout_left := 0.0
## Puste opakowania w reklamówce: rodzaj -> liczba.
var empties := {}
## Kupiony towar: rodzaj -> liczba.
var products := {}


func is_passed_out() -> bool:
	return blackout_left > 0.0


func empties_count() -> int:
	var total := 0
	for amount: int in empties.values():
		total += amount
	return total


## Wartość całej reklamówki w skupie.
func empties_value() -> int:
	var total := 0
	for kind: StringName in empties:
		total += Catalog.EMPTIES[kind] * empties[kind]
	return total


func tick(delta: float) -> void:
	if is_passed_out():
		blackout_left = maxf(blackout_left - delta, 0.0)
		if not is_passed_out():
			promile = WAKE_UP_PROMILE
			hangover = minf(hangover + BLACKOUT_HANGOVER, MAX_STAT)
			woke_up.emit()
		return
	promile = maxf(promile - SOBERING_PER_SEC * delta, 0.0)
	if promile < HANGOVER_THRESHOLD:
		hangover = minf(hangover + HANGOVER_GAIN_PER_SEC * delta, MAX_STAT)
	else:
		hangover = maxf(hangover - HANGOVER_RELIEF_PER_SEC * delta, 0.0)
	hunger = minf(hunger + HUNGER_PER_SEC * delta, MAX_STAT)


## Zwraca false, gdy reklamówka jest pełna albo żul leży nieprzytomny.
func collect(kind: StringName) -> bool:
	if is_passed_out() or not Catalog.EMPTIES.has(kind) or empties_count() >= BAG_CAPACITY:
		return false
	empties[kind] = empties.get(kind, 0) + 1
	changed.emit()
	return true


## Oddaje całą reklamówkę i zwraca zarobioną kwotę.
func sell_empties() -> int:
	if is_passed_out():
		return 0
	var earned := empties_value()
	if earned == 0:
		return 0
	empties.clear()
	money += earned
	changed.emit()
	return earned


func buy(product: StringName) -> bool:
	if is_passed_out() or not Catalog.PRODUCTS.has(product):
		return false
	var price: int = Catalog.PRODUCTS[product]["price"]
	if money < price:
		return false
	money -= price
	products[product] = products.get(product, 0) + 1
	changed.emit()
	return true


## Wypija albo zjada kupiony towar. Puste opakowanie trafia do reklamówki.
## Gdy się w niej nie mieści, przepada.
func consume(product: StringName) -> bool:
	if is_passed_out() or products.get(product, 0) < 1:
		return false
	products[product] -= 1
	if products[product] == 0:
		products.erase(product)
	var info: Dictionary = Catalog.PRODUCTS[product]
	promile += info["promile"]
	hunger = maxf(hunger - info["food"], 0.0)
	if info["empty"] != &"":
		collect(info["empty"])
	if promile >= BLACKOUT_PROMILE:
		blackout_left = BLACKOUT_SECONDS
		passed_out.emit()
	changed.emit()
	return true


## 0 = idzie prosto, 1 = ledwo stoi.
func sway() -> float:
	return clampf((promile - 0.5) / (BLACKOUT_PROMILE - 0.5), 0.0, 1.0)


## Mnożnik prędkości: kac i głód spowalniają, każde najwyżej o 25%.
func speed_multiplier() -> float:
	if is_passed_out():
		return 0.0
	return 1.0 - 0.25 * hangover / MAX_STAT - 0.25 * hunger / MAX_STAT


func to_dict() -> Dictionary:
	return {
		"promile": promile,
		"hangover": hangover,
		"hunger": hunger,
		"money": money,
		"blackout_left": blackout_left,
		"empties": empties.duplicate(),
		"products": products.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	promile = data["promile"]
	hangover = data["hangover"]
	hunger = data["hunger"]
	money = data["money"]
	blackout_left = data["blackout_left"]
	empties = data["empties"].duplicate()
	products = data["products"].duplicate()
	changed.emit()
