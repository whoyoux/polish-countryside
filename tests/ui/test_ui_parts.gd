extends SceneTree
## Czesci interfejsu: rysunki towaru i zapis ceny.

## Skrypt testu kompiluje sie przed autoloadami, a czesci ich uzywaja, wiec laduja sie dopiero w trakcie.
const Catalog := preload("res://scripts/gameplay/catalog.gd")

var _failed := 0


func _initialize() -> void:
	var art: GDScript = load("res://scripts/ui/parts/product_art.gd")
	var price_label: GDScript = load("res://scripts/ui/parts/price_label.gd")
	var kit: GDScript = load("res://scripts/ui/ui_kit.gd")
	for id: StringName in Catalog.PRODUCTS.keys() + [&"flask"]:
		_check(art.has(id), "jest rysunek: %s" % id)
		if art.has(id):
			var texture: Texture2D = art.texture(id, 100)
			_check(texture != null and texture.get_height() == 100, "rysunek ma zadana wysokosc: %s" % id)
	var price: Control = price_label.new(72)
	price.set_money(1240)
	_check(price._whole == "12" and price._part == "40", "12,40 zl")
	price.set_money(5)
	_check(price._whole == "0" and price._part == "05", "0,05 zl")
	price.set_promile(1.999)
	_check(price._whole == "2" and price._part == "00", "promile zaokraglaja sie do setnych")
	var short: float = price.custom_minimum_size.x
	price.set_money(99999)
	_check(price.custom_minimum_size.x > short, "dluzsza cena jest szersza")
	price.free()
	for text: String in ["ĄĆĘŁŃÓŚŹŻąćęłńóśźż", "‰×„”–…"]:
		for font: Font in [kit.font(), kit.font(true), kit.head_font(40), kit.head_font(40, true)]:
			for letter in text:
				_check(font.has_char(letter.unicode_at(0)), "czcionka ma znak %s" % letter)
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("BLAD: ", what)
