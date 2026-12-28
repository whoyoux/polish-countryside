extends RefCounted
## Miejsca dobudowane do wsi: melina ekipy i dwa nowe konce drogi (places_west.gd i places_east.gd).
## Buduje je village.gd jednym wywolaniem build(), a logika jest w modulach z scripts/gameplay. Grupy:
##   den           srodek meliny, przodem (+Z) do wejscia
##   pickle_spot   sloiki z ogorkami na dzialkach
##   hall_door     przed wejsciem na sale w remizie, plate_spot: talerze, guest_spot: goscie weselni
##   fan_spot      kibice na trybunie, score_board: wynik meczu
##   pgr_gate      przed brama PGR
## can_spot z meta "event" zapelnia wydarzenie, a scrap_spot z meta "rich" ma lepszy zlom.

const B := preload("res://scripts/village/builder.gd")
const West := preload("res://scripts/village/places_west.gd")
const East := preload("res://scripts/village/places_east.gd")
const Nature := preload("res://scripts/village/nature.gd")

## Do tylu metrow od srodka chodzi sie wzdluz drogi. W poprzek dalej obowiazuje Village.HALF_SIZE.
const EDGE_X := 124.0
## Stara czesc wsi konczy sie na tym X.
const OLD_EDGE := 63.0
const OLD_GROUND := 77.0
const HALF_Z := 63.0
const SEED := 1991

const DEN := Vector3(-20, 0, 55)
## Tu nie rosna drzewa: srodek (x, z) i promien.
const KEEP_CLEAR: Array[Vector3] = [Vector3(-20, 55, 6.5)]
## Droga do PGR zaczyna sie jeszcze w starej czesci wsi.
const PGR_ROAD := Rect2(60, 3, 8, 36)


static func build(village: Node3D) -> void:
	_build_den(village)
	_build_ground(village)
	West.build(village, load("res://scripts/village/outskirts.gd"))
	East.build(village, load("res://scripts/village/outskirts.gd"))
	_build_trees(village)


## Czy village.gd moze tu posadzic drzewo albo trawe. Nowe konce wsi sadza wlasne.
static func is_clear(spot: Vector2) -> bool:
	return absf(spot.x) < OLD_EDGE and not PGR_ROAD.has_point(spot) and KEEP_CLEAR.all(func(place: Vector3) -> bool: return spot.distance_to(Vector2(place.x, place.y)) > place.z)


static func marker(parent: Node3D, name: String, pos: Vector3, group: String) -> Marker3D:
	var node := Marker3D.new()
	node.name = name
	node.position = pos
	node.add_to_group(group)
	parent.add_child(node, true)
	return node


static func _build_ground(village: Node3D) -> void:
	var ground := B.group(village, "OutskirtsGround", Vector3.ZERO)
	var width := EDGE_X + 16.0 - OLD_GROUND
	for side: float in [-1.0, 1.0]:
		var x := side * (OLD_GROUND + width / 2.0)
		B.box(ground, Vector3(width, 1, OLD_GROUND * 2.0), Vector3(x, -1, 0), Color("6f8f45"))
		B.box(ground, Vector3(width, 0.02, 6), Vector3(x, 0, 0), Color("55565a"), false)


static func _grows_here(spot: Vector2) -> bool:
	if absf(spot.y) < 6.5 or absf(spot.x - East.RAIL_X) < 4.5 or East.PLATFORM.grow(3.0).has_point(spot):
		return false
	for place: Rect2 in [West.ALLOTMENTS, West.DUMP.grow(-5.0), East.PITCH.grow(7.0), East.PGR.grow(1.5)]:
		if place.grow(1.5).has_point(spot):
			return false
	# Droga na wysypisko, droga do PGR, remiza i dworzec.
	return not (absf(spot.x + 91.0) < 3.5 and spot.y > 0.0 and spot.y < 45.0) and not (absf(spot.x - 63.0) < 4.5 and spot.y > 0.0 and spot.y < 42.0) \
		and spot.distance_to(Vector2(80, -12.5)) > 12.0 and spot.distance_to(Vector2(103, -23)) > 8.0 and spot.distance_to(Vector2(-85, -8)) > 4.0


