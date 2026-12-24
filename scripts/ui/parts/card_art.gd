class_name CardArt
extends RefCounted
## Karty do gry: kolory rysowane jak towar w sklepie (ProductArt) i napis figury. Karta to liczba 0-51 z Cards.

## Pik, kier, trefl, karo.
const SUITS: Array[String] = [
	'<path d="M50 6C62 26 92 42 92 64c0 14-10 22-21 22-7 0-13-3-16-8 1 8 4 13 9 17H36c5-4 8-9 9-17-3 5-9 8-16 8C18 86 8 78 8 64 8 42 38 26 50 6z" fill="#111"/>',
	'<path d="M50 94C38 74 6 56 6 32 6 17 17 8 29 8c9 0 17 5 21 14C54 13 62 8 71 8c12 0 23 9 23 24 0 24-32 42-44 62z" fill="#e3121d"/>',
	'<circle cx="50" cy="28" r="21" fill="#111"/><circle cx="27" cy="58" r="21" fill="#111"/><circle cx="73" cy="58" r="21" fill="#111"/><path d="M44 46h12c0 24 3 40 10 49H34c7-9 10-25 10-49z" fill="#111"/>',
	'<path d="M50 4L86 50 50 96 14 50z" fill="#e3121d"/>',
]
const FIGURES := { 0: "A", 10: "J", 11: "Q", 12: "K" }
const POLISH := { 0: "A", 10: "W", 11: "D", 12: "K" }

static var _cache := {}


static func _svg(suit: int) -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="0 0 100 100">%s</svg>' % SUITS[suit]


@warning_ignore("integer_division")
static func suit_of(card: int) -> int:
	return card / 13


static func color_of(card: int) -> Color:
	return UiKit.RED if suit_of(card) % 2 == 1 else UiKit.BLACK


## Bez tlumaczen, bo pojedyncza litera to tez nazwa klawisza.
static func rank_of(card: int) -> String:
	var letters := POLISH if TranslationServer.get_locale().begins_with("pl") else FIGURES
	return letters.get(card % 13, str(card % 13 + 1))


## Na ekran: ostra w kazdym rozmiarze.
static func texture(card: int, height: float) -> Texture2D:
	var key := [suit_of(card), height]
	if not _cache.has(key):
		_cache[key] = DPITexture.create_from_string(_svg(key[0]), height / 100.0)
	return _cache[key]


## Na karte lezaca w swiecie gry.
static func world_texture(card: int) -> Texture2D:
	var key := suit_of(card)
	if not _cache.has(key):
		var image := Image.new()
		image.load_svg_from_string(_svg(key))
		image.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]
