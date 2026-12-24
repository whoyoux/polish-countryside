extends RefCounted
## Zdarzenie dnia: co sie dzis dzieje we wsi, jak o tym pisze gazetka i co to zmienia w cenach, puszkach i patrolu.
## Same zasady, bez scen i sieci. Losuje i rozsyla je DayEvents, a wyglad wsi zmienia EventScene.

const Catalog := preload("res://scripts/gameplay/catalog.gd")

const PROMO := &"promo"
const STRIKE := &"strike"
const INSPECTION := &"inspection"
const BLACKOUT := &"blackout"
const HARVEST := &"harvest"
const RAIN := &"rain"
const BIRTHDAY := &"birthday"

## Naglowek na pierwsza strone i na plakietke pod data oraz zdanie, ktore mowi, co to zmienia.
const EVENTS := {
	PROMO: { "title": "%s −40%%", "about": "Tylko dziś u pani Magdy: %s za %s. Jutro cena wraca, wstyd zostaje." },
	STRIKE: { "title": "Strajk śmieciarzy", "about": "Nikt nie sprząta. Puszki leżą wszędzie, a w śmietnikach jest ich dwa razy więcej." },
	INSPECTION: { "title": "Kontrola z gminy", "about": "Po wsi chodzi inspektor. Kto pije na widoku, na tego zawoła dzielnicowego." },
	BLACKOUT: { "title": "Awaria prądu", "about": "Lodówki stoją. Ciepłe piwo 30% taniej, a kiełbasa za pół ceny, póki leży spokojnie." },
	HARVEST: { "title": "Dożynki", "about": "Przy drodze do stodoły czeka poczęstunek, porcja na głowę. Do każdej fuchy sołtys dorzuca piątaka." },
	RAIN: { "title": "Ulewa", "about": "Asfalt śliski jak lód. Za to dzielnicowy widzi najwyżej własne buty." },
	BIRTHDAY: { "title": "Mietek ma urodziny", "about": "Dziś nie kradnie i nie ucieka. Złóż mu życzenia, a postawi ci piwo." },
}

const PROMO_PRICE := 0.6
const WARM_BEER_PRICE := 0.7
const OLD_SAUSAGE_PRICE := 0.5
const JOB_BONUS := 500
## Tyle glodu znika po poczestunku.
const FEAST_FOOD := 60.0
const RAIN_SIGHT := 0.55
## Przyczepnosc na mokrej drodze i na mokrej trawie.
const ROAD_GRIP := 0.06
const GRASS_GRIP := 0.6

## Pusty w zwykly dzien.
var id := &""
## Piwo z promocji.
var product := &""


## Losuje zdarzenie, ktorego dlugo nie bylo. `past` to poprzednie zdarzenia po kolei. Dopisuje do niego wynik.
## Dopiero gdy byly juz wszystkie, zaczyna od nowa, ale nigdy od tego z wczoraj.
static func draw(past: Array[StringName]) -> StringName:
	var fresh := EVENTS.keys().filter(func(event: StringName) -> bool: return not past.has(event))
	if fresh.is_empty():
		var yesterday: StringName = past.back()
		past.assign([yesterday])
		fresh = EVENTS.keys().filter(func(event: StringName) -> bool: return event != yesterday)
	past.append(fresh.pick_random())
	return past.back()


func title() -> String:
	if id == &"":
		return ""
	return tr(EVENTS[id]["title"]) % tr(Catalog.PRODUCTS[product]["name"]) if id == PROMO else tr(EVENTS[id]["title"])


func about() -> String:
	if id == &"":
		return ""
	if id == PROMO:
		return tr(EVENTS[id]["about"]) % [tr(Catalog.PRODUCTS[product]["name"]), Catalog.format_money(price_of(product))]
	return tr(EVENTS[id]["about"])


## Dzisiejsza cena z kaucja. Kaucji nie da sie przecenic, bo wraca przy skupie.
func price_of(what: StringName) -> int:
	var share := _price_share(what)
	if share == 1.0:
		return Catalog.price_of(what)
	return roundi(Catalog.PRODUCTS[what]["price"] * share / 10.0) * 10 + Catalog.deposit_of(what)


func is_cheaper(what: StringName) -> bool:
	return _price_share(what) < 1.0


## O ile procent taniej, do plakietki w sklepie.
func discount_of(what: StringName) -> int:
	return roundi((1.0 - _price_share(what)) * 100.0)


func _price_share(what: StringName) -> float:
	if id == PROMO and what == product:
		return PROMO_PRICE
	if id == BLACKOUT:
		if Catalog.BEERS.has(what):
			return WARM_BEER_PRICE
		if what == &"sausage":
			return OLD_SAUSAGE_PRICE
	return 1.0


## Ile razy szybciej przybywa puszek, ile razy wiecej moze lezec i ile razy wiecej jest w smietnikach.
func litter() -> int:
	return 2 if id == STRIKE else 1


## Premia do kazdej fuchy, w groszach.
func job_bonus() -> int:
	return JOB_BONUS if id == HARVEST else 0


## Mnoznik zasiegu wzroku dzielnicowego i inspektora.
func sight() -> float:
	return RAIN_SIGHT if id == RAIN else 1.0


## Jak dobrze trzymaja sie buty: 1 to sucho.
func grip(on_road: bool) -> float:
	if id != RAIN:
		return 1.0
	return ROAD_GRIP if on_road else GRASS_GRIP


## Bez pradu milknie radio i lodowka.
func has_power() -> bool:
	return id != BLACKOUT


## Mietek swietuje: nie kradnie, nie ucieka i nie daje sie sprowokowac.
func is_rival_kind() -> bool:
	return id == BIRTHDAY
