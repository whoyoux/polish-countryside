extends RefCounted
## Ceny i właściwości rzeczy ze wsi. Kwoty są w groszach.

## Puste opakowania i kwota, jaką daje za nie skup.
const EMPTIES := {
	&"can": 50,
	&"plastic_bottle": 50,
	&"glass_bottle": 100,
	&"crushed_can": 10,
}

## Towar ze sklepu „Magda”. Cena zawiera kaucję za opakowanie, które zostaje po wypiciu.
const PRODUCTS := {
	&"beer": {"price": 399, "promile": 0.3, "food": 0.0, "empty": &"can"},
	&"cheap_wine": {"price": 999, "promile": 0.9, "food": 0.0, "empty": &"glass_bottle"},
	&"vodka_small": {"price": 1199, "promile": 1.1, "food": 0.0, "empty": &""},
	&"roll": {"price": 120, "promile": 0.0, "food": 20.0, "empty": &""},
	&"sausage": {"price": 650, "promile": 0.0, "food": 55.0, "empty": &""},
}


## 1250 -> "12,50 zł"
static func format_money(grosze: int) -> String:
	@warning_ignore("integer_division")
	return "%d,%02d zł" % [grosze / 100, grosze % 100]
