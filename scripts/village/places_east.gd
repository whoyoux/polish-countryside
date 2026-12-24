extends RefCounted
## Wschodni koniec wsi: remiza OSP i boisko LZS na polnoc od drogi, PGR na poludnie, a na koncu stacja PKP
## z torami w poprzek drogi. Wydarzenia i straznicy sa w Wedding, MatchDay, Train i Watchman.

const B := preload("res://scripts/village/builder.gd")

## Remiza stoi frontem (+Z) do drogi.
const FIREHOUSE := Vector3(80, 0, -12.5)
const HALL := Vector2(14, 9)
const PITCH := Rect2(66, -52, 30, 20)
const PGR := Rect2(68, 14, 38, 44)
const RAIL_X := 114.0
const PLATFORM := Rect2(108, -36, 3.6, 26)

const WHITE := Color("ece7da")
const WOOD := Color("7a5a3a")
const STEEL := Color("8d959a")
const RUST := Color("8a4b2c")
const PLASTER := Color("cfc9b6")
const DARK := Color("26262a")
const RED := Color("b3282d")
const CONCRETE := Color("a3a29b")


static func build(village: Node3D, kit: GDScript) -> void:
	_build_firehouse(village, kit)
	_build_pitch(village, kit)
	_build_pgr(village, kit)
	_build_railway(village, kit)


## Miejsce, ktore zapelnia dopiero wydarzenie, a nie zwykle dorzucanie puszek.
static func _event_spot(parent: Node3D, kit: GDScript, pos: Vector3, event: String) -> void:
	kit.marker(parent, "EventCan", pos, "can_spot").set_meta("event", event)


static func _build_firehouse(village: Node3D, kit: GDScript) -> void:
	var house := B.group(village, "Firehouse", FIREHOUSE)
	var half := HALL / 2.0
	B.box(house, Vector3(HALL.x, 0.03, HALL.y), Vector3.ZERO, Color("a88a5e"), false)
	B.box(house, Vector3(HALL.x, 3.4, 0.2), Vector3(0, 0, -half.y), PLASTER)
	for x: float in [-half.x, half.x]:
		B.box(house, Vector3(0.2, 3.4, HALL.y), Vector3(x, 0, 0), PLASTER)
	# Front: brama garazowa (zamknieta) i wejscie na sale przy x = 4.
	B.box(house, Vector3(9.6, 3.4, 0.2), Vector3(-2.2, 0, half.y), PLASTER)
	B.box(house, Vector3(1.6, 3.4, 0.2), Vector3(6.2, 0, half.y), PLASTER)
	B.box(house, Vector3(2.8, 0.9, 0.2), Vector3(4.0, 2.5, half.y), PLASTER)
	B.box(house, Vector3(3.6, 2.8, 0.08), Vector3(-4.4, 0, half.y + 0.12), RED, false)
	for i in 4:
		B.box(house, Vector3(3.6, 0.05, 0.1), Vector3(-4.4, 0.5 + i * 0.6, half.y + 0.14), WHITE, false)
	B.box(house, Vector3(1.6, 1.1, 0.08), Vector3(0.2, 1.1, half.y + 0.1), Color("8fb3c4"), false)
	B.box(house, Vector3(HALL.x + 0.8, 0.25, HALL.y + 0.8), Vector3(0, 3.4, 0), Color("6b3427"))
	B.box(house, Vector3(6.0, 0.8, 0.1), Vector3(-1.0, 3.65, half.y + 0.2), RED, false)
	B.sign_text(house, "OSP BŁOTNICA", Vector3(-1.0, 4.05, half.y + 0.27), 0.55, WHITE)
	B.sign_text(house, "SALA NA WESELA, STYPY I ZEBRANIA", Vector3(4.0, 2.95, half.y + 0.12), 0.16, RED)
	# Wieza do suszenia wezy.
	B.box(house, Vector3(1.8, 6.5, 1.8), Vector3(-half.x - 1.1, 0, -2.0), PLASTER)
	B.box(house, Vector3(2.1, 0.3, 2.1), Vector3(-half.x - 1.1, 6.5, -2.0), Color("6b3427"), false)
	B.cylinder(house, 0.25, 0.4, Vector3(-half.x - 1.1, 6.8, -2.0), RED, false)
	kit.marker(house, "HallDoor", Vector3(4.0, 0, half.y + 1.8), "hall_door")
	# Dwa dlugie stoly na sali, talerze sa po obu stronach.
	for row in 2:
		var z := -2.7 + row * 3.2
		B.box(house, Vector3(8.5, 0.06, 0.9), Vector3(-1.4, 0.74, z), WHITE, false)
		B.solid(house, Vector3(8.5, 0.8, 0.9), Vector3(-1.4, 0, z))
		for i in 5:
			B.box(house, Vector3(0.08, 0.74, 0.7), Vector3(-5.4 + i * 2.0, 0, z), WOOD, false)
		for i in 3:
			kit.marker(house, "Plate", Vector3(-4.2 + i * 2.7, 0.8, z + 0.2), "plate_spot")
	for i in 3:
		kit.marker(house, "Guest", Vector3(4.6, 0, -3.0 + i * 1.5), "guest_spot")
		kit.marker(house, "Guest", Vector3(-5.5 + i * 2.6, 0, -1.1), "guest_spot")
	for i in 8:
		_event_spot(house, kit, Vector3(-6.0 + i * 1.7, 0, half.y + (2.2 if i % 2 else 3.4)), "wedding")
	kit.marker(house, "Can", Vector3(-half.x - 2.8, 0, 2.5), "can_spot")
	kit.marker(house, "Can", Vector3(half.x + 1.5, 0, -2.5), "can_spot")