## Las dookola i gesty zagajnik przy wysypisku. Tu tylko miejsca i kolizje, a rysuje je wies razem ze swoimi.
static func _build_trees(village: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var trees := B.group(village, "OutskirtsTrees", Vector3.ZERO)
	var taken: Array[Vector2] = []
	var shape := CylinderShape3D.new()
	shape.radius = 0.25
	shape.height = 4.0
	for i in 2600:
		var spot := Vector2(rng.randf_range(OLD_EDGE, EDGE_X + 15.0) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-OLD_GROUND + 1.0, OLD_GROUND - 1.0))
		var forest := absf(spot.x) > EDGE_X + 1.0 or absf(spot.y) > HALF_Z + 1.0
		var grove := spot.x < -66.0 and spot.y > 20.0
		if not (forest or i % (3 if grove else 16) == 0) or not _grows_here(spot) or taken.any(func(other: Vector2) -> bool: return other.distance_to(spot) < 2.4):
			continue
		taken.append(spot)
		var size := rng.randf_range(0.8, 1.4)
		var turn := rng.randf() * TAU
		village.planted_trees.append({ "at": spot, "size": size, "turn": turn, "conifer": rng.randf() < 0.65 })
		B.collider(trees, shape, Vector3(spot.x, 2.0, spot.y))


## Laka na nowych koncach wsi. `loot` to kratki z Nature.loot_cells().
static func build_meadow(village: Node3D, loot: Dictionary) -> void:
	for side: float in [-1.0, 1.0]:
		var west := OLD_EDGE if side > 0.0 else -EDGE_X
		Nature.build_meadow(village, Rect2(west, -HALF_Z, EDGE_X - OLD_EDGE, HALF_Z * 2.0), 380, loot, _grows_here)


## Szalas z palet, blachy i plandeki. Meble dostawia Den, gdy ekipa je kupi.
static func _build_den(village: Node3D) -> void:
	var den := B.group(village, "Den", DEN, 180.0)
	marker(den, "Center", Vector3.ZERO, "den")
	village._evening_light(B.model(den, "buildings/den", Vector3.ZERO))
	B.solid(den, Vector3(6.2, 2.2, 0.15), Vector3(0, 0, -2.25))
	for side: float in [-1.0, 1.0]:
		B.solid(den, Vector3(0.15, 2.2, 4.6), Vector3(side * 3.05, 0, 0))
		B.solid(den, Vector3(0.14, 2.6, 0.14), Vector3(side * 2.95, 0, 2.25))
	B.sign_text(den, "MELINA", Vector3(0, 2.6, 2.54), 0.34, Color("ece7da"))
	B.sign_text(den, "WSTĘP TYLKO DLA PREZESÓW", Vector3(0, 2.38, 2.54), 0.11, Color("ece7da"))
	# Pienki wokol ogniska przed wejsciem.
	var stools: Array[Transform3D] = []
	for i in 3:
		var angle := -0.9 + i * 0.9
		var at := Vector3(sin(angle) * 1.9 - 1.2, 0, 4.4 + cos(angle) * 0.6)
		stools.append(Transform3D(Basis(Vector3.UP, i * 2.0), at))
		var shape := CylinderShape3D.new()
		shape.radius = 0.24
		shape.height = 0.42
		B.collider(den, shape, at + Vector3.UP * 0.21)
	B.many_models(den, "props/log_stool", stools)
	village._evening_light(B.model(den, "props/campfire", Vector3(-1.2, 0, 3.6)))
	village.daylight.add_evening_light(den, Vector3(-1.2, 0.8, 3.6), Color("ff8f3f"), 1.6, 7.0, 1.2)
	village.daylight.add_evening_light(den, Vector3(0, 2.0, 1.6), Color("ffc27a"), 1.0, 5.0, 0.0)
