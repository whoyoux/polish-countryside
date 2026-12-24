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
## Z wozkiem ze zlomowiska miesci sie duzo wiecej.
const CART_BAG_CAPACITY := 80
const CART_SCRAP_CAPACITY := 120
## Wiekszy kosz (CartShop) i smar: tyle razy wiecej miejsca i taka czesc spowolnienia od zlomu.
const BASKET_BONUS := 1.5
const GREASE_SLOWDOWN := 0.4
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

## Ranek po pustej nocy, po polowie i po calej flaszce: [promile co najmniej, kac].
const MORNINGS: Array[Array] = [[0.0, 100.0], [0.7, 40.0], [1.5, 0.0]]

## Tyle kilogramow zlomu uniesie. Pelny ladunek spowalnia o SCRAP_SLOWDOWN.
const SCRAP_CAPACITY := 25
const SCRAP_SLOWDOWN := 0.3

## Tyle pouczen jednego dnia konczy sie izba wytrzezwien.
const WARNING_LIMIT := 3
const JAIL_SECONDS := 300.0
## Tyle sekund z 0 promili trzeba wytrzymac dla ksiedza.
const VOW_SECONDS := 180.0
const MAX_OPINION := 3
const CHEER_RELIEF := 15.0
const CHEER_PROMILE := 0.1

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
## Flaszka na wieczor w polowkach: 0, 1 albo 2 (cala).
var flask_halves := 0
## Zlom na plecach: rodzaj -> liczba.
var scrap := {}
## Ktora czesc zlomu jest skradziona z posesji: rodzaj -> liczba.
var stolen_scrap := {}
var cart := false
## Ulepszenia wozka: rodzaj z CartShop.GEAR -> true.
var cart_gear := {}
## Znaleziona gitara (Busking).
var guitar := false
## Pouczenia z tego dnia.
var warnings := 0
## Ile sekund zostalo w izbie wytrzezwien.
var jail_left := 0.0
## Ile groszy obiecal ksiadz. 0, gdy nie ma umowy.
var vow_pay := 0
var vow_left := 0.0
## Umowe z ksiedzem mozna zawrzec raz dziennie.
var vow_used := false
## Co mysla o nim mieszkancy: postac -> od -MAX_OPINION do MAX_OPINION. Zmienia to Residents.
var opinion := {}
## Dlug w zeszycie u pani Magdy, razem z odsetkami, i dzien splaty. Zasady sa w Debt.
var debt := 0
var debt_due := 0
## Do wyborow (Finale): "cans" oddane puszki i "earned" utarg z puszek i zlomu.
var stats := {}
## Kupiona i jeszcze niezdrapana zdrapka (ScratchCard.draw()) albo pusto.
var scratch_card := {}
## Trwajaca wycieczka PKS-em do miasta (TownRules) albo pusto.
var trip := {}
## Do kroniki (ChronicleRules): co zrobił dzisiaj i od początku gry. Zostają też po „Zacznij od nowa”.
var deeds := {}
var game_deeds := {}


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
	flask_halves = 0
	scrap = {}
	stolen_scrap = {}
	cart = false
	cart_gear = {}
	guitar = false
	warnings = 0
	jail_left = 0.0
	vow_pay = 0
	vow_left = 0.0
	vow_used = false
	opinion = {}
	debt = 0
	debt_due = 0
	scratch_card = {}
	trip = {}
	changed.emit()


func is_passed_out() -> bool:
	return blackout_left > 0.0


## Koniec gry dla tego gracza.
func is_out() -> bool:
	return sober_seconds >= SOBER_LIMIT


func is_jailed() -> bool:
	return jail_left > 0.0


## Lezy: urwal mu sie film albo to koniec gry.
func is_down() -> bool:
	return is_passed_out() or is_out()


func can_act() -> bool:
	return not is_down() and not is_jailed()


func bag_capacity() -> int:
	return roundi(CART_BAG_CAPACITY * _basket()) if cart else BAG_CAPACITY


func scrap_capacity() -> int:
	return roundi(CART_SCRAP_CAPACITY * _basket()) if cart else SCRAP_CAPACITY


func _basket() -> float:
	return BASKET_BONUS if cart_gear.has(&"basket") else 1.0


## Komunikat (klucz tlumaczenia), gdy nie miesci sie juz zadna puszka.
func full_bag_note() -> String:
	return "Wózek jest pełny puszek. Oddaj je u pani Magdy." if cart else "Reklamówka jest pełna. Oddaj puszki u pani Magdy."


