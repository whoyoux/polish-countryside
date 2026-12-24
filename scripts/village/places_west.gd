extends RefCounted
## Zachodni koniec wsi: ogrodki dzialkowe na polnoc od drogi i dzikie wysypisko w lesie na poludnie.
## Pilnuje ich i dopelnia lupem Allotments oraz Scrap.

const B := preload("res://scripts/village/builder.gd")

const ALLOTMENTS := Rect2(-102, -42, 34, 30)
const DUMP := Rect2(-120, 26, 40, 32)
## Kolor scian i dachu altanek, po kolei.
const SHEDS: Array[Color] = [Color("8fa86a"), Color("c9a24a"), Color("9a6a8a"), Color("6a8fa8"), Color("b06a4a"), Color("a8a49a")]
const RUST := Color("8a4b2c")
const ROOF_DARK := Color("6b6864")
const DARK := Color("26262a")

## Drobiazgi na dzialkach: numer dzialki (od 0), model, miejsce i obrot wzgledem srodka dzialki.
## Os +Z dzialki prowadzi do sciezki, grzadki leza na x od -2.4 do 2.2, a altanka stoi z tylu po lewej.
const GARDEN_THINGS: Array[Array] = [
	[0, "props/cd_line", Vector3(-1.6, 0, 0.6), 0.0], [0, "props/drum_grill", Vector3(3.3, 0, 2.2), 0.0],
	[0, "props/plastic_chair", Vector3(3.3, 0, 3.5), 170.0], [0, "props/plastic_chair", Vector3(3.1, 0, 0.9), 12.0],
	[0, "props/gnome_toast", Vector3(0.5, 0, 6.2), 0.0], [0, "nature/sunflower", Vector3(-3.5, 0, 0.4), 20.0],
	[1, "props/tire_swan", Vector3(-0.1, 0, 5.2), -30.0], [1, "nature/sunflower", Vector3(-3.6, 0, -2.6), 0.0],
	[1, "nature/sunflower", Vector3(-3.9, 0, -1.7), 50.0], [1, "props/gnome_toast", Vector3(0.6, 0, -2.9), -20.0],
	[2, "props/scarecrow_garden", Vector3(-3.2, 0, 1.4), 15.0], [2, "nature/sunflower", Vector3(3.2, 0, 1.0), 0.0],
	[2, "nature/sunflower", Vector3(3.6, 0, 1.9), -30.0], [2, "nature/sunflower", Vector3(3.1, 0, 2.8), 25.0],
	[3, "props/drum_grill", Vector3(3.3, 0, 1.8), 0.0], [3, "props/plastic_chair", Vector3(3.5, 0, 3.1), 190.0],
	[3, "props/plastic_chair", Vector3(2.9, 0, 0.5), -14.0], [3, "props/cd_line", Vector3(1.4, 0, 0.6), 0.0],
	[3, "props/gnome_toast", Vector3(-0.4, 0, 6.0), 15.0], [3, "props/tire_swan", Vector3(-3.3, 0, 4.4), 20.0],
	[4, "props/tire_swan", Vector3(0.2, 0, 5.0), 10.0], [4, "props/gnome_toast", Vector3(-3.4, 0, 3.6), 25.0],
	[5, "props/scarecrow_garden", Vector3(3.3, 0, 1.2), -20.0], [5, "props/cd_line", Vector3(1.4, 0, 0.6), 0.0],
	[5, "nature/sunflower", Vector3(-3.4, 0, -0.6), 0.0], [5, "nature/sunflower", Vector3(-3.7, 0, 0.5), 60.0],
]
const TUBS: Array[int] = [0, 2]
const GREENHOUSES: Array[int] = [1, 4]

