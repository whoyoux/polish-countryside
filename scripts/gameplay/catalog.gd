extends RefCounted
## Ceny i właściwości rzeczy ze wsi. Kwoty są w groszach.

## Puste opakowania i kwota, jaką daje za nie skup.
const EMPTIES := {
	&"can": 50,
	&"plastic_bottle": 50,
	&"glass_bottle": 100,
	&"crushed_can": 10,
}

## Towar ze sklepu „Magda”. "price" jest bez kaucji, pełną kwotę daje price_of().
const PRODUCTS := {
	&"harnol": {"name": "Harnol", "price": 279, "promile": 0.20, "food": 0.0, "empty": &"can"},
	&"zuber": {"name": "Żuber", "price": 289, "promile": 0.21, "food": 0.0, "empty": &"can"},
	&"marka": {"name": "Marka", "price": 369, "promile": 0.28, "food": 0.0, "empty": &"can"},
	&"tysiek": {"name": "Tysiek", "price": 389, "promile": 0.30, "food": 0.0, "empty": &"can"},
	&"perelka": {"name": "Perełka", "price": 429, "promile": 0.34, "food": 0.0, "empty": &"can"},
	&"cheap_wine": {"name": "Wino marki Wino", "price": 899, "promile": 0.80, "food": 0.0, "empty": &"glass_bottle"},
	&"vodka_small": {"name": "Małpka", "price": 1199, "promile": 1.10, "food": 0.0, "empty": &""},
	&"roll": {"name": "Bułka", "price": 120, "promile": 0.0, "food": 20.0, "empty": &""},
	&"sausage": {"name": "Kiełbasa", "price": 650, "promile": 0.0, "food": 55.0, "empty": &""},
}

## Zlom: waga w kilogramach i cena w skupie przy stodole.
const SCRAP := {
	&"pot": {"kg": 2, "price": 200},
	&"pipe": {"kg": 4, "price": 350},
	&"cable": {"kg": 2, "price": 600},
	&"gutter": {"kg": 5, "price": 500},
	&"battery": {"kg": 10, "price": 1200},
	&"radiator": {"kg": 14, "price": 1000},
}

const BEERS: Array[StringName] = [&"harnol", &"zuber", &"marka", &"tysiek", &"perelka"]


## Kaucja wraca do gracza, gdy odda puste opakowanie.
static func deposit_of(product: StringName) -> int:
	return EMPTIES.get(PRODUCTS[product]["empty"], 0)


static func price_of(product: StringName) -> int:
	return PRODUCTS[product]["price"] + deposit_of(product)


## 1250 -> "12,50 zł"
static func format_money(grosze: int) -> String:
	@warning_ignore("integer_division")
	return "%d,%02d zł" % [grosze / 100, grosze % 100]
