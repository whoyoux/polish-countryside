extends RefCounted
## Stan jednego żula: promile, kac, głód, kasa i to, co ma przy sobie.
##
## Nie zna scen ani sieci. W grze wieloosobowej zmienia go tylko gospodarz,
## a pozostali dostają kopię przez to_dict() i from_dict().

signal changed
signal passed_out
## Gra powinna wtedy przenieść gracza w losowe miejsce.
signal woke_up
## Zbyt długo trzeźwy. Od nowa zaczyna się przez reset().
signal went_sober

const Catalog := preload("res://scripts/gameplay/catalog.gd")

const BAG_CAPACITY := 20
const MAX_STAT := 100.0
const START_PROMILE := 1.0

const SOBERING_PER_SEC := 0.002
## Poniżej tylu promili kac rośnie, od tylu wzwyż mija.
const HANGOVER_THRESHOLD := 0.2
const HANGOVER_GAIN_PER_SEC := 0.33
const HANGOVER_RELIEF_PER_SEC := 2.5
const HUNGER_PER_SEC := 0.17

## Tyle sekund bez przerwy z 0 promili kończy grę.
const SOBER_LIMIT := 300.0

const BLACKOUT_PROMILE := 4.0
const BLACKOUT_SECONDS := 15.0
const WAKE_UP_PROMILE := 1.0
const BLACKOUT_HANGOVER := 40.0

const MORNING_PROMILE := 1.5

var promile := START_PROMILE
var hangover := 0.0
var hunger := 0.0
var money := 0
var sober_seconds := 0.0
## Ile sekund zostało do pobudki po urwanym filmie.
var blackout_left := 0.0
## Czy ktoś okradł gracza, gdy leżał nieprzytomny.
var robbed := false
## Puste opakowania w reklamówce: rodzaj -> liczba.
var empties := {}
## Kupiony towar: rodzaj -> liczba.
var products := {}


func reset() -> void:
	promile = START_PROMILE
	hangover = 0.0
	hunger = 0.0
	money = 0
	sober_seconds = 0.0
	blackout_left = 0.0
	robbed = false
	empties = {}
	products = {}
	changed.emit()


func is_passed_out() -> bool:
	return blackout_left > 0.0


## Koniec gry dla tego gracza.
func is_out() -> bool:
	return sober_seconds >= SOBER_LIMIT


func can_act() -> bool:
	return not is_passed_out() and not is_out()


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


## sobering to mnożnik z DayRules.sobering_multiplier().
func tick(delta: float, sobering := 1.0) -> void:
	if is_out():
		return
	if is_passed_out():
		blackout_left = maxf(blackout_left - delta, 0.0)
		if not is_passed_out():
			_wake_up()
		return
	promile = maxf(promile - SOBERING_PER_SEC * sobering * delta, 0.0)
	if promile < HANGOVER_THRESHOLD:
		hangover = minf(hangover + HANGOVER_GAIN_PER_SEC * delta, MAX_STAT)
	else:
		hangover = maxf(hangover - HANGOVER_RELIEF_PER_SEC * delta, 0.0)
	hunger = minf(hunger + HUNGER_PER_SEC * delta, MAX_STAT)
	if promile > 0.0:
		sober_seconds = 0.0
		return
	sober_seconds += delta
	if is_out():
		went_sober.emit()
		changed.emit()


## Zwraca false, gdy reklamówka jest pełna albo gracz nie może nic robić.
func collect(kind: StringName) -> bool:
	if not can_act() or not Catalog.EMPTIES.has(kind) or empties_count() >= BAG_CAPACITY:
		return false
	empties[kind] = empties.get(kind, 0) + 1
	changed.emit()
	return true


## Zabiera graczowi do count opakowań i zwraca, co zabrano: rodzaj -> liczba.
func remove_empties(count: int) -> Dictionary:
	var removed := {}
	for i in mini(count, empties_count()):
		var biggest: StringName = empties.keys()[0]
		for kind: StringName in empties:
			if empties[kind] > empties[biggest]:
				biggest = kind
		empties[biggest] -= 1
		if empties[biggest] == 0:
			empties.erase(biggest)
		removed[biggest] = removed.get(biggest, 0) + 1
	if not removed.is_empty():
		changed.emit()
	return removed