## Pouczenie. Zwraca true, gdy to juz o jedno za duzo i gracz laduje w izbie wytrzezwien.
func warn() -> bool:
	if not can_act():
		return false
	warnings += 1
	if warnings >= WARNING_LIMIT:
		lock_up()
	changed.emit()
	return is_jailed()


func lock_up() -> void:
	jail_left = JAIL_SECONDS
	note_deed("jail")
	warnings = 0
	blackout_left = 0.0
	changed.emit()


## Umowa z ksiedzem: VOW_SECONDS bez promili za pay groszy.
func can_vow() -> bool:
	# Zegar trzezwosci juz tyka, a umowa nie moze byc niemozliwa do dotrzymania.
	return can_act() and not vow_used and vow_pay == 0 and sober_seconds + VOW_SECONDS < SOBER_LIMIT - 30.0


func take_vow(pay: int) -> bool:
	if not can_vow():
		return false
	vow_used = true
	vow_pay = pay
	vow_left = VOW_SECONDS
	changed.emit()
	return true


func vow_is_kept() -> bool:
	return vow_pay > 0 and vow_left <= 0.0


## Wyplata za dotrzymana umowe, w groszach.
func finish_vow() -> int:
	if not vow_is_kept() or not can_act():
		return 0
	var pay := vow_pay
	vow_pay = 0
	add_money(pay)
	return pay


func change_opinion(id: StringName, by: int) -> void:
	opinion[id] = clampi(int(opinion.get(id, 0)) + by, -MAX_OPINION, MAX_OPINION)
	changed.emit()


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
	if is_jailed():
		# W izbie nie ma co pic, wiec zegar trzezwosci stoi.
		jail_left = maxf(jail_left - delta, 0.0)
		if not is_jailed():
			changed.emit()
		return
	if promile > 0.0:
		sober_seconds = 0.0
		return
	sober_seconds += delta
	vow_left = maxf(vow_left - delta, 0.0)
	if is_out():
		vow_pay = 0
		note_deed("sober")
		went_sober.emit()
		changed.emit()


## Zwraca false, gdy reklamówka jest pełna albo gracz nie może nic robić.
func collect(kind: StringName) -> bool:
	if not _bag(kind):
		return false
	note_deed("cans")
	return true


func _bag(kind: StringName) -> bool:
	if not can_act() or not Catalog.EMPTIES.has(kind) or empties_count() >= bag_capacity():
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
	var loot: Dictionary = victim.remove_empties(mini(count, bag_capacity() - empties_count()))
	var total := 0
	for kind: StringName in loot:
		empties[kind] = empties.get(kind, 0) + loot[kind]
		total += loot[kind]
	if total > 0:
		if victim.is_passed_out():
			victim.robbed = true
		changed.emit()
	return total


## Wkłada opakowania (rodzaj -> liczba) do reklamówki, także komuś, kto akurat leży. Zwraca te, które się nie zmieściły.
func add_empties(loot: Dictionary) -> Dictionary:
	var rest := {}
	for kind: StringName in loot:
		var fits := clampi(bag_capacity() - empties_count(), 0, loot[kind])
		if fits > 0:
			empties[kind] = empties.get(kind, 0) + fits
		if fits < loot[kind]:
			rest[kind] = loot[kind] - fits
	changed.emit()
	return rest


## Oddaje całą reklamówkę i zwraca zarobioną kwotę. `rate` to ile razy lepiej płaci skup w mieście.
func sell_empties(rate := 1.0) -> int:
	if not can_act():
		return 0
	var earned := roundi(empties_value() * rate)
	if earned == 0:
		return 0
	_count("cans", empties_count())
	_count("earned", earned)
	empties.clear()
	add_money(earned)
	return earned


func _count(what: String, by: int) -> void:
	stats[what] = int(stats.get(what, 0)) + by


## Uczynek do kroniki.
func note_deed(what: String, by := 1) -> void:
	if by > 0:
		deeds[what] = int(deeds.get(what, 0)) + by
		game_deeds[what] = int(game_deeds.get(what, 0)) + by


## Darmowy posiłek.
func eat(food: float) -> void:
	hunger = maxf(hunger - food, 0.0)
	changed.emit()


## Ujemna kwota zabiera pieniądze, ale nigdy poniżej zera.
func add_money(amount: int) -> void:
	money = maxi(money + amount, 0)
	changed.emit()


