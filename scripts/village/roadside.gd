extends RefCounted
## Drobiazgi przy glownej drodze: pobocze, row z przepustami, laty na asfalcie, znaki, hydrant i slup ogloszeniowy.
## Przystanek i slupy sa w village.gd. Row jest tylko na poludnie od drogi, bo po polnocnej stronie stoja slupy.

const B := preload("res://scripts/village/builder.gd")
const Outskirts := preload("res://scripts/village/outskirts.gd")

const EDGE := 3.0
## Wyzej niz asfalt i polne drogi, zeby nie migalo z daleka.
const GRAVEL_Y := 0.03
const DITCH_Z := 4.3
## Odcinki rowu (od, do). Przerwy sa tam, gdzie sie chodzi: kapliczka, przystanek, komisariat i boczne drogi.
const DITCHES: Array[Vector2] = [Vector2(-124, -94), Vector2(-88, -66), Vector2(-62, -12), Vector2(22, 60), Vector2(66, 108)]
## Tu stoi tablica wyscigu (race.gd).
const DITCH_GAP := -47.0
## Boczne drogi po obu stronach: srodek X.
const SIDE_ROADS_NORTH: Array[float] = [-86.0, 2.0, 114.0]
const SIDE_ROADS_SOUTH: Array[float] = [-90.0, 2.0, 62.0, 114.0]
const COLUMN := Vector3(-2.7, 0, -6.6)

const DARK := Color("2b2b2b")
const WHITE := Color("ece7da")
const RED := Color("b3282d")

## Napisy na slupie ogloszeniowym: sciana (co 45 stopni od przodu w prawo), wysokosc, rozmiar, kolor, tekst.
const NOTICES: Array[Array] = [
	[0, 1.28, 0.11, RED, "DYSKOTEKA\nW REMIZIE\nSOBOTA 20:00\nBÓJKA 23:00"],
	[1, 1.5, 0.085, DARK, "KUPIĘ PUSZKI.\nPŁACĘ PÓŹNIEJ"],
	[2, 1.3, 0.1, DARK, "KABARET\n„POD CHMURKĄ”\nODWOŁANY\nZ POWODU\nDESZCZU"],
	[3, 0.95, 0.1, DARK, "ZGINĄŁ KOGUT.\nZNALAZCĘ\nPROSZĘ\nO CISZĘ"],
	[4, 1.25, 0.1, WHITE, "WYBORY\nSOŁTYSA\nKANDYDATÓW:\n1"],
	[5, 1.5, 0.06, DARK, "SPRZEDAM ROWER.\nNIE PYTAĆ,\nCZYJ"],
	[6, 1.35, 0.1, DARK, "WYCIECZKA DO\nLICHENIA I NA\nBAZAR"],
	[7, 0.95, 0.1, WHITE, "KURS TAŃCA.\nWŁASNE\nGUMOFILCE"],
]


static func build(village: Node3D, houses: Array[Array]) -> void:
	var road := B.group(village, "Roadside", Vector3.ZERO)
	_build_shoulders(road)
	_build_ditch(road, houses)
	_build_signs(road)
	_build_column(road)
	B.model(road, "props/hydrant", Vector3(13.4, 0, -5.2), 20.0)
	B.solid(road, Vector3(0.4, 0.95, 0.4), Vector3(13.4, 0, -5.2))


static func _build_shoulders(road: Node3D) -> void:
	var gravel: Array[Transform3D] = []
	var x := -Outskirts.EDGE_X + 2.0
	while x < Outskirts.EDGE_X:
		if not _crosses(SIDE_ROADS_NORTH, x):
			gravel.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, GRAVEL_Y, -EDGE)))
		if not _crosses(SIDE_ROADS_SOUTH, x):
			gravel.append(Transform3D(Basis.IDENTITY, Vector3(x, GRAVEL_Y, EDGE)))
		x += 4.0
	# Zatoczka, ktora autobus sam sobie rozjezdzil.
	for row in 3:
		for column in 2:
			gravel.append(Transform3D(Basis.IDENTITY, Vector3(8.6 + column * 4.0, GRAVEL_Y - 0.003 * (row + 1), EDGE + 0.55 * (row + 1))))
	B.many_models(road, "props/road_edge", gravel, false)
	var patches: Array[Transform3D] = []
	for i in 11:
		patches.append(Transform3D(Basis(Vector3.UP, PI if i % 2 else 0.0), Vector3(-108.0 + i * 21.0 + 5.0 * sin(i * 2.3), GRAVEL_Y, 0)))
	B.many_models(road, "props/road_patch", patches, false)