static func _build_pitch(village: Node3D, kit: GDScript) -> void:
	var center := PITCH.get_center()
	var pitch := B.group(village, "Pitch", Vector3(center.x, 0, center.y))
	var half := PITCH.size / 2.0
	B.box(pitch, Vector3(PITCH.size.x, 0.015, PITCH.size.y), Vector3.ZERO, Color("7fa04a"), false)
	for z: float in [-half.y, half.y]:
		B.box(pitch, Vector3(PITCH.size.x, 0.02, 0.12), Vector3(0, 0, z), WHITE, false)
	for x: float in [-half.x, 0.0, half.x]:
		B.box(pitch, Vector3(0.12, 0.02, PITCH.size.y), Vector3(x, 0, 0), WHITE, false)
	# Lysina przed bramka, bo bramkarz stoi tam od lat.
	for side: float in [-1.0, 1.0]:
		B.cylinder(pitch, 1.8, 0.018, Vector3(side * (half.x - 1.2), 0, 0), Color("9a8460"), false)
		for z: float in [-2.2, 2.2]:
			B.box(pitch, Vector3(0.12, 2.1, 0.12), Vector3(side * half.x, 0, z), WHITE)
		B.box(pitch, Vector3(0.12, 0.12, 4.5), Vector3(side * half.x, 2.1, 0), WHITE, false)
	# Trybuna: trzy rzedy desek, tylem do drogi.
	var stand := B.group(pitch, "Stand", Vector3(0, 0, half.y + 4.0))
	for row in 3:
		B.box(stand, Vector3(20, 0.35 + row * 0.35, 0.8), Vector3(0, 0, row * 0.8), WOOD if row % 2 else Color("8c7354"))
	for i in 12:
		_event_spot(stand, kit, Vector3(-9.0 + i * 1.65, 0, -0.9 if i % 2 == 0 else 2.6), "match")
	for i in 6:
		kit.marker(stand, "Fan", Vector3(-7.5 + i * 3.0, 0.35 + (i % 2) * 0.35, (i % 2) * 0.8), "fan_spot")
	var board := B.group(pitch, "Board", Vector3(0, 0, -half.y - 1.5))
	for x: float in [-1.8, 1.8]:
		B.box(board, Vector3(0.12, 3.6, 0.12), Vector3(x, 0, 0), WOOD)
	B.box(board, Vector3(4.4, 1.6, 0.08), Vector3(0, 2.0, 0), Color("2c3a34"), false)
	B.sign_text(board, "LZS „ORZEŁ” BŁOTNICA", Vector3(0, 3.25, 0.06), 0.32, WHITE)
	kit.marker(board, "Score", Vector3(0, 2.6, 0.06), "score_board")
	for at: Vector3 in [Vector3(-half.x - 1.5, 0, 6), Vector3(half.x + 1.5, 0, -6)]:
		kit.marker(pitch, "Can", at, "can_spot")