## Toast z kumplem: mniejszy kac i odrobina promili, ale nigdy tyle, zeby urwal sie film.
## Kto obiecal ksiedzu trzezwosc, tylko macza usta.
func cheer() -> bool:
	if not can_act():
		return false
	hangover = maxf(hangover - CHEER_RELIEF, 0.0)
	if vow_pay == 0:
		promile = maxf(promile, minf(promile + CHEER_PROMILE, BLACKOUT_PROMILE - 0.1))
		sober_seconds = 0.0
	changed.emit()
	return true


## `today` to dzisiejsza cena (DayEvent). Bez niej obowiązuje zwykła.
func buy(product: StringName, today := -1) -> bool:
	if not can_act() or not Catalog.is_sold(product):
		return false
	var price := today if today >= 0 else Catalog.price_of(product)
	if money < price:
		return false
	products[product] = products.get(product, 0) + 1
	add_money(-price)
	return true


## Towar, za który gracz nie płaci, na przykład zapłata za fuchę.
func add_product(product: StringName, count := 1) -> void:
	products[product] = products.get(product, 0) + count
	changed.emit()


## wanted: rodzaj -> liczba.
func has_products(wanted: Dictionary) -> bool:
	return wanted.keys().all(func(product: StringName) -> bool: return products.get(product, 0) >= wanted[product])


## Zabiera wszystko z listy albo nic.
func take_products(wanted: Dictionary) -> bool:
	if not can_act() or not has_products(wanted):
		return false
	for product: StringName in wanted:
		products[product] -= wanted[product]
		if products[product] <= 0:
			products.erase(product)
	changed.emit()
	return true


## Wypija albo zjada kupiony towar. Puste opakowanie trafia do reklamówki.
## Gdy się w niej nie mieści, przepada razem z kaucją.
func consume(product: StringName) -> bool:
	if not can_act() or products.get(product, 0) < 1 or Catalog.is_ingredient(product):
		return false
	products[product] -= 1
	if products[product] == 0:
		products.erase(product)
	var info: Dictionary = Catalog.PRODUCTS[product]
	promile += info["promile"]
	if promile > 0.0:
		sober_seconds = 0.0
	if info["promile"] > 0.0:
		vow_pay = 0
		note_deed("drinks")
	hunger = maxf(hunger - info["food"], 0.0)
	if info["empty"] != &"":
		_bag(info["empty"])
	if promile >= BLACKOUT_PROMILE:
		blackout_left = BLACKOUT_SECONDS
		robbed = false
		note_deed("ditch")
		passed_out.emit()
	changed.emit()
	return true


## Wypija to, co ma na wieczor. Bez flaszki budzi sie trzezwy, skacowany i z tykajacym zegarem.
func sleep_through_night() -> void:
	var morning := MORNINGS[flask_halves]
	blackout_left = 0.0
	sober_seconds = 0.0
	promile = maxf(promile, morning[0]) if flask_halves > 0 else 0.0
	hangover = morning[1]
	if flask_halves > 0:
		vow_pay = 0
		note_deed("drinks", flask_halves)
	vow_used = false
	# Uraza po nocy slabnie, a wdziecznosc zostaje.
	for id: StringName in opinion.keys():
		if opinion[id] < 0:
			change_opinion(id, 1)
	warnings = 0
	flask_halves = 0
	changed.emit()


## Oddaje polowe flaszki komus, kto nie ma calej.
func give_flask_half(friend: RefCounted) -> bool:
	if friend == self or not can_act() or not friend.can_act() or flask_halves < 1 or friend.flask_halves >= 2:
		return false
	flask_halves -= 1
	friend.flask_halves += 1
	note_deed("shared")
	changed.emit()
	friend.changed.emit()
	return true


func scrap_weight() -> int:
	var total := 0
	for kind: StringName in scrap:
		total += Catalog.SCRAP[kind]["kg"] * scrap[kind]
	return total


func scrap_value() -> int:
	var total := 0
	for kind: StringName in scrap:
		total += Catalog.SCRAP[kind]["price"] * scrap[kind]
	return total


func add_scrap(kind: StringName, stolen := false) -> bool:
	if not can_act() or not Catalog.SCRAP.has(kind) or scrap_weight() + Catalog.SCRAP[kind]["kg"] > scrap_capacity():
		return false
	scrap[kind] = scrap.get(kind, 0) + 1
	if stolen:
		stolen_scrap[kind] = stolen_scrap.get(kind, 0) + 1
	changed.emit()
	return true


## Najpierw znika skradziony.
func remove_scrap(kind: StringName) -> void:
	if scrap.get(kind, 0) > 0:
		_less(scrap, kind)
		if stolen_scrap.has(kind):
			_less(stolen_scrap, kind)
		changed.emit()


static func _less(bag: Dictionary, kind: StringName) -> void:
	bag[kind] -= 1
	if bag[kind] == 0:
		bag.erase(kind)