## Wysypisko: worki i rozsypane smieci, wzgledem jego srodka. Omijaja miejsca na zlom i puszki.
const BAGS: Array[Vector3] = [
	Vector3(8.8, 0, 3.0), Vector3(5.4, 0, 4.9), Vector3(8.9, 0, 5.3), Vector3(-3.7, 0, 7.6), Vector3(-0.5, 0, 6.3), Vector3(-1.2, 0, 8.4),
	Vector3(4.2, 0, -6.9), Vector3(1.0, 0, -6.6), Vector3(-10.2, 0, 5.6), Vector3(-6.7, 0, 5.8), Vector3(-12.2, 0, -5.6), Vector3(12.0, 0, 1.6),
	Vector3(12.3, 0, 2.4), Vector3(-12.4, 0, 6.2),
]


static func build(village: Node3D, kit: GDScript) -> void:
	_build_allotments(village, kit)
	_build_dump(village, kit)


static func _build_allotments(village: Node3D, kit: GDScript) -> void:
	var garden := B.group(village, "Allotments", Vector3.ZERO)
	var west := ALLOTMENTS.position.x
	var east := ALLOTMENTS.end.x
	var north := ALLOTMENTS.position.y
	var south := ALLOTMENTS.end.y
	var middle := ALLOTMENTS.get_center().x
	village._fence(garden, Vector2(west, north), Vector2(west, south))
	village._fence(garden, Vector2(east, north), Vector2(east, south))
	village._fence(garden, Vector2(west, south), Vector2(middle - 1.8, south))
	village._fence(garden, Vector2(middle + 1.8, south), Vector2(east, south))
	# Dziura w plocie z tylu, dla tych, ktorzy nie lubia bramy.
	village._fence(garden, Vector2(west, north), Vector2(west + 4.0, north))
	village._fence(garden, Vector2(west + 6.5, north), Vector2(east, north))
	_track(garden, Vector3(middle, 0, -21.5), 19)
	for x: float in [-1.9, 1.9]:
		B.solid(garden, Vector3(0.14, 3.0, 0.14), Vector3(middle + x, 0, south))
	B.model(garden, "props/gate_garden", Vector3(middle, 0, south))
	B.sign_text(garden, "R.O.D. „RELAKS”", Vector3(middle, 2.82, south + 0.05), 0.36, Color("3d6b3a"))
	B.sign_text(garden, "OBCYM GRABIAMI", Vector3(middle, 2.54, south + 0.05), 0.15, Color("b3282d"))
	# Wszystko, co sie powtarza, zbiera sie tutaj i rysuje na koncu razem: model -> miejsca.
	var places := {}
	for side: float in [-1.0, 1.0]:
		_place(places, "props/tire_swan", Transform3D(Basis(Vector3.UP, side * 0.35), Vector3(middle + side * 3.1, 0, south + 1.1)))
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var center := Vector3(middle + side * 9.0, 0, south - 5.5 - floorf(i / 2.0) * 9.3)
		var plot := B.group(garden, "Plot%d" % (i + 1), center, 90.0 if side < 0.0 else -90.0)
		_build_plot(village, plot, i, places)
		kit.marker(plot, "Can", Vector3(3.9, 0, -3.6), "can_spot")
		if i % 2 == 0:
			kit.marker(plot, "Pickle", Vector3(0.5, 0, -4.2), "pickle_spot")
		else:
			kit.marker(plot, "Scrap", Vector3(0.7, 0, -4.4), "scrap_spot").set_meta("house", -1)
	_draw(garden, places)