static func _build_pgr(village: Node3D, kit: GDScript) -> void:
	var farm := B.group(village, "Pgr", Vector3.ZERO)
	var west := PGR.position.x
	var east := PGR.end.x
	var north := PGR.position.y
	var south := PGR.end.y
	var gate := PGR.get_center().y
	for pair: Array in [[Vector2(west, north), Vector2(west, gate - 2.5)], [Vector2(west, gate + 2.5), Vector2(west, south)], [Vector2(east, north), Vector2(east, south)],
		[Vector2(west, north), Vector2(east - 9.0, north)], [Vector2(east - 6.0, north), Vector2(east, north)], [Vector2(west, south), Vector2(east, south)]]:
		_concrete_fence(village, farm, pair[0], pair[1])
	B.box(farm, Vector3(7, 0.015, 3), Vector3(west - 3.0, 0, gate), Color("8a7250"), false)
	B.box(farm, Vector3(3, 0.015, gate + 1.0), Vector3(west - 5.0, 0, (gate + 4.0) / 2.0), Color("8a7250"), false)
	B.box(farm, Vector3(26, 0.02, 12), Vector3(PGR.get_center().x, 0, gate), CONCRETE, false)
	var plate := B.group(farm, "Plate", Vector3(west - 0.1, 0, gate - 4.0), -90.0)
	B.box(plate, Vector3(2.6, 0.9, 0.05), Vector3(0, 0.9, 0), WHITE, false)
	B.sign_text(plate, "PGR „POSTĘP”", Vector3(0, 1.5, 0.04), 0.36, RED)
	B.sign_text(plate, "NIECZYNNE OD 1991. STRÓŻ CZYNNY", Vector3(0, 1.12, 0.04), 0.13, DARK)
	# Dwie obory z wjazdem od strony podworza.
	for data: Array in [[Vector3(PGR.get_center().x, 0, north + 7.0), 0.0], [Vector3(PGR.get_center().x, 0, south - 7.0), 180.0]]:
		var barn := B.group(farm, "Cowshed", data[0], data[1])
		B.box(barn, Vector3(28, 3.2, 0.25), Vector3(0, 0, -4), PLASTER)
		for x: float in [-14.0, 14.0]:
			B.box(barn, Vector3(0.25, 3.2, 8), Vector3(x, 0, 0), PLASTER)
		B.box(barn, Vector3(8.5, 3.2, 0.25), Vector3(-9.75, 0, 4), PLASTER)
		B.box(barn, Vector3(3.0, 3.2, 0.25), Vector3(0, 0, 4), PLASTER)
		B.box(barn, Vector3(8.5, 3.2, 0.25), Vector3(9.75, 0, 4), PLASTER)
		B.roof(barn, Vector3(29, 2.2, 9), Vector3(0, 3.2, 0), Color("7d7f7a"))
		B.box(barn, Vector3(28.3, 0.12, 8.2), Vector3(0, 3.15, 0), Color("4d4a48"), false)
		for i in 6:
			B.box(barn, Vector3(1.1, 0.6, 0.06), Vector3(-12.5 + i * 5.0, 1.8, -4.14), Color("4a5a60"), false)
		for x: float in [-9.0, -4.5, 4.5, 9.0]:
			B.box(barn, Vector3(0.12, 1.2, 3.0), Vector3(x, 0, -2.4), STEEL)
		for x: float in [-11.5, -6.7, 6.7, 11.5]:
			var spot: Marker3D = kit.marker(barn, "Scrap", Vector3(x, 0, -2.6), "scrap_spot")
			spot.set_meta("house", -1)
			spot.set_meta("rich", true)
		for x: float in [-10.0, 0.0, 10.0]:
			kit.marker(barn, "Can", Vector3(x, 0, 1.8), "can_spot")
	# Silos i ciagnik, ktory juz nie pojedzie.
	B.cylinder(farm, 2.0, 8.0, Vector3(east - 5.0, 0, gate), STEEL)
	B.cylinder(farm, 2.1, 0.3, Vector3(east - 5.0, 8.0, gate), RUST, false)
	var tractor := B.group(farm, "Tractor", Vector3(west + 13.0, 0, gate + 1.0), 25.0)
	B.box(tractor, Vector3(1.0, 0.8, 2.2), Vector3(0, 0.6, 0.6), RUST)
	B.box(tractor, Vector3(1.4, 1.3, 1.1), Vector3(0, 0.8, -0.9), Color("9a3a2c"))
	for x: float in [-0.85, 0.85]:
		var wheel := B.group(tractor, "Wheel", Vector3(x, 0.65, -0.9))
		wheel.rotation_degrees.z = 90.0
		B.cylinder(wheel, 0.68, 0.3, Vector3(0, -0.15, 0), DARK, false)
	kit.marker(farm, "Gate", Vector3(west - 4.0, 0, gate), "pgr_gate")