## Kradzież: przekłada do count opakowań od victim do tego gracza i zwraca ich liczbę.
func steal_from(victim: RefCounted, count: int) -> int:
	if victim == self or not can_act():
		return 0
	var loot: Dictionary = victim.remove_empties(mini(count, BAG_CAPACITY - empties_count()))
	var total := 0
	for kind: StringName in loot:
		empties[kind] = empties.get(kind, 0) + loot[kind]
		total += loot[kind]
	if total > 0:
		if victim.is_passed_out():
			victim.robbed = true
		changed.emit()
	return total


## Oddaje całą reklamówkę i zwraca zarobioną kwotę.
func sell_empties() -> int:
	if not can_act():
		return 0
	var earned := empties_value()
	if earned == 0:
		return 0
	empties.clear()
	add_money(earned)
	return earned


## Ujemna kwota zabiera pieniądze, ale nigdy poniżej zera.
func add_money(amount: int) -> void:
	money = maxi(money + amount, 0)
	changed.emit()


func buy(product: StringName) -> bool:
	if not can_act() or not Catalog.PRODUCTS.has(product):
		return false
	var price := Catalog.price_of(product)
	if money < price:
		return false
	products[product] = products.get(product, 0) + 1
	add_money(-price)
	return true


## Wypija albo zjada kupiony towar. Puste opakowanie trafia do reklamówki.
## Gdy się w niej nie mieści, przepada razem z kaucją.
func consume(product: StringName) -> bool:
	if not can_act() or products.get(product, 0) < 1:
		return false
	products[product] -= 1
	if products[product] == 0:
		products.erase(product)
	var info: Dictionary = Catalog.PRODUCTS[product]
	promile += info["promile"]
	if promile > 0.0:
		sober_seconds = 0.0
	hunger = maxf(hunger - info["food"], 0.0)
	if info["empty"] != &"":
		collect(info["empty"])
	if promile >= BLACKOUT_PROMILE:
		blackout_left = BLACKOUT_SECONDS
		robbed = false
		passed_out.emit()
	changed.emit()
	return true


## Z flaszką rano jest dobrze. Bez niej budzi się trzeźwy, skacowany i z tykającym zegarem.
func sleep_through_night(had_flask: bool) -> void:
	blackout_left = 0.0
	sober_seconds = 0.0
	promile = maxf(promile, MORNING_PROMILE) if had_flask else 0.0
	hangover = 0.0 if had_flask else MAX_STAT
	changed.emit()


## 0 = idzie prosto, 1 = ledwo stoi.
func sway() -> float:
	return clampf((promile - 0.5) / (BLACKOUT_PROMILE - 0.5), 0.0, 1.0)


## Mnożnik prędkości: kac i głód spowalniają, każde najwyżej o 25%.
func speed_multiplier() -> float:
	if not can_act():
		return 0.0
	return 1.0 - 0.25 * hangover / MAX_STAT - 0.25 * hunger / MAX_STAT


func to_dict() -> Dictionary:
	return {
		"promile": promile,
		"hangover": hangover,
		"hunger": hunger,
		"money": money,
		"sober_seconds": sober_seconds,
		"blackout_left": blackout_left,
		"robbed": robbed,
		"empties": empties.duplicate(),
		"products": products.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	promile = data["promile"]
	hangover = data["hangover"]
	hunger = data["hunger"]
	money = data["money"]
	sober_seconds = data["sober_seconds"]
	blackout_left = data["blackout_left"]
	robbed = data["robbed"]
	empties = data["empties"].duplicate()
	products = data["products"].duplicate()
	changed.emit()


## Połowa puszek ginie, chyba że zabrał je już ktoś inny.
func _wake_up() -> void:
	promile = WAKE_UP_PROMILE
	hangover = minf(hangover + BLACKOUT_HANGOVER, MAX_STAT)
	if not robbed:
		remove_empties(ceili(empties_count() / 2.0))
	robbed = false
	woke_up.emit()
	changed.emit()