## Os +Z dzialki prowadzi do sciezki. Altanka stoi z tylu.
static func _build_plot(village: Node3D, plot: Node3D, index: int, places: Dictionary) -> void:
	var shed := B.model(plot, "buildings/garden_shed" if index % 2 == 0 else "buildings/garden_cabin", Vector3(-1.6, 0, -4.8))
	B.tint(shed, "Walls", SHEDS[index])
	B.tint(shed, "Roof", RUST if index % 2 else ROOF_DARK)
	B.solid(plot, Vector3(3.0, 2.2, 2.4), Vector3(-1.6, 0, -4.8))
	# Wieczorem nie na kazdej dzialce ktos siedzi.
	if index % 3 == 0:
		village._evening_light(shed)
	else:
		(shed.get_node("LightWindows") as Node3D).visible = false
	_place(places, "props/compost", plot.transform * _at(Vector3(2.6, 0, -5.0)))
	for bed in 2:
		_place(places, "props/bed_cabbage" if (index + bed) % 2 == 0 else "props/bed_tomato", plot.transform * _at(Vector3(-1.6 + bed * 3.0, 0, 0.6), 180.0 * (index % 2)))
	for x: float in [-3.6, -2.1, 2.1, 3.6]:
		_place(places, "props/fence_picket", plot.transform * _at(Vector3(x, 0, 6.95)))
	for thing: Array in GARDEN_THINGS:
		if thing[0] == index:
			_place(places, thing[1], plot.transform * _at(thing[2], thing[3]))
	if index in TUBS:
		# Pod rynna, z boku altanki.
		_place(places, "props/bathtub", plot.transform * _at(Vector3(-3.85, 0, -4.1), 90.0))
		B.solid(plot, Vector3(0.9, 0.7, 1.8), Vector3(-3.85, 0, -4.1))
	if index in GREENHOUSES:
		_place(places, "props/greenhouse", plot.transform * _at(Vector3(3.4, 0, 0.2)))
		B.solid(plot, Vector3(2.1, 1.8, 3.0), Vector3(3.4, 0, 0.2))
	if index == 0:
		village.daylight.add_evening_light(plot, Vector3(3.3, 1.0, 2.2), Color("ff8a3c"), 1.1, 5.0, 0.7)


static func _at(pos: Vector3, turn_deg := 0.0, size := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn_deg)).scaled(Vector3.ONE * size), pos)


static func _place(places: Dictionary, path: String, at: Transform3D) -> void:
	if not places.has(path):
		var fresh: Array[Transform3D] = []
		places[path] = fresh
	places[path].append(at)


static func _draw(parent: Node3D, places: Dictionary) -> void:
	for path: String in places:
		B.many_models(parent, path, places[path])


## Polna droga wzdluz osi Z z dwumetrowych kawalkow, co drugi obrocony.
static func _track(parent: Node3D, center: Vector3, pieces: int) -> void:
	var places: Array[Transform3D] = []
	for i in pieces:
		places.append(_at(center + Vector3(0, 0, (i - (pieces - 1) / 2.0) * 2.0), 180.0 * (i * i % 3 % 2)))
	B.many_models(parent, "nature/dirt_track", places)


