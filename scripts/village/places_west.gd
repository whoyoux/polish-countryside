extends RefCounted
## Zachodni koniec wsi: ogrodki dzialkowe na polnoc od drogi i dzikie wysypisko w lesie na poludnie.
## Pilnuje ich i dopelnia lupem Allotments oraz Scrap.

const B := preload("res://scripts/village/builder.gd")

const ALLOTMENTS := Rect2(-102, -42, 34, 30)
const DUMP := Rect2(-120, 26, 40, 32)
const SHEDS: Array[Color] = [Color("8fa86a"), Color("c9a24a"), Color("9a6a8a"), Color("6a8fa8"), Color("b06a4a"), Color("a8a49a")]
const SOIL := Color("5a4530")
const RUST := Color("8a4b2c")
const WOOD := Color("7a5a3a")
const DARK := Color("26262a")
const STEEL := Color("8d959a")
const WHITE := Color("ece7da")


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
	B.box(garden, Vector3(3, 0.02, 38.0), Vector3(middle, 0, -21.5), Color("9a8460"), false)
	for x: float in [-1.9, 1.9]:
		B.box(garden, Vector3(0.14, 3.0, 0.14), Vector3(middle + x, 0, south), WOOD)
	B.box(garden, Vector3(4.2, 0.7, 0.08), Vector3(middle, 2.4, south), WHITE, false)
	B.sign_text(garden, "R.O.D. „RELAKS”", Vector3(middle, 2.82, south + 0.05), 0.36, Color("3d6b3a"))
	B.sign_text(garden, "OBCYM GRABIAMI", Vector3(middle, 2.54, south + 0.05), 0.15, Color("b3282d"))
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var center := Vector3(middle + side * 9.0, 0, south - 5.5 - floorf(i / 2.0) * 9.3)
		var plot := B.group(garden, "Plot%d" % (i + 1), center, 90.0 if side < 0.0 else -90.0)
		# Os +Z dzialki prowadzi do sciezki. Altanka stoi z tylu.
		B.box(plot, Vector3(3.0, 2.2, 2.4), Vector3(-1.6, 0, -4.8), SHEDS[i])
		B.roof(plot, Vector3(3.5, 0.9, 2.9), Vector3(-1.6, 2.2, -4.8), RUST if i % 2 else Color("4d4a48"))
		B.box(plot, Vector3(0.8, 1.8, 0.05), Vector3(-2.2, 0, -3.58), WOOD, false)
		B.box(plot, Vector3(0.7, 0.6, 0.05), Vector3(-0.9, 1.0, -3.58), Color("8fb3c4"), false)
		# Kompostownik ze sztachet.
		for k in 4:
			B.box(plot, Vector3(1.3, 0.14, 0.05), Vector3(2.6, 0.08 + k * 0.2, -4.4), WOOD, false)
			B.box(plot, Vector3(1.3, 0.14, 0.05), Vector3(2.6, 0.08 + k * 0.2, -5.6), WOOD, false)
			B.box(plot, Vector3(0.05, 0.14, 1.2), Vector3(3.25, 0.08 + k * 0.2, -5.0), WOOD, false)
		B.box(plot, Vector3(1.2, 0.5, 1.1), Vector3(2.6, 0, -5.0), SOIL, false)
		# Grzadki z kapusta albo pomidorami przy palikach.
		for bed in 2:
			var x := -1.6 + bed * 3.0
			B.box(plot, Vector3(1.5, 0.12, 5.0), Vector3(x, 0, 0.6), SOIL, false)
			for k in 5:
				var at := Vector3(x, 0.12, -1.4 + k * 1.0)
				if (i + bed) % 2 == 0:
					B.cylinder(plot, 0.26, 0.24, at, Color("7fa65a"), false)
					B.cylinder(plot, 0.16, 0.1, at + Vector3.UP * 0.22, Color("a5c47a"), false)
				else:
					B.box(plot, Vector3(0.04, 1.1, 0.04), at, WOOD, false)
					B.cylinder(plot, 0.18, 0.8, at + Vector3(0.05, 0.05, 0), Color("4f7a3a"), false)
					B.cylinder(plot, 0.07, 0.12, at + Vector3(0.18, 0.5, 0.1), Color("d0342c"), false)
		kit.marker(plot, "Can", Vector3(3.9, 0, -3.6), "can_spot")
		if i % 2 == 0:
			kit.marker(plot, "Pickle", Vector3(0.5, 0, -4.2), "pickle_spot")
		else:
			kit.marker(plot, "Scrap", Vector3(0.7, 0, -4.4), "scrap_spot").set_meta("house", -1)


