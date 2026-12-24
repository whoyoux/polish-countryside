extends Node3D
## Wieś złożona z prostych brył. U każdego gracza powstaje identyczna, bo losowość ma stałe ziarno.
##
## Grupy, z których korzysta reszta gry:
##   player_spawn  miejsca startu graczy
##   can_spot      miejsca, w których może leżeć puszka albo butelka
##   trash_bin     śmietniki do przeszukania
##   radio         stad gra muzyka w sklepie
##   shop_counter  miejsce przed ladą w sklepie „Magda”
##   scrap_spot    miejsca na zlom; meta "house" to numer domu albo -1, gdy zlom jest niczyj
##   scrap_buyer   waga w skupie zlomu przy stodole
##   house_light   swiatlo w oknach domu, w kolejnosci HOUSES
##   evening_light swiatla kosciola, stodoly i lamp, zapala je daylight.gd
##   cart_shop     wozek na sprzedaz w skupie zlomu
##   station_cell  srodek celi w izbie wytrzezwien
##   station_desk  miejsce przed biurkiem na komisariacie
##   station_exit  przed drzwiami komisariatu
##   price_text    ceny na polkach i w cenniku, w grze zmienia je zdarzenie dnia; meta "product" to towar
##   shop_light    lampy w sklepie
##   street_lamp   latarnie na slupach, zapala je daylight.gd
##   stork_nest    srodek gniazda na slupie, tu staje bocian
##   fridge_sign   napis nad lodowka
##   npc           postacie, skrypt npc.gd
##   cover         krzaki, zboże i wnętrze sklepu, które zasłaniają przed dzielnicowym; meta "size" to rozmiar
##
## Główna droga biegnie wzdłuż osi X, boczna na północ (-Z) do kościoła.