static func _concrete_fence(village: Node3D, parent: Node3D, from: Vector2, to: Vector2) -> void:
	village._fence_line(parent, "concrete", Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y))
	var length := from.distance_to(to)
	var fence := B.group(parent, "Fence", Vector3(from.x, 0, from.y), -rad_to_deg((to - from).angle()))
	B.solid(fence, Vector3(length, 1.0, 0.15), Vector3(length / 2.0, 0, 0))


static func _build_railway(village: Node3D, kit: GDScript) -> void:
	var line := B.group(village, "Railway", Vector3(RAIL_X, 0, 0))
	B.box(line, Vector3(3.2, 0.03, 154), Vector3.ZERO, Color("8f8a80"), false)
	var tie := BoxMesh.new()
	tie.size = Vector3(2.4, 0.06, 0.28)
	var ties: Array[Transform3D] = []
	for i in 170:
		ties.append(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -76.0 + i * 0.9)))
	B.many(line, tie, ties, Color("5b4431"))
	for x: float in [-0.75, 0.75]:
		B.box(line, Vector3(0.09, 0.12, 154), Vector3(x, 0.03, 0), RUST, false)
	# Przejazd: rogatki sa tylko namalowane, bo prawdziwe ktos oddal na zlom.
	B.box(line, Vector3(3.4, 0.14, 6), Vector3.ZERO, Color("55565a"), false)
	for data: Array in [[Vector3(-3.4, 0, 3.8), 1.0], [Vector3(3.4, 0, -3.8), -1.0]]:
		var post := B.group(line, "Crossing", data[0], -90.0 * data[1])
		B.box(post, Vector3(0.1, 2.6, 0.1), Vector3.ZERO, WHITE)
		for turn: float in [35.0, -35.0]:
			var arm := B.group(post, "Arm", Vector3(0, 2.4, 0.07))
			arm.rotation_degrees.z = turn
			B.box(arm, Vector3(1.3, 0.16, 0.03), Vector3(0, -0.08, 0), RED, false)
	var stop := B.group(village, "TrainStop", Vector3(PLATFORM.get_center().x, 0, PLATFORM.get_center().y))
	B.box(stop, Vector3(PLATFORM.size.x, 0.05, PLATFORM.size.y), Vector3.ZERO, CONCRETE, false)
	B.box(stop, Vector3(0.25, 0.055, PLATFORM.size.y), Vector3(PLATFORM.size.x / 2.0 - 0.3, 0, 0), Color("e9d45a"), false)
	for z: float in [-7.0, 7.0]:
		B.model(stop, "props/bench", Vector3(-1.2, 0.05, z), 90.0)
		B.solid(stop, Vector3(0.5, 0.5, 1.7), Vector3(-1.2, 0, z))
	var house := B.group(village, "StationHouse", Vector3(103.2, 0, -23), 90.0)
	B.box(house, Vector3(9, 3.4, 5.5), Vector3.ZERO, Color("b5673f"))
	B.roof(house, Vector3(10, 2.0, 6.6), Vector3(0, 3.4, 0), Color("5a3a30"))
	B.box(house, Vector3(1.2, 2.2, 0.08), Vector3(0, 0, 2.78), WOOD, false)
	for x: float in [-3.0, 3.0]:
		B.box(house, Vector3(1.3, 1.2, 0.08), Vector3(x, 1.1, 2.78), Color("5d6b70"), false)
		B.box(house, Vector3(1.5, 0.14, 0.12), Vector3(x + 0.05, 1.7, 2.82), WOOD, false)
	B.box(house, Vector3(3.6, 0.7, 0.08), Vector3(0, 2.5, 2.8), WHITE, false)
	B.sign_text(house, "BŁOTNICA PKP", Vector3(0, 2.86, 2.86), 0.45, Color("20345a"))
	B.sign_text(house, "KASA NIECZYNNA. KASJER TEŻ", Vector3(0, 2.35, 2.86), 0.13, RED)
	for i in 10:
		_event_spot(stop, kit, Vector3(-0.6 if i % 2 else 0.9, 0.05, -11.0 + i * 2.4), "train")
	kit.marker(village, "Can", Vector3(99, 0, -17), "can_spot")
	kit.marker(village, "Can", Vector3(110, 0, 6), "can_spot")