static func _build_dump(village: Node3D, kit: GDScript) -> void:
	var dump := B.group(village, "Dump", Vector3(DUMP.get_center().x, 0, DUMP.get_center().y))
	B.box(dump, Vector3(3, 0.015, 26), Vector3(9, 0, -26), Color("8a7250"), false)
	B.box(dump, Vector3(26, 0.02, 20), Vector3.ZERO, Color("7d6a50"), false)
	B.box(dump, Vector3(0.1, 1.8, 0.1), Vector3(6.6, 0, -13), WOOD, false)
	B.box(dump, Vector3(1.7, 0.8, 0.05), Vector3(6.6, 1.2, -13), WHITE, false)
	var plate := B.group(dump, "Plate", Vector3(6.6, 0, -13.03), 180.0)
	B.sign_text(plate, "ZAKAZ WYSYPYWANIA", Vector3(0, 1.75, 0), 0.2, Color("b3282d"))
	B.sign_text(plate, "PODPISANO: WSZYSCY", Vector3(0, 1.45, 0), 0.14, DARK)
	# Wrak malucha na klockach.
	var car := B.group(dump, "Car", Vector3(-6, 0, -2), 35.0)
	B.box(car, Vector3(1.4, 0.55, 3.1), Vector3(0, 0.3, 0), Color("b8823a"))
	B.box(car, Vector3(1.25, 0.5, 1.6), Vector3(0, 0.85, -0.2), Color("a06f30"))
	B.box(car, Vector3(1.28, 0.3, 1.3), Vector3(0, 0.95, -0.2), Color("4a5a60"), false)
	for x: float in [-0.55, 0.55]:
		for z: float in [-1.0, 1.0]:
			B.box(car, Vector3(0.25, 0.3, 0.3), Vector3(x, 0, z), Color("a3a29b"), false)
	for data: Array in [[Vector3(7, 0, 4), 0.0], [Vector3(-2, 0, 7), 50.0], [Vector3(2.5, 0, -6), 110.0]]:
		var pile := B.group(dump, "Pile", data[0], data[1])
		B.solid(pile, Vector3(2.6, 1.0, 2.0), Vector3.ZERO)
		for i in 9:
			var turn := B.group(pile, "Junk", Vector3(sin(i * 2.4) * 0.9, 0.12 * (i % 4), cos(i * 1.9) * 0.7), i * 47.0)
			turn.rotation_degrees.z = sin(i * 3.1) * 14.0
			B.box(turn, Vector3(0.9 + 0.3 * (i % 3), 0.35 + 0.15 * (i % 2), 0.7), Vector3.ZERO, [RUST, STEEL, Color("5f7a6a"), Color("d8d2c0")][i % 4], false)
	# Lodowka i pralka, jak kazde szanujace sie wysypisko.
	B.box(dump, Vector3(0.75, 1.7, 0.7), Vector3(-9, 0, 5), WHITE)
	B.box(dump, Vector3(0.7, 0.85, 0.65), Vector3(-7.9, 0, 5.3), Color("dcdcd6"))
	B.cylinder(dump, 0.22, 0.02, Vector3(-7.9, 0.86, 5.3), DARK, false)
	for i in 7:
		B.cylinder(dump, 0.42, 0.22, Vector3(10.2 + (i % 2) * 0.25, 0.22 * floorf(i / 2.0), -2.5 + (i % 2) * 0.9), DARK, i < 2)
	for at: Vector2 in [Vector2(-4, -5), Vector2(-9, -4), Vector2(-11, 2), Vector2(-5, 3), Vector2(1, 3), Vector2(5, 8), Vector2(9, 7), Vector2(9.5, 1), Vector2(5, -3), Vector2(-1, -8)]:
		var spot: Marker3D = kit.marker(dump, "Scrap", Vector3(at.x, 0, at.y), "scrap_spot")
		spot.set_meta("house", -1)
		# Lepszy zlom niz gdzie indziej poza posesjami.
		spot.set_meta("rich", true)
	for at: Vector2 in [Vector2(11, 5), Vector2(-7, 8.5), Vector2(4, 0), Vector2(0, -3)]:
		kit.marker(dump, "Can", Vector3(at.x, 0, at.y), "can_spot")