const B := preload("res://scripts/village/builder.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const Npc := preload("res://scripts/npc/npc.gd")
## Miejsca dobudowane pozniej: melina i reszta.
const Outskirts := preload("res://scripts/village/outskirts.gd")
const Roadside := preload("res://scripts/village/roadside.gd")
const Yards := preload("res://scripts/village/yards.gd")

const SEED := 1410
## Połowa boku obszaru, po którym się chodzi. Dalej rośnie las.
const HALF_SIZE := 63.0
const FOREST_DEPTH := 14.0
const ROAD_WIDTH := 6.0

const GRASS := Color("6f8f45")
const ASPHALT := Color("55565a")
const DIRT := Color("8a7250")
const WOOD := Color("7a5a3a")
const METAL := Color("6d757a")
const WHITE := Color("ece7da")
const MAGDA_RED := Color("b3282d")

## Podest za ladą. Bez niego lada zasłania pani Magdzie pół twarzy.
const COUNTER_STEP := 0.35

## Skrzynki po piwie przy ścianach sklepu (względem sklepu): model, pozycja i obrót.
const CRATES: Array[Array] = [
	["props/beer_crate", Vector3(2.5, 0.02, 4.26), 4.0],
	["props/beer_crate", Vector3(2.52, 0.32, 4.25), -5.0],
	["props/beer_crate", Vector3(3.02, 0.02, 4.27), -3.0],
	["props/crate_stack", Vector3(5.78, 0, 2.95), 92.0],
	["props/beer_crate", Vector3(5.8, 0, 2.4), 84.0],
]

## Postać, pozycja i obrót (0 = twarzą na południe, +Z).
const PEOPLE: Array[Array] = [
	[&"magda", Vector3(-12, COUNTER_STEP, -14.4), 0.0],
	[&"officer", Vector3(7, 0, -5), 0.0],
	[&"priest", Vector3(5, 0, -44), 0.0],
	[&"rival", Vector3(-18.6, 0, -5), 20.0],
	[&"dog", Vector3(53, 0, -22), -30.0],
	[&"halina", Vector3(-33, 0, 6.2), 180.0],
	[&"zdzisiek", Vector3(-6, 0, 28), 160.0],
	[&"soltys", Vector3(25, 0, -4.2), 0.0],
	[&"jadzia", Vector3(-5.2, 0, 5.2), 200.0],
]

## Pozycja, obrót, kolor ścian, kolor dachu, model (buildings/house_...) i płot (props/fence_...).
const HOUSES: Array[Array] = [
	[Vector3(-52, 0, -13), 0.0, Color("d9c08a"), Color("8c3f2c"), "plaster", "wood"],
	[Vector3(-34, 0, -13), 0.0, Color("b9b7ae"), Color("4d4a48"), "cube", "mesh"],
	[Vector3(22, 0, -13), 0.0, Color("c98f6b"), Color("6b3427"), "annex", "concrete"],
	[Vector3(40, 0, -13), 0.0, Color("a9bf9a"), Color("4d4a48"), "wood", "wood"],
	[Vector3(56, 0, -13), 0.0, Color("e0d6bd"), Color("8c3f2c"), "gable", "mesh"],
	[Vector3(-54, 0, 13), 180.0, Color("c7cbd0"), Color("6b3427"), "block", "concrete"],
	[Vector3(-36, 0, 13), 180.0, Color("d8a9a0"), Color("4d4a48"), "gable", "concrete"],
	[Vector3(-19, 0, 13), 180.0, Color("d9c08a"), Color("6b3427"), "cube", "wood"],
	[Vector3(30, 0, 13), 180.0, Color("b9b7ae"), Color("8c3f2c"), "block", "mesh"],
	[Vector3(49, 0, 13), 180.0, Color("d6c9a5"), Color("4d4a48"), "annex", "mesh"],
	[Vector3(-10, 0, -32), 90.0, Color("c98f6b"), Color("4d4a48"), "wood", "wood"],
	[Vector3(14, 0, -32), -90.0, Color("a9bf9a"), Color("8c3f2c"), "plaster", "concrete"],
]

## Wylot komina w kazdym modelu domu (parts.chimney w tools/models/buildings), stad leci dym.
const CHIMNEYS := {
	"annex": Vector3(-2.6, 6.85, -1.3), "wood": Vector3(1.2, 7.35, -0.9), "gable": Vector3(-1.4, 7.25, -1.6),
	"plaster": Vector3(2.5, 6.55, -1.2), "block": Vector3(-1.2, 6.95, -1.2), "cube": Vector3(2.2, 7.2, -1.4),
}

const BINS: Array[Vector3] = [
	Vector3(-21.5, 0, -8), Vector3(13.5, 0, 5.5), Vector3(-3, 0, -45), Vector3(-41, 0, 7.5),
	Vector3(35, 0, -7.5), Vector3(8, 0, 25), Vector3(-29, 0, 29),
]

const CAN_SPOTS: Array[Vector2] = [
	# sklep, ławka i zaplecze
	Vector2(-8, -6), Vector2(-20, -5.5), Vector2(-16, -20), Vector2(-11, -20), Vector2(-6.5, -13),
	# przystanek
	Vector2(8.5, 5), Vector2(11.5, 4.5), Vector2(6, 7),
	# rowy przy drodze
	Vector2(-58, 4), Vector2(-46, -3.8), Vector2(-28, 4), Vector2(18, -3.8), Vector2(27, 4), Vector2(45, 4), Vector2(59, -4),
	# boczna droga i kościół
	Vector2(-1.5, -18), Vector2(6, -24), Vector2(-2, -40), Vector2(8.5, -46), Vector2(-6, -56), Vector2(10, -60),
	# za domami
	Vector2(-52, -20), Vector2(-33, -21), Vector2(23, -21), Vector2(41, -20), Vector2(56, -21), Vector2(-54, 21), Vector2(-19, 21), Vector2(31, 21),
	# staw
	Vector2(-24, 42), Vector2(-38, 28), Vector2(-52, 43), Vector2(-37, 56),
	# stodoła i pole
	Vector2(-7, 34), Vector2(7, 38), Vector2(0, 46), Vector2(18, 30), Vector2(18, 55), Vector2(40, 60),
	# dalekie zakątki
	Vector2(-58, -50), Vector2(-35, -45), Vector2(35, -45), Vector2(58, -56), Vector2(-59, 59),
]

## Zlom, ktory do nikogo nie nalezy.
const LOOSE_SCRAP: Array[Vector2] = [
	Vector2(9, 32), Vector2(-58, 32), Vector2(-20, -50), Vector2(28, -54), Vector2(59, -34), Vector2(-59, -30), Vector2(12, 58), Vector2(-14, 50),
]
## Zlom na kazdej posesji: za domem i z boku (wzgledem domu).
const YARD_SCRAP: Array[Vector3] = [Vector3(-3, 0, -5.2), Vector3(5.6, 0, -1)]
const SCALE := Vector3(7.5, 0, 30)
const SCRAP_HEAP := Vector3(6.0, 0, 34.6)

## Podworko Burka: ogrodzone, z dwiema furtkami i z wieksza liczba puszek niz gdziekolwiek.
const DOG_YARD := Rect2(47, -33, 15, 13.5)
const DOG_CANS: Array[Vector2] = [
	Vector2(49, -21), Vector2(49.5, -30), Vector2(52, -27), Vector2(55, -31), Vector2(58, -28), Vector2(60.5, -31.5), Vector2(60, -23), Vector2(56, -25),
]
const STATION := Vector3(18.5, 0, 13)

## Pilka do kopania, przy drodze naprzeciwko sklepu.
const BALL := Vector3(1.5, 0.2, 6.5)

const POLE_HEIGHT := 7.5
## Slup z gniazdem, dobrze widoczny ze startu.
const NEST_X := -5.0

const POND := Vector3(-38, 0, 42)
const POND_RADIUS := 12.0
const FIELD := Rect2(20, 27, 40, 32)

## Kępy krzaków. Da się w nie wejść i kucnąć, żeby zniknąć dzielnicowemu z oczu.
const BUSHES: Array[Vector2] = [
	Vector2(-43, -13), Vector2(-25.5, -12), Vector2(12.5, -9), Vector2(31, -13), Vector2(48, -12),
	Vector2(-45, 12), Vector2(-27.5, 12), Vector2(-9.5, 14), Vector2(20, 23), Vector2(39.5, 12),
	Vector2(-8, -48), Vector2(11, -52), Vector2(9.5, 28), Vector2(-9.5, 40), Vector2(-23, 34), Vector2(-51, 31),
]
## Pranie: miejsce i obrot.
const LAUNDRY: Array[Array] = [[Vector3(-27.5, 0, -17.5), 12.0], [Vector3(30.5, 0, -19.0), -8.0], [Vector3(-45.0, 0, 17.0), 80.0]]

const BUSH_SIZE := Vector3(3.2, 1.1, 2.8)

var daylight := Daylight.new()

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = SEED
	daylight.build(self)
	_build_ground()
	for i in HOUSES.size():
		_build_house(i)
	Yards.build(self)
	_build_shop(Vector3(-14, 0, -12))
	_build_bus_stop(Vector3(10, 0, 6.5))
	_build_church(Vector3(2, 0, -56))
	_build_barn(Vector3(0, 0, 34))
	_build_scrap_yard(SCALE)
	_build_station(STATION)
	_build_dog_yard()
	_build_shrine(Vector3(-7, 0, 7))
	_build_power_line()
	Roadside.build(self, HOUSES)
	_build_field()
	_build_bins()
	Outskirts.build(self)
	_build_trees()
	_build_bushes()
	_build_borders()
	_place_markers()
	_place_people()
	_add_evening_lights()
	_add_breeze()
	daylight.light_up(self)


func is_on_road(point: Vector3) -> bool:
	return absf(point.z) < ROAD_WIDTH / 2.0


func _build_ground() -> void:
	var ground := B.group(self, "Ground", Vector3.ZERO)
	var side := (HALF_SIZE + FOREST_DEPTH) * 2.0
	B.box(ground, Vector3(side, 1, side), Vector3(0, -1, 0), GRASS)
	B.box(ground, Vector3(side, 0.02, ROAD_WIDTH), Vector3.ZERO, ASPHALT, false)
	B.box(ground, Vector3(4.5, 0.015, 41), Vector3(2, 0, -23.5), DIRT, false)
	B.box(ground, Vector3(3, 0.015, 24), Vector3(2, 0, 15), DIRT, false)
	# Staw jest płytki, da się przez niego przejść.
	B.cylinder(ground, POND_RADIUS + 1.0, 0.02, POND, DIRT, false)
	B.cylinder(ground, POND_RADIUS, 0.04, POND, Color("4c7280"), false)


func _build_house(index: int) -> void:
	var data := HOUSES[index]
	var house := B.group(self, "House%d" % (index + 1), data[0], data[1])
	var model := B.model(house, "buildings/house_%s" % data[4], Vector3.ZERO)
	B.tint(model, "Walls", data[2])
	B.tint(model, "Roof", data[3])
	B.solid(house, Vector3(9, 3.2, 8), Vector3.ZERO)
	var light := model.get_node("LightWindows") as Node3D
	light.add_to_group("house_light")
	light.visible = false
	# Nie w kazdym domu ktos akurat pali.
	if index % 3 != 1:
		_marker(house, "Chimney", CHIMNEYS[data[4]], "chimney")
	for spot in YARD_SCRAP:
		_marker(house, "Scrap", spot, "scrap_spot").set_meta("house", index)
	# Płot z furtką na wprost drzwi. Furtka jest zawsze otwarta i oparta o płot od środka.
	for x: float in [-4.25, 4.25]:
		_fence_line(house, data[5], Vector3(x - 3.0, 0, 8), Vector3(x + 3.0, 0, 8))
		B.solid(house, Vector3(6.1, 1.0, 0.15), Vector3(x, 0, 8))
	B.model(house, "props/gate_wood" if data[5] == "wood" else "props/gate_iron", Vector3(1.32, 0, 7.84), 4.0)
	var mailbox := B.model(house, "props/mailbox", Vector3(-1.5, 0, 8.14))
	B.sign_text(mailbox, str(index + 1), Vector3(0, 1.13, 0.125), 0.17, Color.WHITE)


## Sam wyglad plotu, z dwumetrowych przesel dopasowanych do dlugosci. `kind` to props/fence_...
func _fence_line(parent: Node3D, kind: String, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var count := maxi(1, roundi(length / 2.0))
	var along := (to - from) / length
	var turn := Basis(along * (length / count / 2.0), Vector3.UP, along.cross(Vector3.UP))
	var places: Array[Transform3D] = []
	for i in count:
		places.append(Transform3D(turn, from + along * length * (i + 0.5) / count))
	B.many_models(parent, "props/fence_%s" % kind, places)


func _build_shop(pos: Vector3) -> void:
	var shop := B.group(self, "ShopMagda", pos)
	B.model(shop, "buildings/shop", Vector3.ZERO)
	B.model(shop, "buildings/shop_inside", Vector3.ZERO)
	# Drzwi stoją otwarte na zewnątrz.
	var door := B.model(shop, "props/shop_door", Vector3(-4.25, 0.03, 4.6), 90.0)
	B.sign_text(door, "CIĄGNĄĆ", Vector3(0, 1.56, 0.04), 0.18, MAGDA_RED)
	# Ściany z wejściem przy x = -3.5 i witryną przy x = 1.5: wymiar i środek podstawy.
	for wall: Array in [
		[Vector3(11, 3.6, 0.2), Vector3(0, 0, -3.9)],
		[Vector3(0.2, 3.6, 7.6), Vector3(-5.4, 0, 0)],
		[Vector3(0.2, 3.6, 7.6), Vector3(5.4, 0, 0)],
		[Vector3(1.3, 3.6, 0.2), Vector3(-4.85, 0, 3.9)],
		[Vector3(1.4, 1.2, 0.2), Vector3(-3.5, 2.4, 3.9)],
		[Vector3(8.3, 3.6, 0.2), Vector3(1.35, 0, 3.9)],
		[Vector3(11.6, 0.3, 8.6), Vector3(0, 3.6, 0)],
		[Vector3(0.08, 2.35, 1.2), Vector3(-4.25, 0, 4.6)],
	]:
		B.solid(shop, wall[0], wall[1])

	# Szyld wisi krzywo, więc napis też.
	var board := B.group(shop, "Sign", Vector3(0, 4.35, 4.4))
	board.rotation_degrees.z = -1.2
	B.sign_text(board, "SKLEP „MAGDA”", Vector3.ZERO, 0.95, Color.WHITE)
	B.sign_text(shop, "PIWO • WINO • SKUP PUSZEK", Vector3(1.5, 3.36, 4.02), 0.38, MAGDA_RED)
	B.sign_text(shop, "CZYNNE", Vector3(-0.98, 1.9, 4.06), 0.27, Color.WHITE)
	B.sign_text(shop, "od rana do oporu", Vector3(-0.98, 1.68, 4.06), 0.15, Color.WHITE)

	# Reklama na bocznej ścianie pamięta poprzedniego właściciela.
	B.sign_text(shop, "ORANŻADA", Vector3(5.52, 1.95, 1.7), 0.34, Color("a8673f", 0.75)).rotation_degrees.y = 90.0

	B.model(shop, "props/gumball", Vector3(-1.95, 0.02, 4.3), 10.0)
	B.solid(shop, Vector3(0.36, 1.35, 0.36), Vector3(-1.95, 0, 4.3))
	for spot: Array in CRATES:
		B.model(shop, spot[0], spot[1], spot[2])
	B.solid(shop, Vector3(1.05, 0.6, 0.4), Vector3(2.75, 0, 4.26))
	B.solid(shop, Vector3(0.45, 0.9, 1.2), Vector3(5.8, 0, 2.6))
	_build_bench(shop, Vector3(-6.8, 0, 5.2))
	_build_shop_interior(shop)
	_cover(shop, "ShopCover", Vector3.ZERO, Vector3(10.8, 3.6, 7.8))


func _build_shop_interior(shop: Node3D) -> void:
	# Lada zamyka kąt, w którym stoi pani Magda.
	B.model(shop, "props/shop_counter", Vector3(2.15, 0, -1.2))
	B.solid(shop, Vector3(6.5, 1.06, 0.85), Vector3(2.15, 0, -1.2))
	B.solid(shop, Vector3(0.6, 1.0, 2.3), Vector3(-0.7, 0, -2.7))
	B.box(shop, Vector3(1.8, COUNTER_STEP, 1.0), Vector3(2.0, 0, -2.4), WOOD)
	B.model(shop, "props/cash_register", Vector3(3.8, 1.06, -1.2), 155.0)
	B.solid(shop, Vector3(0.45, 0.3, 0.4), Vector3(3.8, 1.06, -1.2))
	B.model(shop, "props/shop_scale", Vector3(-0.6, 1.06, -1.3), 194.0)
	B.solid(shop, Vector3(0.5, 0.5, 0.25), Vector3(-0.6, 1.06, -1.3))
	B.model(shop, "props/notebook", Vector3(1.0, 1.06, -1.08), -8.0)
	B.model(shop, "props/radio", Vector3(-0.72, 1.06, -3.1), 50.0)
	_marker(shop, "Radio", Vector3(-0.72, 1.2, -3.1), "radio")
	B.model(shop, "props/flypaper", Vector3(-1.75, 2.6, -2.7))
	B.model(shop, "props/calendar", Vector3(-0.68, 1.62, -3.79))
	_marker(shop, "Counter", Vector3(2.0, 0, 0), "shop_counter")

	# Wino i małpki za plecami pani Magdy.
	B.model(shop, "props/wine_shelf", Vector3(2.4, 0, -3.6))
	# Na lewo od środka lady, bo z prawej u góry ekranu jest zegar.
	B.box(shop, Vector3(3.2, 0.4, 0.05), Vector3(0.35, 3.1, -3.7), WOOD, false)
	B.sign_text(shop, "NA ZESZYT NIE DAJEMY", Vector3(0.35, 3.3, -3.66), 0.36, WHITE)
	_fill_shelf(shop, "props/cheap_wine", Vector3(0.15, 1.15, -3.6), 14, 0.345)
	_fill_shelf(shop, "props/vodka_small", Vector3(0.1, 1.85, -3.6), 20, 0.24)
	_fill_shelf(shop, "props/flask", Vector3(0.15, 2.55, -3.6), 14, 0.345)
	for x: float in [0.75, 4.05]:
		_price_tag(shop, &"cheap_wine", Vector3(x, 1.07, -3.38), 1.25)
		_price_tag(shop, &"vodka_small", Vector3(x, 1.77, -3.38), 1.2)

	# Lodówka z piwem przy lewej ścianie, jedna półka na gatunek.
	var fridge := B.group(shop, "BeerFridge", Vector3(-4.95, 0, -1.2), 90.0)
	B.model(fridge, "props/beer_fridge", Vector3.ZERO)
	B.solid(fridge, Vector3(3.76, 2.8, 0.72), Vector3.ZERO)
	B.sign_text(fridge, "ZIMNE PIWO", Vector3(0, 3.02, 0.38), 0.38, Color.WHITE).add_to_group("fridge_sign")
	for i in Catalog.BEERS.size():
		var beer := Catalog.BEERS[i]
		var y := 0.27 + i * 0.5
		_price_tag(fridge, beer, Vector3(0.2, y - 0.06, 0.32), 0.95)
		_fill_shelf(fridge, "props/can_%s" % beer, Vector3(-1.65, y, 0.16), 17, 0.206)
		_fill_shelf(fridge, "props/can_%s" % beer, Vector3(-1.55, y, -0.04), 16, 0.206)
	_shop_light(fridge, Vector3(0, 1.7, 1.0), Color("dcecff"), 0.9, 3.2)

	# Pieczywo pod prawą ścianą.
	var bread := B.group(shop, "Bread", Vector3(4.95, 0, 1.6), -90.0)
	B.model(bread, "props/bread_shelf", Vector3.ZERO)
	for y: float in [0.6, 1.2]:
		B.solid(bread, Vector3(2.4, 0.06, 0.6), Vector3(0, y, 0))
		_fill_shelf(bread, "props/roll", Vector3(-0.98, y + 0.06, 0.12), 7, 0.33)
		_fill_shelf(bread, "props/roll", Vector3(-0.9, y + 0.06, -0.12), 6, 0.33)
	B.sign_text(bread, "PIECZYWO", Vector3(0, 2.1, -0.24), 0.28, WHITE)
	_price_tag(bread, &"roll", Vector3(0, 1.25, 0.32), 0.8)

	# Kiełbasa na hakach przy prawej ścianie, w zasięgu ręki pani Magdy.
	var hooks := B.group(shop, "Sausages", Vector3(5.2, 1.98, -2.75), -90.0)
	B.box(hooks, Vector3(1.7, 0.09, 0.05), Vector3(0, 0.4, -0.06), WOOD, false)
	for i in 5:
		B.box(hooks, Vector3(0.03, 0.03, 0.1), Vector3(-0.68 + i * 0.34, 0.4, 0), METAL, false)
	_fill_shelf(hooks, "props/sausage", Vector3(-0.68, 0, 0.02), 5, 0.34, 0.12)
	_price_tag(hooks, &"sausage", Vector3(0, 0.6, -0.04), 1.1)
	# Reklamówki, które ktoś już oddał do skupu.
	B.model(shop, "props/shopping_bag", Vector3(-1.3, 0.03, -2.3), 80.0)
	B.model(shop, "props/shopping_bag", Vector3(-1.35, 0.03, -2.85), 130.0)

	# Lody w rogu pod oknem, a mop za drzwiami.
	var freezer := B.model(shop, "props/ice_freezer", Vector3(4.45, 0.03, 3.4), 180.0)
	B.solid(freezer, Vector3(1.5, 0.9, 0.7), Vector3.ZERO)
	B.sign_text(freezer, "LODY", Vector3(0, 0.52, 0.36), 0.42, Color("d9372f"))
	B.model(shop, "props/mop_bucket", Vector3(-4.95, 0.03, 3.3), 60.0)
	B.solid(shop, Vector3(0.4, 0.4, 0.4), Vector3(-4.95, 0, 3.3))

	_build_price_list(shop, Vector3(-2.05, 1.3, -3.78))
	_shop_light(shop, Vector3(-1.6, 2.5, 1.3), Color("ffe2ae"), 1.1, 8.0)
	_shop_light(shop, Vector3(2.6, 2.5, 0.2), Color("fff0d6"), 0.9, 8.0)


## Czarna tablica z cenami wszystkiego, co jest w sklepie. `pos` to srodek dolnej krawedzi.
func _build_price_list(shop: Node3D, pos: Vector3) -> void:
	var board := B.group(shop, "PriceList", pos)
	B.box(board, Vector3(1.86, 1.72, 0.04), Vector3.ZERO, WOOD, false)
	B.box(board, Vector3(1.74, 1.6, 0.05), Vector3(0, 0.06, 0), Color("2c3a34"), false)
	B.sign_text(board, "CENNIK", Vector3(0, 1.52, 0.04), 0.22, Color("f4c935"))
	var y := 1.34
	for product: StringName in Catalog.PRODUCTS:
		# Skladniki na bimber sa spod lady.
		if Catalog.is_ingredient(product) or not Catalog.is_sold(product):
			continue
		_price_line(board, product, Vector3(0, y, 0.04), 1.58, 0.155, WHITE, WHITE)
		y -= 0.147


## Karteczka z cena na krawedzi polki. `pos` to jej srodek.
func _price_tag(parent: Node3D, product: StringName, pos: Vector3, width: float) -> void:
	B.box(parent, Vector3(width, 0.13, 0.012), pos - Vector3(0, 0.065, 0), Color("f4d95a"), false)
	_price_line(parent, product, pos + Vector3(0, 0, 0.012), width - 0.08, 0.13, Color("222222"), MAGDA_RED)


## Nazwa z lewej, cena z prawej. Osobno, bo nazwa sama sie wtedy tlumaczy.
func _price_line(parent: Node3D, product: StringName, pos: Vector3, width: float, height: float, name_color: Color, price_color: Color) -> void:
	var title := B.sign_text(parent, Catalog.PRODUCTS[product]["name"], pos - Vector3(width * 0.5, 0, 0), height, name_color)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var price := B.sign_text(parent, Catalog.format_money(Catalog.price_of(product)), pos + Vector3(width * 0.5, 0, 0), height, price_color)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.set_meta("product", product)
	price.add_to_group("price_text")


## Rzad jednakowych sztuk wzdluz X, od `first` co `step`. Kazda stoi troche krzywo, ale u kazdego gracza tak samo.
func _fill_shelf(parent: Node3D, path: String, first: Vector3, count: int, step: float, sway := 0.35) -> void:
	var places: Array[Transform3D] = []
	for i in count:
		places.append(Transform3D(Basis(Vector3.UP, sin(i * 7.3 + first.y * 5.0) * sway), first + Vector3(i * step, 0, 0)))
	B.many_models(parent, path, places)


func _shop_light(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> void:
	_lamp(parent, pos, color, energy, reach).add_to_group("shop_light")


func _lamp(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.light_color = color
	parent.add_child(lamp)
	return lamp


func _build_bench(parent: Node3D, pos: Vector3) -> void:
	B.model(parent, "props/bench", pos)
	var seat := BoxShape3D.new()
	seat.size = Vector3(1.8, 0.08, 0.45)
	B.collider(parent, seat, pos + Vector3(0, 0.46, 0))
	var leg := BoxShape3D.new()
	leg.size = Vector3(0.12, 0.42, 0.4)
	for x: float in [-0.7, 0.7]:
		B.collider(parent, leg, pos + Vector3(x, 0.21, 0))


func _build_bus_stop(pos: Vector3) -> void:
	var stop := B.group(self, "BusStop", pos, 180.0)
	_evening_light(B.model(stop, "props/bus_stop", Vector3.ZERO))
	B.solid(stop, Vector3(4, 2.4, 0.12), Vector3(0, 0, -0.9))
	for x: float in [-1.94, 1.94]:
		B.solid(stop, Vector3(0.12, 2.4, 1.6), Vector3(x, 0, -0.1))
	B.solid(stop, Vector3(4.5, 0.2, 2.3), Vector3(0, 2.4, -0.05))
	_build_bench(stop, Vector3(0, 0, -0.5))
	B.sign_text(stop, "BŁOTNICA KAUCYJNA", Vector3(0, 2.52, 1.17), 0.36, Color.WHITE)
	B.sign_text(stop, "JOLA + TADEK", Vector3(0.95, 1.85, -0.83), 0.2, Color("2f5fa8")).rotation_degrees.z = 5.0
	B.sign_text(stop, "BEZ JOLI", Vector3(1.05, 1.62, -0.83), 0.15, MAGDA_RED).rotation_degrees.z = -3.0
	var post := B.model(stop, "props/bus_sign", Vector3(2.8, 0, 1.2))
	B.solid(post, Vector3(0.1, 2.9, 0.1), Vector3(0, 0, -0.03))
	B.sign_text(post, "PKS", Vector3(0, 2.35, 0.04), 0.12, Color.WHITE)
	B.sign_text(post, "ODJAZDY", Vector3(0, 1.76, 0.052), 0.14, Color("2b2b2b"))
	var times := B.sign_text(post, "MIASTO 5:40\nMIASTO 5:45\nPOTEM JUTRO", Vector3(0, 1.46, 0.05), 0.13, Color("2b2b2b"))
	times.line_spacing = -10.0
	B.sign_text(post, "Z PUSZKAMI NIE ZABIERAMY", Vector3(-0.04, 1.15, 0.05), 0.053, MAGDA_RED)


func _build_church(pos: Vector3) -> void:
	var church := B.group(self, "Church", pos)
	var model := B.model(church, "buildings/church", Vector3.ZERO)
	B.tint(model, "Roof", Color("8c4a36"))
	_evening_light(model)
	B.solid(church, Vector3(8, 6, 13), Vector3(0, 0, -0.5))
	B.solid(church, Vector3(4, 10, 4), Vector3(0, 0, 7))
	B.model(church, "props/mission_cross", Vector3(-5.6, 0, 8.2), 12.0)
	B.solid(church, Vector3(0.5, 3.0, 0.5), Vector3(-5.6, 0, 8.2))
	_build_notice_board(church, Vector3(5.0, 0, 8.4))
	# Murek od strony wsi. Przejscie jest szerokie, bo w nim stoi ksiadz i slupek zaslanialby go graczom.
	for side: float in [-1.0, 1.0]:
		_fence_line(church, "church", Vector3(side * 4.8, 0, 13), Vector3(side * 9.9, 0, 13))
		_fence_line(church, "church", Vector3(side * 9.9, 0, 13), Vector3(side * 9.9, 0, 9))
		B.solid(church, Vector3(5.1, 0.74, 0.5), Vector3(side * 7.35, 0, 13))
		B.solid(church, Vector3(0.5, 0.74, 4.0), Vector3(side * 9.9, 0, 11))
		for corner: Vector3 in [Vector3(side * 4.6, 0, 13), Vector3(side * 9.9, 0, 13)]:
			B.model(church, "props/church_post", corner)
			B.solid(church, Vector3(0.6, 1.8, 0.6), corner)


func _build_notice_board(parent: Node3D, pos: Vector3) -> void:
	var board := B.model(parent, "props/notice_board", pos, -14.0)
	B.solid(board, Vector3(2.0, 2.1, 0.16), Vector3.ZERO)
	B.sign_text(board, "OGŁOSZENIA PARAFIALNE", Vector3(0, 1.99, 0.075), 0.17, WHITE)
	var y := 1.67
	for line: String in ["Dach: zebrano", "37,50 zł.", "Kto wziął tacę,", "niech odda."]:
		B.sign_text(board, line, Vector3(-0.4, y, 0.07), 0.145, Color("2b2b2b"))
		y -= 0.17


## Swiatla modelu (czesci Light*), ktore maja sie palic dopiero wieczorem. Domy maja osobna grupe,
## bo tam swiatlo znaczy, ze wlasciciel pilnuje.
func _evening_light(model: Node3D) -> void:
	for node: Node in model.find_children("Light*", "MeshInstance3D", true, false):
		node.add_to_group("evening_light")
		(node as Node3D).visible = false


func _build_barn(pos: Vector3) -> void:
	var barn := B.group(self, "Barn", pos, 180.0)
	var model := B.model(barn, "buildings/barn", Vector3.ZERO)
	B.tint(model, "Roof", Color("8f989c"))
	_evening_light(model)
	B.solid(barn, Vector3(9, 4, 12), Vector3.ZERO)


func _build_scrap_yard(pos: Vector3) -> void:
	var yard := B.group(self, "ScrapYard", pos, 90.0)
	B.model(yard, "props/junk_scale", Vector3.ZERO)
	B.solid(yard, Vector3(1.6, 0.25, 1.1), Vector3.ZERO)
	B.solid(yard, Vector3(0.12, 1.3, 0.12), Vector3(0, 0, -0.45))
	for x: float in [-1.6, 1.6]:
		B.solid(yard, Vector3(0.1, 2.6, 0.1), Vector3(x, 0, -0.9))
	B.sign_text(yard, "SKUP ZŁOMU", Vector3(0, 2.4, -0.84), 0.5, Color("2b2b2b"))
	_marker(yard, "Scale", Vector3.ZERO, "scrap_buyer")
	_marker(yard, "CartForSale", Vector3(4.6, 0, -1.7), "cart_shop")
	# Sterta przy scianie stodoly, za waga.
	B.model(self, "props/scrap_heap", SCRAP_HEAP, 90.0)
	B.solid(self, Vector3(2.4, 1.1, 2.0), SCRAP_HEAP)


## Komisariat z izba wytrzezwien. Front (+Z) jest zwrocony do drogi, cela jest po lewej, drzwi po prawej.
func _build_station(pos: Vector3) -> void:
	var blue := Color("2b4a80")
	var station := B.group(self, "Station", pos, 180.0)
	_evening_light(B.model(station, "buildings/station", Vector3.ZERO))
	B.model(station, "buildings/station_inside", Vector3.ZERO)
	# Sciany, okno przy x = -1.4, otwarte drzwi przy x = 2.5, dach i meble: wymiar i srodek podstawy.
	for part: Array in [
		[Vector3(9, 3.2, 0.2), Vector3(0, 0, -3.4)],
		[Vector3(0.2, 3.2, 6.8), Vector3(-4.4, 0, 0)],
		[Vector3(0.2, 3.2, 6.8), Vector3(4.4, 0, 0)],
		[Vector3(6.0, 3.2, 0.2), Vector3(-1.4, 0, 3.4)],
		[Vector3(1.8, 0.8, 0.2), Vector3(2.5, 2.4, 3.4)],
		[Vector3(1.0, 3.2, 0.2), Vector3(3.9, 0, 3.4)],
		[Vector3(0.08, 2.35, 1.4), Vector3(3.45, 0, 4.2)],
		[Vector3(9.6, 0.3, 7.6), Vector3(0, 3.2, 0)],
		[Vector3(0.12, 3.2, 3.8), Vector3(-0.6, 0, -1.45)],
		[Vector3(3.8, 3.2, 0.12), Vector3(-2.5, 0, 0.4)],
		[Vector3(0.8, 0.4, 2.0), Vector3(-3.85, 0, -2.2)],
		[Vector3(2.4, 0.85, 0.8), Vector3(2.5, 0, -1.8)],
	]:
		B.solid(station, part[0], part[1])
	B.sign_text(station, "KOMISARIAT", Vector3(0, 3.85, 3.78), 0.62, Color.WHITE)
	B.sign_text(station, "OBIEG PUSZEK POD KONTROLĄ", Vector3(-1.4, 0.65, 3.52), 0.2, Color.WHITE)
	B.sign_text(station, "IZBA WYTRZEŹWIEŃ", Vector3(-2.5, 2.62, 0.48), 0.32, MAGDA_RED)
	B.sign_text(station, "BYŁEM TU. MIETEK", Vector3(-2.6, 1.62, -3.28), 0.2, Color("5a5a5a"))
	B.sign_text(station, "KAUCJA TYLKO GOTÓWKĄ", Vector3(2.6, 1.95, -3.28), 0.26, blue)
	_lamp(station, Vector3(1.6, 2.6, 0.4), Color("eaf2ff"), 0.8, 7.0)
	_marker(station, "Cell", Vector3(-2.2, 0, -1.4), "station_cell")
	_marker(station, "Desk", Vector3(2.5, 0, -0.8), "station_desk")
	_marker(station, "Exit", Vector3(2.5, 0, 5.4), "station_exit")


func _build_dog_yard() -> void:
	var yard := B.group(self, "DogYard", Vector3.ZERO)
	var west := DOG_YARD.position.x
	var east := DOG_YARD.end.x
	var north := DOG_YARD.position.y
	var south := DOG_YARD.end.y
	_fence(yard, Vector2(west, north), Vector2(east, north))
	_fence(yard, Vector2(east, north), Vector2(east, south))
	_fence(yard, Vector2(west, north), Vector2(west, -28))
	_fence(yard, Vector2(west, -24.5), Vector2(west, south))
	_fence(yard, Vector2(west, south), Vector2(56.5, south))
	_fence(yard, Vector2(60, south), Vector2(east, south))
	B.box(yard, Vector3(0.06, 0.6, 1.0), Vector3(west - 0.1, 0.5, -23.6), WHITE, false)
	var sign_plate := B.group(yard, "Sign", Vector3(west - 0.14, 0.8, -23.6), -90.0)
	B.sign_text(sign_plate, "ZŁY PIES", Vector3(0, 0.1, 0), 0.2, MAGDA_RED)
	B.sign_text(sign_plate, "WŁAŚCICIEL GORSZY", Vector3(0, -0.12, 0), 0.09, Color("2b2b2b"))


## Plot z siatki wzdluz jednej z osi, razem z kolizja.
func _fence(parent: Node3D, from: Vector2, to: Vector2) -> void:
	var length := from.distance_to(to)
	var start := Vector3(from.x, 0, from.y)
	_fence_line(parent, "mesh", start, Vector3(to.x, 0, to.y))
	var fence := B.group(parent, "Fence", start, -rad_to_deg((to - from).angle()))
	B.solid(fence, Vector3(length, 1.0, 0.15), Vector3(length / 2.0, 0, 0))


func _build_shrine(pos: Vector3) -> void:
	var shrine := B.group(self, "Shrine", pos, 180.0)
	B.model(shrine, "props/shrine", Vector3.ZERO)
	B.solid(shrine, Vector3(1.1, 2.3, 1.1), Vector3.ZERO)


func _build_power_line() -> void:
	var line := B.group(self, "PowerLine", Vector3.ZERO)
	var poles: Array[Transform3D] = []
	var wires: Array[Transform3D] = []
	var post := CylinderShape3D.new()
	post.radius = 0.16
	post.height = POLE_HEIGHT
	# Dalej na wschod slup stanalby na torach.
	for i in 11:
		var x := -105.0 + i * 20.0
		poles.append(Transform3D(Basis.IDENTITY, Vector3(x, 0, -4)))
		B.collider(line, post, Vector3(x, POLE_HEIGHT / 2.0, -4))
		_marker(line, "Lamp", Vector3(x, 5.2, -4), "street_lamp")
		if i > 0:
			wires.append(Transform3D(Basis.IDENTITY, Vector3(x - 9.9, 6.42, -4)))
	# Na koncach druty ida jednym dlugim lukiem w las.
	for x: float in [-124.9, 115.1]:
		wires.append(Transform3D(Basis.from_scale(Vector3(2, 1.8, 1)), Vector3(x, 5.82, -4)))
	B.many_models(line, "props/power_pole", poles)
	B.many_models(line, "props/power_wire", wires, false)
	B.model(line, "props/stork_nest", Vector3(NEST_X, POLE_HEIGHT, -4))
	_marker(line, "StorkNest", Vector3(NEST_X, POLE_HEIGHT + 0.6, -4), "stork_nest")


## Chmury i pranie za domami.
func _add_breeze() -> void:
	var clouds := Clouds.new()
	clouds.name = "Clouds"
	clouds.daylight = daylight
	add_child(clouds)
	for data in LAUNDRY:
		var laundry := Laundry.new()
		laundry.position = data[0]
		laundry.rotation_degrees.y = data[1]
		add_child(laundry)
		for x: float in [-2.5, 2.5]:
			B.solid(laundry, Vector3(0.12, 2.0, 0.12), Vector3(x, 0, 0))


## Swiatla, ktore zapalaja sie razem z latarniami.
func _add_evening_lights() -> void:
	var shop := get_node("ShopMagda") as Node3D
	var neon := B.model(shop, "props/neon_beer", Vector3(-5.1, 2.0, 4.05))
	B.sign_text(neon, "PIWO", Vector3(0.09, 1.0, 0.62), 0.3, Color("ff5a7a")).rotation_degrees.y = 90.0
	B.sign_text(neon, "PIWO", Vector3(-0.09, 1.0, 0.62), 0.3, Color("ff5a7a")).rotation_degrees.y = -90.0
	daylight.add_evening_light(shop, Vector3(-5.1, 2.6, 5.1), Color("ff7a6a"), 1.2, 5.0, 2.2)
	# Trzy reflektorki nad szyldem i lampa nad wejsciem.
	daylight.add_evening_light(shop, Vector3(0, 4.9, 6.0), Color("ffe6b8"), 1.6, 6.5, 0.0)
	daylight.add_evening_light(shop, Vector3(-2.55, 2.4, 4.35), Color("ffd99a"), 1.3, 6.0, 1.1)
	daylight.add_evening_light(get_node("BusStop") as Node3D, Vector3(0, 2.15, 0.1), Color("dce9ff"), 1.0, 4.5, 0.0)
	daylight.add_evening_light(get_node("Shrine") as Node3D, Vector3(0, 1.5, 0.75), Color("ffae5a"), 0.9, 3.5, 0.9)
	daylight.add_evening_light(get_node("Station") as Node3D, Vector3(2.5, 3.6, 4.0), Color("5f97ff"), 1.4, 7.0, 1.6)
	daylight.add_evening_light(get_node("Barn") as Node3D, Vector3(1.6, 3.3, 6.5), Color("ffd08a"), 1.4, 8.0, 1.0)
	daylight.add_evening_light(get_node("Firehouse") as Node3D, Vector3(4.0, 3.2, 5.4), Color("ffd99a"), 1.4, 7.5, 1.2)
	daylight.add_evening_light(get_node("Firehouse") as Node3D, Vector3(-0.5, 2.7, -0.4), Color("ffcf8f"), 2.2, 10.0, 0.0)
	daylight.add_evening_light(get_node("StationHouse") as Node3D, Vector3(0, 2.4, 3.6), Color("ffe2ae"), 1.4, 8.0, 1.2)
	daylight.add_evening_light(get_node("Church") as Node3D, Vector3(0, 3.6, 11.5), Color("ffdca0"), 1.6, 10.0, 0.0)


func _build_field() -> void:
	var field := B.group(self, "Field", Vector3.ZERO)
	var center := FIELD.get_center()
	B.box(field, Vector3(FIELD.size.x, 0.02, FIELD.size.y), Vector3(center.x, 0, center.y), DIRT, false)
	var stalk := BoxMesh.new()
	stalk.size = Vector3(0.35, 0.9, 0.12)
	var stalks: Array[Transform3D] = []
	for row in int(FIELD.size.y / 0.8):
		for column in int(FIELD.size.x / 0.5):
			var pos := Vector3(
				FIELD.position.x + 0.25 + column * 0.5 + _rng.randf_range(-0.12, 0.12),
				0.45,
				FIELD.position.y + 0.4 + row * 0.8 + _rng.randf_range(-0.1, 0.1))
			var turn := Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6))
			stalks.append(Transform3D(turn.scaled(Vector3(1, _rng.randf_range(0.8, 1.1), 1)), pos))
	B.many(field, stalk, stalks, Color("d3b257"))
	_cover(self, "FieldCover", Vector3(center.x, 0, center.y), Vector3(FIELD.size.x, 1.0, FIELD.size.y))


func _build_bins() -> void:
	for i in BINS.size():
		# Przodem do głównej drogi.
		var bin := B.group(self, "TrashBin%d" % (i + 1), BINS[i], 180.0 if BINS[i].z > 0.0 else 0.0)
		bin.add_to_group("trash_bin")
		B.model(bin, "props/trash_bin", Vector3.ZERO)
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.8, 1.0, 0.8)
		B.collider(bin, shape, Vector3(0, 0.5, 0))


func _build_trees() -> void:
	var spots: Array[Vector2] = []
	var outer := HALF_SIZE + FOREST_DEPTH
	for i in 2200:
		var spot := Vector2(_rng.randf_range(-outer, outer), _rng.randf_range(-outer, outer))
		var in_forest := maxf(absf(spot.x), absf(spot.y)) > HALF_SIZE + 1.0
		# W samej wsi drzewa są rzadkie.
		if (in_forest or i % 18 == 0) and _is_free_for_tree(spot, spots):
			spots.append(spot)

	var trunks: Array[Transform3D] = []
	var needles: Array[Transform3D] = []
	var birch_trunks: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	var trees := B.group(self, "Trees", Vector3.ZERO)
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.25
	trunk_shape.height = 4.0
	for spot in spots:
		var size := _rng.randf_range(0.8, 1.4)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size)
		var base := Vector3(spot.x, 0, spot.y)
		if _rng.randf() < 0.6:
			trunks.append(Transform3D(basis, base + Vector3.UP * 1.5 * size))
			needles.append(Transform3D(basis, base + Vector3.UP * 4.0 * size))
			needles.append(Transform3D(basis.scaled(Vector3.ONE * 0.7), base + Vector3.UP * 5.8 * size))
		else:
			birch_trunks.append(Transform3D(basis, base + Vector3.UP * 1.5 * size))
			leaves.append(Transform3D(basis, base + Vector3.UP * 4.2 * size))
		B.collider(trees, trunk_shape, base + Vector3.UP * 2.0)

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.2
	trunk.height = 3.0
	trunk.radial_segments = 6
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.7
	cone.height = 4.0
	cone.radial_segments = 7
	var crown := SphereMesh.new()
	crown.radius = 1.5
	crown.height = 3.8
	crown.radial_segments = 8
	crown.rings = 4
	B.many(trees, trunk, trunks, Color("5b4431"))
	B.many(trees, cone, needles, Color("3c5f3a"))
	B.many(trees, trunk, birch_trunks, Color("dddacf"))
	B.many(trees, crown, leaves, Color("86a34a"))