static func _build_ditch(road: Node3D, houses: Array[Array]) -> void:
	var gates: Array[float] = []
	var slabs: Array[Transform3D] = []
	for house in houses:
		# Tylko domy, ktore stoja frontem do rowu.
		if house[0].z > 0.0:
			gates.append(house[0].x)
			slabs.append(Transform3D(Basis.IDENTITY, Vector3(house[0].x, 0, DITCH_Z)))
	B.many_models(road, "props/culvert", slabs)
	var pieces: Array[Transform3D] = []
	for part in DITCHES:
		var x := part.x + 1.0
		while x < part.y:
			if not is_equal_approx(x, DITCH_GAP) and gates.all(func(gate: float) -> bool: return absf(gate - x) > 1.5):
				# Na zmiane w lustrze, zeby kaluze i kepki nie szly w rownym rzadku.
				var mirror := -1.0 if posmod(roundi(x), 4) == 1 else 1.0
				pieces.append(Transform3D(Basis.IDENTITY.scaled(Vector3(mirror, 1, 1)), Vector3(x, 0, DITCH_Z)))
			x += 2.0
	B.many_models(road, "props/ditch", pieces, false)


## Znaki stoja po prawej stronie jadacego, przodem do niego.
static func _build_signs(road: Node3D) -> void:
	for data: Array in [[Vector3(-64, 0, 5.6), -90.0, false], [Vector3(-64, 0, -5.6), 90.0, true], [Vector3(105, 0, -5.6), 90.0, false], [Vector3(105, 0, 5.8), -90.0, true]]:
		var board := B.model(road, "props/village_sign", data[0], data[1])
		if not data[2]:
			board.get_node("Strike").free()
		# Nazwa nie miga na tle tablicy, a przekreslenie zostaje na wierzchu.
		B.sign_text(board, "BŁOTNICA KAUCYJNA", Vector3(0, 1.95, 0.028), 0.33, Color.WHITE)
		for x: float in [-0.95, 0.95]:
			B.solid(board, Vector3(0.12, 2.4, 0.12), Vector3(x, 0, -0.05))
	var cow := B.model(road, "props/road_sign", Vector3(48, 0, -4.7), 84.0)
	var limit := B.model(road, "props/speed_sign", Vector3(-27.5, 0, 5.5), -96.0)
	B.sign_text(limit, "40", Vector3(0, 2.3, 0.03), 0.46, DARK)
	for post: Node3D in [cow, limit]:
		B.solid(post, Vector3(0.12, 2.6, 0.12), Vector3(0, 0, -0.04))


static func _build_column(road: Node3D) -> void:
	var column := B.model(road, "props/ad_column", COLUMN)
	var shape := CylinderShape3D.new()
	shape.radius = 0.9
	shape.height = 2.6
	B.collider(column, shape, Vector3(0, 1.3, 0))
	for data in NOTICES:
		var side := B.group(column, "Side", Vector3.ZERO, data[0] * 45.0)
		var label := B.sign_text(side, data[4], Vector3(0, data[1], 0.74), data[2], data[3])
		label.line_spacing = -14.0
		# Z daleka i tak nikt tego nie przeczyta.
		label.visibility_range_end = 24.0


static func _crosses(roads: Array[float], x: float) -> bool:
	return roads.any(func(at: float) -> bool: return absf(at - x) < 1.5)
