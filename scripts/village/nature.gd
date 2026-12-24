extends RefCounted
## Zielen we wsi i dookola: drzewa, krzaki, laka, staw i pole. Miejsca drzew wybieraja village.gd i outskirts.gd,
## a tutaj z numeru drzewa i okolicy wychodzi gatunek.
##
## Wszystko, czym moze ruszac wiatr (korony, trawa, klosy, trzciny), to w modelach czesc "Leaves" z osobnym
## materialem, a jej MultiMeshInstance3D jest w grupie "leaves".

const B := preload("res://scripts/village/builder.gd")

const SEED := 1764
const WILLOWS := 22.0
const ORCHARD := 17.0
## Laka jest rysowana kwadratami o tym boku, a dalsze kwadraty znikaja we mgle.
const MEADOW_CELL := 32.0
const MEADOW_RANGE := 52.0
## Cien rzucaja tylko drzewa, pod ktore da sie podejsc. Reszta lasu to tlo.
const SHADED := Rect2(-128, -67, 256, 134)
## Drzewa jest dziesiec rodzajow, a kazdy w mapie cieni to kilka wywolan rysowania. Dlatego cienie rzucaja
## za nie trzy proste bryly schowane w srodku: model i jego wzrost wzgledem drzewa.
const SHADES := {
	"spruce": ["nature/shade_spruce", 1.0], "pine": ["nature/shade_pine", 1.0], "birch": ["nature/shade_round", 1.0],
	"willow": ["nature/shade_round", 0.75], "apple": ["nature/shade_round", 0.68],
}
## Co rosnie na lace i ile razy czesciej niz reszta.
const MEADOW: Array[String] = ["grass_a", "grass_a", "grass_a", "grass_a", "grass_a", "grass_b", "flowers_a", "flowers_b"]
## Kladka nad stawem: kat brzegu widziany ze srodka stawu.
const FOOTBRIDGE_ANGLE := 0.55
const SCARECROW := Vector3(26.5, 0, 33.0)


## Wszystkie drzewa naraz, zeby kazdy rodzaj narysowac tylko raz. Kazde to { at: Vector2, size, turn, conifer }.
## Nad `pond` (x, z) rosna wierzby, a przy domach z `homes` jablonie.
static func plant_trees(parent: Node3D, trees: Array[Dictionary], pond: Vector2, homes: Array[Vector2]) -> void:
	var kinds := {}
	var shades := {}
	for i in trees.size():
		var tree := trees[i]
		var at: Vector2 = tree.at
		var kind := "spruce" if i % 5 < 3 else "pine"
		if at.distance_to(pond) < WILLOWS:
			kind = "willow"
		elif not tree.conifer:
			kind = "apple" if homes.any(func(home: Vector2) -> bool: return home.distance_to(at) < ORCHARD) else "birch"
		var place := Transform3D(Basis(Vector3.UP, tree.turn).scaled(Vector3.ONE * tree.size), Vector3(at.x, 0, at.y))
		var path := "nature/%s_%s" % [kind, "a" if i % 2 else "b"]
		var places: Array[Transform3D] = kinds.get_or_add(path, [] as Array[Transform3D])
		places.append(place)
		if SHADED.has_point(at):
			var casts: Array[Transform3D] = shades.get_or_add(SHADES[kind][0], [] as Array[Transform3D])
			casts.append(place.scaled_local(Vector3(1, SHADES[kind][1], 1)))
	for path: String in kinds:
		B.many_models(parent, path, kinds[path], false)
	for path: String in shades:
		for node in B.many_models(parent, path, shades[path]):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


