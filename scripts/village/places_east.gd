extends RefCounted
## Wschodni koniec wsi: remiza OSP i boisko LZS na polnoc od drogi, PGR na poludnie, a na koncu stacja PKP
## z torami w poprzek drogi. Wydarzenia i straznicy sa w Wedding, MatchDay, Train i Watchman.

const B := preload("res://scripts/village/builder.gd")

## Remiza stoi frontem (+Z) do drogi.
const FIREHOUSE := Vector3(80, 0, -12.5)
const HALL := Vector2(14, 9)
const PITCH := Rect2(66, -52, 30, 20)
const PGR := Rect2(68, 14, 38, 44)
## Woz strazacki, liczac od remizy.
const TRUCK := Vector3(11.8, 0, 0.6)
const RAIL_X := 114.0
const PLATFORM := Rect2(108, -36, 3.6, 26)

const WHITE := Color("ece7da")
const DARK := Color("26262a")
const RED := Color("b3282d")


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
	B.model(house, "buildings/firehouse", Vector3.ZERO)
	B.model(house, "buildings/firehouse_inside", Vector3.ZERO)
	B.solid(house, Vector3(HALL.x, 3.4, 0.2), Vector3(0, 0, -half.y))
	for x: float in [-half.x, half.x]:
		B.solid(house, Vector3(0.2, 3.4, HALL.y), Vector3(x, 0, 0))
	# Front: brama garazowa (zamknieta) i wejscie na sale przy x = 4.
	B.solid(house, Vector3(9.6, 3.4, 0.2), Vector3(-2.2, 0, half.y))
	B.solid(house, Vector3(1.6, 3.4, 0.2), Vector3(6.2, 0, half.y))
	B.solid(house, Vector3(2.8, 0.9, 0.2), Vector3(4.0, 2.5, half.y))
	B.solid(house, Vector3(HALL.x + 0.8, 0.25, HALL.y + 0.8), Vector3(0, 3.4, 0))
	B.sign_text(house, "OSP BŁOTNICA", Vector3(-1.0, 4.05, half.y + 0.27), 0.55, WHITE)
	B.sign_text(house, "SALA NA WESELA, STYPY I ZEBRANIA", Vector3(4.0, 2.72, half.y + 0.22), 0.16, RED)
	B.solid(house, Vector3(1.8, 6.5, 1.8), Vector3(-half.x - 1.1, 0, -2.0))
	kit.marker(house, "HallDoor", Vector3(4.0, 0, half.y + 1.8), "hall_door")
	# Woz przed remiza. Odpala tylko z gorki, a gorki we wsi nie ma.
	var truck := B.model(house, "vehicles/fire_truck", TRUCK, -18.0)
	B.solid(truck, Vector3(2.3, 2.4, 6.1), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		B.sign_text(truck, "STRAŻ", Vector3(side * 1.18, 1.16, -0.95), 0.24, RED).rotation_degrees.y = 90.0 * side
	# Dwa dlugie stoly na sali, talerze sa po obu stronach.
	for row in 2:
		var z := -2.7 + row * 3.2
		B.model(house, "props/hall_table", Vector3(-1.4, 0, z))
		B.solid(house, Vector3(8.5, 0.8, 0.9), Vector3(-1.4, 0, z))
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
	B.many_models(pitch, "props/football_pitch", [Transform3D.IDENTITY], false)
	var flags: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		B.model(pitch, "props/football_goal", Vector3(side * half.x, 0, 0), 0.0 if side > 0.0 else 180.0)
		for z: float in [-2.2, 2.2]:
			B.solid(pitch, Vector3(0.12, 2.1, 0.12), Vector3(side * half.x, 0, z))
		for z: float in [-half.y, half.y]:
			flags.append(Transform3D(Basis(Vector3.UP, 0.6 * side), Vector3(side * half.x, 0, z)))
	B.many_models(pitch, "props/corner_flag", flags)
	# Trybuna: trzy rzedy desek, tylem do drogi.
	var stand := B.group(pitch, "Stand", Vector3(0, 0, half.y + 4.0))
	B.model(stand, "props/football_stand", Vector3.ZERO)
	for row in 3:
		B.solid(stand, Vector3(20, 0.35 + row * 0.35, 0.8), Vector3(0, 0, row * 0.8))
	for i in 12:
		_event_spot(stand, kit, Vector3(-9.0 + i * 1.65, 0, -0.9 if i % 2 == 0 else 2.6), "match")
	for i in 6:
		kit.marker(stand, "Fan", Vector3(-7.5 + i * 3.0, 0.35 + (i % 2) * 0.35, (i % 2) * 0.8), "fan_spot")
	var board := B.group(pitch, "Board", Vector3(0, 0, -half.y - 1.5))
	B.model(board, "props/scoreboard", Vector3.ZERO)
	for x: float in [-1.8, 1.8]:
		B.solid(board, Vector3(0.12, 3.6, 0.12), Vector3(x, 0, 0))
	B.sign_text(board, "LZS „ORZEŁ” BŁOTNICA", Vector3(0, 3.27, 0.06), 0.32, WHITE)
	kit.marker(board, "Score", Vector3(0, 2.52, 0.06), "score_board")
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
	B.many_models(farm, "props/concrete_yard", [Transform3D(Basis.IDENTITY, Vector3(PGR.get_center().x, 0, gate))], false)
	var plate := B.group(farm, "Plate", Vector3(west - 0.1, 0, gate - 4.0), -90.0)
	B.model(plate, "props/pgr_sign", Vector3.ZERO)
	B.sign_text(plate, "PGR „POSTĘP”", Vector3(0, 1.5, 0.04), 0.36, RED)
	B.sign_text(plate, "NIECZYNNE OD 1991. STRÓŻ CZYNNY", Vector3(0, 1.12, 0.04), 0.13, DARK)
	# Dwie obory z wjazdem od strony podworza.
	for data: Array in [[Vector3(PGR.get_center().x, 0, north + 7.0), 0.0], [Vector3(PGR.get_center().x, 0, south - 7.0), 180.0]]:
		var barn := B.group(farm, "Cowshed", data[0], data[1])
		B.tint(B.model(barn, "buildings/cowshed", Vector3.ZERO), "Roof", Color("8f918b"))
		B.model(barn, "buildings/cowshed_inside", Vector3.ZERO)
		B.solid(barn, Vector3(28, 3.2, 0.25), Vector3(0, 0, -4))
		for x: float in [-14.0, 14.0]:
			B.solid(barn, Vector3(0.25, 3.2, 8), Vector3(x, 0, 0))
		B.solid(barn, Vector3(8.5, 3.2, 0.25), Vector3(-9.75, 0, 4))
		B.solid(barn, Vector3(3.0, 3.2, 0.25), Vector3(0, 0, 4))
		B.solid(barn, Vector3(8.5, 3.2, 0.25), Vector3(9.75, 0, 4))
		for x: float in [-9.0, -4.5, 4.5, 9.0]:
			B.solid(barn, Vector3(0.12, 1.2, 3.0), Vector3(x, 0, -2.4))
		for x: float in [-11.5, -6.7, 6.7, 11.5]:
			var spot: Marker3D = kit.marker(barn, "Scrap", Vector3(x, 0, -2.6), "scrap_spot")
			spot.set_meta("house", -1)
			spot.set_meta("rich", true)
		for x: float in [-10.0, 0.0, 10.0]:
			kit.marker(barn, "Can", Vector3(x, 0, 1.8), "can_spot")
	# Silos i ciagnik, ktory juz nie pojedzie.
	B.model(farm, "props/silo", Vector3(east - 5.0, 0, gate))
	var round_wall := CylinderShape3D.new()
	round_wall.radius = 2.0
	round_wall.height = 8.0
	B.collider(farm, round_wall, Vector3(east - 5.0, 4.0, gate))
	var tractor := B.model(farm, "vehicles/tractor_wreck", Vector3(west + 13.0, 0, gate + 1.0), 25.0)
	B.solid(tractor, Vector3(1.0, 1.4, 2.2), Vector3(0, 0, 0.6))
	B.solid(tractor, Vector3(1.9, 1.4, 1.4), Vector3(0, 0, -0.9))
	kit.marker(farm, "Gate", Vector3(west - 4.0, 0, gate), "pgr_gate")


static func _concrete_fence(village: Node3D, parent: Node3D, from: Vector2, to: Vector2) -> void:
	village._fence_line(parent, "concrete", Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y))
	var length := from.distance_to(to)
	var fence := B.group(parent, "Fence", Vector3(from.x, 0, from.y), -rad_to_deg((to - from).angle()))
	B.solid(fence, Vector3(length, 1.0, 0.15), Vector3(length / 2.0, 0, 0))