## Bez kolizji, bo w krzaki się wchodzi.
func _build_bushes() -> void:
	var bushes := B.group(self, "Bushes", Vector3.ZERO)
	var source := (load("res://assets/forest/Bush_1_A_Color1.gltf") as PackedScene).instantiate()
	var mesh := (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	source.free()
	var transforms: Array[Transform3D] = []
	for i in BUSHES.size():
		var center := Vector3(BUSHES[i].x, 0, BUSHES[i].y)
		# Pierścień z pustym środkiem: kucający ma oczy tuż nad liśćmi, więc widzi, kto idzie.
		# Kąty zależą od numeru kępy, żeby każda była inna.
		for k in 7:
			var angle := k * TAU / 7.0 + i
			var offset := Vector3(cos(angle) * 1.15, 0, sin(angle) * 0.95)
			var size := 3.9 + fposmod(i * 0.37 + k * 0.61, 1.0) * 0.8
			transforms.append(Transform3D(Basis(Vector3.UP, i * 1.7 + k * 2.1).scaled(Vector3.ONE * size), center + offset))
		_cover(bushes, "Bush%d" % (i + 1), center, BUSH_SIZE)
	B.many(bushes, mesh, transforms)


func _cover(parent: Node3D, cover_name: String, pos: Vector3, size: Vector3) -> void:
	_marker(parent, cover_name, pos, "cover").set_meta("size", size)


func _is_free_for_tree(spot: Vector2, taken: Array[Vector2]) -> bool:
	if absf(spot.y) < 6.0:
		return false
	for other in taken:
		if spot.distance_to(other) < 2.4:
			return false
	if not Outskirts.is_clear(spot):
		return false
	if maxf(absf(spot.x), absf(spot.y)) > HALF_SIZE:
		return true
	if absf(spot.x - 2.0) < 11.0 or FIELD.grow(2.0).has_point(spot):
		return false
	if spot.distance_to(Vector2(POND.x, POND.z)) < POND_RADIUS + 2.0:
		return false
	for house in HOUSES:
		if spot.distance_to(Vector2(house[0].x, house[0].z)) < 10.0:
			return false
	if spot.distance_to(Vector2(STATION.x, STATION.z)) < 9.0 or DOG_YARD.grow(2.5).has_point(spot):
		return false
	if spot.distance_to(Vector2(-14, -12)) < 12.0:
		return false
	for bin in BINS:
		if spot.distance_to(Vector2(bin.x, bin.z)) < 2.0:
			return false
	for scrap in LOOSE_SCRAP:
		if spot.distance_to(scrap) < 1.8:
			return false
	for can in CAN_SPOTS:
		if spot.distance_to(can) < 1.5:
			return false
	return true


func _build_borders() -> void:
	var borders := B.group(self, "Borders", Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var along_z := BoxShape3D.new()
		along_z.size = Vector3(1, 12, HALF_SIZE * 2.0 + 2.0)
		B.collider(borders, along_z, Vector3(side * (Outskirts.EDGE_X + 0.5), 6, 0))
		var along_x := BoxShape3D.new()
		along_x.size = Vector3(Outskirts.EDGE_X * 2.0 + 2.0, 12, 1)
		B.collider(borders, along_x, Vector3(0, 6, side * (HALF_SIZE + 0.5)))


func _place_markers() -> void:
	var cans := B.group(self, "CanSpots", Vector3.ZERO)
	for i in CAN_SPOTS.size():
		_marker(cans, "Can%d" % (i + 1), Vector3(CAN_SPOTS[i].x, 0, CAN_SPOTS[i].y), "can_spot")
	for spot in DOG_CANS:
		_marker(cans, "DogCan", Vector3(spot.x, 0, spot.y), "can_spot")
	for spot in LOOSE_SCRAP:
		_marker(cans, "Scrap", Vector3(spot.x, 0, spot.y), "scrap_spot").set_meta("house", -1)
	var spawns := B.group(self, "Spawns", Vector3.ZERO)
	for i in 8:
		_marker(spawns, "Spawn%d" % (i + 1), Vector3(-3.5 + i * 1.5, 0, 1.5), "player_spawn")


func _marker(parent: Node3D, marker_name: String, pos: Vector3, group_name: String) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.position = pos
	marker.add_to_group(group_name)
	parent.add_child(marker, true)
	return marker


func _place_people() -> void:
	var people := B.group(self, "People", Vector3.ZERO)
	for data in PEOPLE:
		var npc := Npc.create(data[0])
		npc.position = data[1]
		npc.rotation_degrees.y = data[2]
		people.add_child(npc)
	# Buda psa.
	B.model(self, "props/kennel", Vector3(51, 0, -23.6))
	B.solid(self, Vector3(1.2, 0.9, 1.3), Vector3(51, 0, -23.6))