static func build_pond(village: Node3D, pos: Vector3, radius: float, loot: Dictionary) -> void:
	var pond := B.group(village, "Pond", pos)
	# Staw jest płytki, da się przez niego przejść.
	var water := B.model(pond, "nature/pond", Vector3(0, 0.02, 0)).get_node("Water") as MeshInstance3D
	var shine := water.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	shine.roughness = 0.22
	water.material_override = shine
	var bridge := B.model(pond, "props/footbridge", Vector3.ZERO)
	bridge.position = _on_shore(FOOTBRIDGE_ANGLE, radius + 0.4)
	bridge.rotation.y = -FOOTBRIDGE_ANGLE - PI / 2.0
	B.solid(bridge, Vector3(1.4, 0.31, 4.9), Vector3(0, 0, 2.6))
	var ramp := BoxShape3D.new()
	ramp.size = Vector3(1.3, 0.05, 1.1)
	B.collider(bridge, ramp, Vector3(0, 0.13, -0.28))
	(bridge.get_child(-1) as Node3D).rotation_degrees.x = -18.0
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var reeds: Array[Transform3D] = []
	for i in 46:
		var angle := i * TAU / 46.0 + rng.randf_range(-0.05, 0.05)
		# Trzciny rosna plamami i nie zaslaniaja puszek ani kladki.
		var at := _on_shore(angle, radius + rng.randf_range(-1.5, 0.2))
		if sin(angle * 5.0 + 1.0) > -0.35 and absf(angle_difference(angle, FOOTBRIDGE_ANGLE)) > 0.35 and not loot.has(_cell(pos.x + at.x, pos.z + at.z)):
			reeds.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.15)), at))
	B.many_models(pond, "nature/reeds", reeds)
	var lilies: Array[Transform3D] = []
	for i in 9:
		lilies.append(Transform3D(Basis(Vector3.UP, i * 1.9), _on_shore(2.6 + i * 0.42, rng.randf_range(4.0, 9.5)) + Vector3.UP * 0.06))
	B.many_models(pond, "nature/lily", lilies, false)


static func _on_shore(angle: float, far: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle)) * far


static func build_bushes(parent: Node3D, spots: Array[Vector2]) -> void:
	var kinds: Array[Array] = [[] as Array[Transform3D], [] as Array[Transform3D]]
	for i in spots.size():
		# Pierścień z pustym środkiem: kucający ma oczy tuż nad liśćmi, więc widzi, kto idzie.
		# Kąty zależą od numeru kępy, żeby każda była inna.
		for k in 7:
			var angle := k * TAU / 7.0 + i
			var at := Vector3(spots[i].x + cos(angle) * 1.15, 0, spots[i].y + sin(angle) * 0.95)
			var size := 1.0 + fposmod(i * 0.37 + k * 0.61, 1.0) * 0.2
			kinds[i % 2].append(Transform3D(Basis(Vector3.UP, i * 1.7 + k * 2.1).scaled(Vector3.ONE * size), at))
	B.many_models(parent, "nature/bush_a", kinds[0])
	B.many_models(parent, "nature/bush_b", kinds[1])


## Trawa, polne kwiaty i kamienie. Same ozdoby bez kolizji, wiec omijaja to, czego sie szuka i po czym sie chodzi.
## `is_free` mowi, czy w punkcie (x, z) jest zwykla laka.
static func build_meadow(village: Node3D, area: Rect2, count: int, loot: Dictionary, is_free: Callable) -> void:
	var meadow := B.group(village, "Meadow", Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + int(area.position.x)
	var cells := {}
	var stones: Array[Array] = [[] as Array[Transform3D], [] as Array[Transform3D]]
	for i in count:
		# Kepki po kilka, bo rowno rozsypana trawa wyglada jak wysypka.
		var center := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var kind := MEADOW[rng.randi() % MEADOW.size()]
		var stony := rng.randf() < 0.07
		for k in rng.randi_range(4, 9):
			var at := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.7)
			var turn := rng.randf() * TAU
			var size := rng.randf_range(0.8, 1.35)
			if loot.has(_cell(at.x, at.y)) or not is_free.call(at):
				continue
			var cell := "%s/%d/%d" % [kind, floori(at.x / MEADOW_CELL), floori(at.y / MEADOW_CELL)]
			var places: Array[Transform3D] = cells.get_or_add(cell, [] as Array[Transform3D])
			places.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(at.x, 0, at.y)))
			if k == 0 and stony:
				stones[i % 2].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size * 0.8), Vector3(at.x, 0, at.y)))
	for cell: String in cells:
		for node in B.many_models(meadow, "nature/" + cell.get_slice("/", 0), cells[cell], false):
			node.visibility_range_end = MEADOW_RANGE
	B.many_models(meadow, "nature/stone_a", stones[0])
	B.many_models(meadow, "nature/stone_b", stones[1])


## Metrowe kratki, w ktorych cos lezy albo moze sie pojawic, razem z sasiednimi. Tam nic nie rosnie.
static func loot_cells(village: Node3D) -> Dictionary:
	var cells := {}
	for group: String in ["can_spot", "scrap_spot", "pickle_spot", "trash_bin"]:
		for node: Node3D in village.get_tree().get_nodes_in_group(group):
			if village.is_ancestor_of(node):
				for x in range(-1, 2):
					for z in range(-1, 2):
						cells[_cell(node.global_position.x + x, node.global_position.z + z)] = true
	return cells


static func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(roundi(x), roundi(z))
