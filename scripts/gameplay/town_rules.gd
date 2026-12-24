extends RefCounted
## Wycieczka PKS-em do miasta: bilet i to, co da sie tam zalatwic. Same zasady, bez scen i sieci.
## Trwajaca wycieczka lezy w ZulState.trip, wiec nie ginie, gdy ktos wyjdzie z gry w polowie:
## "r" kurs (Bus.RUNS), "d" dzien, "t" czy jest bilet, "k" zajecie z PLACES albo &"", "u" sekunda dnia,
## o ktorej sie skonczy, i "j", gdy automat polknal monety.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")

## Bilet jest od razu powrotny. Wozek zajmuje drugie miejsce.
const TICKET := 400
## Rzadziej niz co trzeci kurs, wiec przy mandacie na gape wychodzi tylko troche drozej niz z biletem.
const INSPECTOR_CHANCE := 0.3
## Skup i lombard placa tyle razy wiecej niz na wsi. Z sama reklamowka to ledwo zwraca bilet,
## bo w tym czasie na wsi leza niczyje puszki.
const CANS_RATE := 1.5
const SCRAP_RATE := 1.4
const FLASK_RATE := 1.15
const HOTDOG_PRICE := 500
const HOTDOG_FOOD := 45.0
## Automat: szansa, ze polknie monety, i szansa, ze kopniety odda z nawiazka.
const JAM_CHANCE := 0.35
const KICK_CHANCE := 0.6
const BEER_PRICE := 550
const BEER_PROMILE := 0.3
## Powyzej tylu promili barman nie nalewa, zeby nikomu nie urwal sie film w miescie.
const BEER_LIMIT := 2.5
## W dziesiatkach groszy.
const SING_PAY := Vector2i(8, 32)

## Co mozna robic i ile sekund to zajmuje.
const PLACES := {
	&"buyback": { "name": "Skup „Eko-Grosz”", "seconds": 24.0 },
	&"pawn": { "name": "Lombard „Antyk”", "seconds": 18.0 },
	&"flask": { "name": "Monopolowy", "seconds": 12.0 },
	&"hotdog": { "name": "Automat: hot dogi", "seconds": 7.0 },
	&"bar": { "name": "Bar „Peron”", "seconds": 12.0 },
	&"sing": { "name": "Śpiew pod dworcem", "seconds": 22.0 },
}


static func ticket_price(zul: ZulState) -> int:
	return TICKET * (2 if zul.cart else 1)


## Ile trzeba zaplacic z gory.
static func cost(what: StringName, zul: ZulState, day: int) -> int:
	match what:
		&"flask":
			return roundi(DayRules.flask_price(day) * FLASK_RATE / 50.0) * 50
		&"hotdog":
			return 0 if zul.trip.get("j", false) else HOTDOG_PRICE
		&"bar":
			return BEER_PRICE
	return 0


## Ile da skup albo lombard za to, co gracz ma ze soba.
static func offer(what: StringName, zul: ZulState) -> int:
	match what:
		&"buyback":
			return roundi(zul.empties_value() * CANS_RATE)
		&"pawn":
			return roundi(zul.scrap_value() * SCRAP_RATE)
	return 0


## Dlaczego nie da sie tego teraz zrobic (klucz tlumaczenia), albo "". `left` to sekundy do odjazdu PKS-u.
static func refusal(what: StringName, zul: ZulState, day: int, left: float) -> String:
	if not PLACES.has(what) or zul.trip.is_empty() or zul.trip.k != &"":
		# Na ekranie widac, co gracz robi, wiec tego powodu nikt nie czyta.
		return "-"
	if not zul.can_act():
		return "Najpierw się obudź."
	if left < PLACES[what]["seconds"]:
		return "Nie zdążysz przed PKS-em."
	if what == &"buyback" and zul.empties_count() == 0:
		return "Nie masz ani jednej puszki."
	if what == &"pawn" and zul.scrap_weight() == 0:
		return "Nie masz nic ze złomu."
	if what == &"flask" and zul.flask_halves > 0:
		return "Flaszkę już masz."
	if what == &"bar" and zul.promile > BEER_LIMIT:
		return "Barman mówi, że już wystarczy."
	if zul.money < cost(what, zul, day):
		return "Nie stać cię."
	return ""


static func start(what: StringName, zul: ZulState, day: int, now: float) -> void:
	zul.add_money(-cost(what, zul, day))
	zul.trip.k = what
	zul.trip.u = now + PLACES[what]["seconds"]


## Koniec zajecia. Zwraca [co sie stalo (klucz tlumaczenia), ile groszy gracz zarobil].
static func finish(zul: ZulState, random := RandomNumberGenerator.new()) -> Array:
	var what: StringName = zul.trip.k
	zul.trip.k = &""
	match what:
		&"buyback":
			return ["Pani w okienku liczy dwa razy. Wyszło więcej niż u Magdy.", zul.sell_empties(CANS_RATE)]
		&"pawn":
			return ["Pan z lupą ogląda twój złom. „Antyk” – mówi i płaci.", zul.sell_scrap(SCRAP_RATE)]
		&"flask":
			zul.flask_halves = 2
			return ["Flaszka z miasta. Taka sama, ale z miasta.", 0]
		&"hotdog":
			return [_hotdog(zul, random), 0]
		&"bar":
			zul.promile += BEER_PROMILE
			zul.sober_seconds = 0.0
			zul.vow_pay = 0
			zul.note_deed("drinks")
			return ["Piwo z kija, w szkle. Czujesz się jak na weselu.", 0]
		&"sing":
			var pay := random.randi_range(SING_PAY.x, SING_PAY.y) * 10
			zul.add_money(pay)
			return [["Śpiewasz „Szła dzieweczka”. Płacą, żeby przestać.", "Gołębie uciekły, ludzie sypnęli drobnymi.", "Ktoś wrzucił guzik. Reszta to prawdziwe pieniądze."][random.randi() % 3], pay]
	return ["", 0]


static func _hotdog(zul: ZulState, random: RandomNumberGenerator) -> String:
	if zul.trip.get("j", false):
		zul.trip.j = false
		if random.randf() >= KICK_CHANCE:
			return "Kopiesz automat. Automat się nie boi."
		zul.eat(HOTDOG_FOOD * 2.0)
		return "Po kopniaku wypadły dwa hot dogi. Technika!"
	if random.randf() < JAM_CHANCE:
		zul.trip.j = true
		return "Automat połknął monety i mruga. Prosi się o kopniaka."
	zul.eat(HOTDOG_FOOD)
	return "Hot dog letni jak sierpień. Smakuje jak zwycięstwo."