## Oddaje wozek razem z tym, co nie miesci sie w reklamowce i na plecach. Ladunek dla give_cart()
## albo pusty slownik, gdy gracz nie ma wozka.
func take_cart() -> Dictionary:
	if not cart:
		return {}
	cart = false
	var gear := cart_gear
	cart_gear = {}
	var cargo := { "gear": gear, "empties": remove_empties(maxi(empties_count() - bag_capacity(), 0)), "scrap": {}, "stolen": {} }
	while scrap_weight() > scrap_capacity():
		# Kradziony jedzie z wozkiem w pierwszej kolejnosci.
		var kind: StringName = (scrap if stolen_scrap.is_empty() else stolen_scrap).keys()[0]
		if stolen_scrap.has(kind):
			cargo.stolen[kind] = cargo.stolen.get(kind, 0) + 1
		cargo.scrap[kind] = cargo.scrap.get(kind, 0) + 1
		remove_scrap(kind)
	changed.emit()
	return cargo


## Bierze wozek z ladunkiem. Nadmiar zawsze sie miesci: wozek ma miejsca tyle, co plecy i ten nadmiar razem.
func give_cart(cargo: Dictionary) -> bool:
	if cart or cargo.is_empty():
		return false
	cart = true
	cart_gear = cargo.get("gear", {}).duplicate()
	for pair: Array in [[empties, cargo.empties], [scrap, cargo.scrap], [stolen_scrap, cargo.stolen]]:
		for kind: StringName in pair[1]:
			pair[0][kind] = pair[0].get(kind, 0) + pair[1][kind]
	changed.emit()
	return true


## Dzielnicowy zabiera skradziony zlom, a z nim wozek z nadmiarem. Zwraca true, gdy przepadl tez wozek.
func confiscate() -> bool:
	for kind: StringName in stolen_scrap.keys():
		while stolen_scrap.has(kind):
			remove_scrap(kind)
	return not take_cart().is_empty()


func sell_scrap(rate := 1.0) -> int:
	if not can_act():
		return 0
	var earned := roundi(scrap_value() * rate)
	_count("earned", earned)
	note_deed("scrap", earned)
	scrap.clear()
	stolen_scrap.clear()
	add_money(earned)
	return earned


## 0 = idzie prosto, 1 = ledwo stoi.
func sway() -> float:
	return clampf((promile - 0.5) / (BLACKOUT_PROMILE - 0.5), 0.0, 1.0)


## Mnożnik prędkości: kac i głód spowalniają, każde najwyżej o 25%.
func speed_multiplier() -> float:
	if is_down():
		return 0.0
	return 1.0 - 0.25 * hangover / MAX_STAT - 0.25 * hunger / MAX_STAT - _load_slowdown() * scrap_weight() / scrap_capacity()


func _load_slowdown() -> float:
	return SCRAP_SLOWDOWN * (GREASE_SLOWDOWN if cart_gear.has(&"grease") else 1.0)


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
		"flask_halves": flask_halves,
		"scrap": scrap.duplicate(),
		"stolen_scrap": stolen_scrap.duplicate(),
		"cart": cart,
		"cart_gear": cart_gear.duplicate(),
		"guitar": guitar,
		"warnings": warnings,
		"jail_left": jail_left,
		"vow_pay": vow_pay,
		"vow_left": vow_left,
		"vow_used": vow_used,
		"opinion": opinion.duplicate(),
		"debt": debt,
		"debt_due": debt_due,
		"stats": stats.duplicate(),
		"scratch_card": scratch_card.duplicate(true),
		"trip": trip.duplicate(),
		"deeds": deeds.duplicate(),
		"game_deeds": game_deeds.duplicate(),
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
	flask_halves = data["flask_halves"]
	scrap = data["scrap"].duplicate()
	stolen_scrap = data["stolen_scrap"].duplicate()
	cart = data["cart"]
	cart_gear = data["cart_gear"].duplicate()
	guitar = data["guitar"]
	warnings = data["warnings"]
	jail_left = data["jail_left"]
	vow_pay = data["vow_pay"]
	vow_left = data["vow_left"]
	vow_used = data["vow_used"]
	opinion = data["opinion"].duplicate()
	debt = data["debt"]
	debt_due = data["debt_due"]
	stats = data["stats"].duplicate()
	scratch_card = data["scratch_card"].duplicate(true)
	trip = data["trip"].duplicate()
	deeds = data["deeds"].duplicate()
	game_deeds = data["game_deeds"].duplicate()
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