static func _build_railway(village: Node3D, kit: GDScript) -> void:
	var line := B.group(village, "Railway", Vector3(RAIL_X, 0, 0))
	var tracks: Array[Transform3D] = []
	for i in 26:
		tracks.append(Transform3D(Basis(Vector3.UP, PI * (i % 2)), Vector3(0, 0, -75.0 + i * 6.0)))
	B.many_models(line, "props/rail_track", tracks, false)
	# Przejazd bez rogatek, bo ktos oddal je na zlom.
	B.model(line, "props/rail_crossing", Vector3.ZERO)
	for data: Array in [[Vector3(-3.4, 0, 3.8), 1.0], [Vector3(3.4, 0, -3.8), -1.0]]:
		var post := B.model(line, "props/rail_cross", data[0], -90.0 * data[1])
		B.solid(post, Vector3(0.1, 2.6, 0.1), Vector3.ZERO)
	var stop := B.group(village, "TrainStop", Vector3(PLATFORM.get_center().x, 0, PLATFORM.get_center().y))
	B.model(stop, "props/platform", Vector3.ZERO)
	for z: float in [-7.0, 7.0]:
		B.model(stop, "props/bench", Vector3(-1.2, 0.05, z), 90.0)
		B.solid(stop, Vector3(0.5, 0.5, 1.7), Vector3(-1.2, 0, z))
	var house := B.group(village, "StationHouse", Vector3(103.2, 0, -23), 90.0)
	var building := B.model(house, "buildings/train_station", Vector3.ZERO)
	B.tint(building, "Roof", Color("8c3f2c"))
	building.find_child("LightWindows*", true, false).add_to_group("evening_light")
	B.solid(house, Vector3(9, 5.4, 5.5), Vector3.ZERO)
	B.sign_text(house, "BŁOTNICA PKP", Vector3(0, 2.86, 2.86), 0.45, Color("20345a"))
	B.sign_text(house, "KASA NIECZYNNA. KASJER TEŻ", Vector3(0, 2.35, 2.86), 0.13, RED)
	for i in 10:
		_event_spot(stop, kit, Vector3(-0.6 if i % 2 else 0.9, 0.05, -11.0 + i * 2.4), "train")
	kit.marker(village, "Can", Vector3(99, 0, -17), "can_spot")
	kit.marker(village, "Can", Vector3(110, 0, 6), "can_spot")