static func _build_dump(village: Node3D, kit: GDScript) -> void:
	var dump := B.group(village, "Dump", Vector3(DUMP.get_center().x, 0, DUMP.get_center().y))
	_track(dump, Vector3(9, 0, -25), 14)
	B.model(dump, "nature/dirt_yard", Vector3.ZERO)
	B.model(dump, "props/dump_sign", Vector3(6.6, 0, -13), 180.0)
	# Tablica wisi krzywo, wiec napis tez.
	var plate := B.group(dump, "Plate", Vector3(6.6, 1.6, -13.02), 180.0)
	plate.rotation_degrees.z = -3.0
	B.sign_text(plate, "ZAKAZ WYSYPYWANIA", Vector3(0, 0.15, 0.005), 0.2, Color("b3282d"))
	B.sign_text(plate, "PODPISANO: WSZYSCY", Vector3(0, -0.15, 0.005), 0.14, DARK)
	B.model(dump, "props/dump_barrier", Vector3(11.4, 0, -12.6))
	B.solid(dump, Vector3(0.3, 1.2, 0.3), Vector3(11.4, 0, -12.6))
	# Wrak malucha na klockach.
	var car := B.group(dump, "Car", Vector3(-6, 0, -2), 35.0)
	B.model(car, "props/car_wreck", Vector3.ZERO)
	B.solid(car, Vector3(1.4, 0.55, 3.1), Vector3(0, 0.3, 0))
	B.solid(car, Vector3(1.25, 0.5, 1.6), Vector3(0, 0.85, -0.2))
	for data: Array in [[Vector3(7, 0, 4), 0.0, "props/dump_pile"], [Vector3(-2, 0, 7), 50.0, "props/dump_pile_metal"], [Vector3(2.5, 0, -6), 110.0, "props/dump_pile"]]:
		var pile := B.group(dump, "Pile", data[0], data[1])
		B.model(pile, data[2], Vector3.ZERO)
		B.solid(pile, Vector3(2.6, 1.0, 2.0), Vector3.ZERO)
	# Lodowka i pralka, jak kazde szanujace sie wysypisko.
	B.model(dump, "props/old_fridge", Vector3(-9, 0, 5))
	B.solid(dump, Vector3(0.75, 1.7, 0.7), Vector3(-9, 0, 5))
	B.model(dump, "props/old_washer", Vector3(-7.9, 0, 5.3))
	B.solid(dump, Vector3(0.7, 0.85, 0.65), Vector3(-7.9, 0, 5.3))
	# Salon pod chmurka: wersalka i telewizor, ktory wieczorem sniezy, choc pradu tu nie ma.
	B.model(dump, "props/old_couch", Vector3(-10.6, 0, -8.2), 12.0)
	B.solid(B.group(dump, "Couch", Vector3(-10.6, 0, -8.2), 12.0), Vector3(2.1, 0.6, 0.85), Vector3.ZERO)
	village._evening_light(B.model(dump, "props/old_tv", Vector3(-10.1, 0, -5.8), 190.0))
	B.solid(dump, Vector3(0.85, 1.1, 0.5), Vector3(-10.1, 0, -5.8))
	village.daylight.add_evening_light(dump, Vector3(-10.2, 0.9, -6.6), Color("8fb8e8"), 0.9, 4.5, 0.0)
	var tires: Array[Transform3D] = []
	for i in 7:
		var at := Vector3(10.2 + (i % 2) * 0.25, 0.22 * floorf(i / 2.0), -2.5 + (i % 2) * 0.9)
		tires.append(_at(at, i * 50.0))
		if i < 2:
			var shape := CylinderShape3D.new()
			shape.radius = 0.42
			shape.height = 0.22
			B.collider(dump, shape, at + Vector3.UP * 0.11)
	B.many_models(dump, "props/tire", tires)
	var bags: Array[Transform3D] = []
	var litter: Array[Transform3D] = []
	for i in BAGS.size():
		bags.append(_at(BAGS[i], i * 67.0, 0.85 + 0.12 * (i % 3)))
		litter.append(_at(BAGS[i] * 0.86 + Vector3.UP * 0.03, i * 40.0, 1.0 + 0.2 * (i % 3)))
	B.many_models(dump, "props/trash_bag", bags)
	B.many_models(dump, "props/litter", litter)
	for at: Vector2 in [Vector2(-4, -5), Vector2(-9, -4), Vector2(-11, 2), Vector2(-5, 3), Vector2(1, 3), Vector2(5, 8), Vector2(9, 7), Vector2(9.5, 1), Vector2(5, -3), Vector2(-1, -8)]:
		var spot: Marker3D = kit.marker(dump, "Scrap", Vector3(at.x, 0, at.y), "scrap_spot")
		spot.set_meta("house", -1)
		# Lepszy zlom niz gdzie indziej poza posesjami.
		spot.set_meta("rich", true)
	for at: Vector2 in [Vector2(11, 5), Vector2(-7, 8.5), Vector2(4, 0), Vector2(0, -3)]:
		kit.marker(dump, "Can", Vector3(at.x, 0, at.y), "can_spot")
