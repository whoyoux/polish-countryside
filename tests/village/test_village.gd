extends SceneTree
## Sprawdza, że ze startu da się dojść do każdej puszki, śmietnika i do sklepu.
## godot --headless --path . --script res://tests/village/test_village.gd

const QuestData := preload("res://scripts/quests/quest_data.gd")
const QuestProps := preload("res://scripts/quests/quest_props.gd")

const Village := preload("res://scripts/village/village.gd")
## Metr za oknem z kaloryferem (Heist.WINDOW). Samego Heist nie da sie tu wczytac, bo potrzebuje sieci.
const BEHIND_WINDOW := Vector3(0, 0, -5.3)
const Yards := preload("res://scripts/village/yards.gd")

const CELL := 0.5
const REACH := 1.2

var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var village: Node3D = load("res://scenes/village/village.tscn").instantiate()
	root.add_child(village)
	# Rekwizyty do fuch tez maja kolizje, wiec nie moga niczego zastawic.
	village.add_child(QuestProps.new())
	await physics_frame
	await physics_frame

	var spawns := get_nodes_in_group("player_spawn")
	_check(spawns.size() == 8, "8 spawns")
	_check(get_nodes_in_group("can_spot").size() >= 40, "at least 40 can spots")
	_check(get_nodes_in_group("shop_counter").size() == 1, "one shop counter")

	var reached := _flood(village.get_world_3d().direct_space_state, spawns[0].global_position)
	_check(reached.size() > 20000, "most of the village is walkable (%d cells)" % reached.size())
	for cell: Vector2i in reached:
		if absi(cell.x) * CELL > Village.Outskirts.EDGE_X or absi(cell.y) * CELL > 63.0:
			_check(false, "player can leave the village at %s" % cell)
			break
	for group: String in ["player_spawn", "can_spot", "trash_bin", "shop_counter", "scrap_spot", "scrap_buyer", "cart_shop", "station_desk", "station_exit", "den", "pickle_spot", "hall_door", "plate_spot", "pgr_gate"]:
		for node: Node3D in get_nodes_in_group(group):
			_check(_is_near(reached, node.global_position), "%s %s is reachable" % [group, node.name])
	var cell: Node3D = get_nodes_in_group("station_cell")[0]
	_check(not _is_near(reached, cell.global_position), "the cell is locked")
	# Do pani Magdy podchodzi się przez ladę, więc wystarczy zasięg rozmowy.
	for npc: Node3D in get_nodes_in_group("npc"):
		_check(_is_near(reached, npc.global_position, 2.2), "npc %s is reachable" % npc.name)
	# Miejsca z fuch: pieniek, plakaty na scianach i kryjowki kury.
	_check(_is_near(reached, QuestData.WOOD_BLOCK), "chopping block is reachable")
	for poster: Array in QuestData.POSTERS:
		_check(_is_near(reached, poster[0], 1.5), "poster spot %s is reachable" % poster[2])
	for place: Array in QuestData.HEN_PLACES:
		_check(_is_near(reached, place[0], CELL), "hen place %s is reachable" % place[1])
	# W kazde krzaki da sie wejsc, a puszka w nich nie ginie.
	for bush: Vector2 in Village.BUSHES:
		_check(_is_near(reached, Vector3(bush.x, 0, bush.y), CELL), "bush at %s can be entered" % bush)
		for spot: Node3D in get_nodes_in_group("can_spot") + get_nodes_in_group("scrap_spot") + get_nodes_in_group("trash_bin"):
			var away := Vector2(spot.global_position.x, spot.global_position.z).distance_to(bush)
			_check(away > 2.2, "bush at %s does not hide %s (%.1f m)" % [bush, spot.name, away])
	for i in Village.HOUSES.size():
		var window := (village.get_node("House%d" % (i + 1)) as Node3D).global_transform * BEHIND_WINDOW
		_check(_is_near(reached, window, CELL), "back window of house %d is reachable" % (i + 1))
	_check_yards(village)
	print("village: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


## Rzeczy na podwórkach nie wchodzą w nic innego, a sąsiedzi mają różne podwórka.
func _check_yards(village: Node3D) -> void:
	_check(Yards.YARDS.size() == Village.HOUSES.size(), "every house has a yard")
	var space := village.get_world_3d().direct_space_state
	for i in Yards.YARDS.size():
		var yard := village.get_node("House%d/Yard" % (i + 1)) as Node3D
		for k in yard.get_child_count():
			var thing := yard.get_child(k) as Node3D
			var own: Array[RID] = []
			for body: CollisionObject3D in thing.find_children("*", "CollisionObject3D", true, false):
				own.append(body.get_rid())
			for part: Array in Yards.SOLIDS[Yards.YARDS[i][k][0]]:
				var query := PhysicsShapeQueryParameters3D.new()
				var box := BoxShape3D.new()
				box.size = (part[0] as Vector3) - Vector3(0.05, 0.1, 0.05)
				query.shape = box
				query.exclude = own
				query.transform = thing.global_transform * Transform3D(Basis.IDENTITY, (part[1] as Vector3) + Vector3.UP * ((part[0] as Vector3).y / 2.0 + 0.05))
				var hits := space.intersect_shape(query, 1)
				_check(hits.is_empty(), "yard %d: %s stands in %s" % [i + 1, Yards.YARDS[i][k][0], hits[0].collider.get_parent().name if not hits.is_empty() else ""])
	for i in Village.HOUSES.size():
		for j in i:
			if (Village.HOUSES[i][0] as Vector3).distance_to(Village.HOUSES[j][0]) < 30.0:
				_check(_things_in(i) != _things_in(j), "yards %d and %d are different" % [i + 1, j + 1])


func _things_in(index: int) -> Array:
	var names: Array = Yards.YARDS[index].map(func(item: Array) -> String: return item[0])
	names.sort()
	return names


## Rozlewa się po siatce wszędzie tam, gdzie mieści się stojący gracz.
func _flood(space: PhysicsDirectSpaceState3D, start: Vector3) -> Dictionary:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	var first := _cell(start)
	var reached := {first: true}
	var seen := {first: true}
	var queue: Array[Vector2i] = [first]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if seen.has(next) or absi(next.x) > 280 or absi(next.y) > 160:
				continue
			seen[next] = true
			query.transform.origin = Vector3(next.x * CELL, 0.95, next.y * CELL)
			if space.intersect_shape(query, 1).is_empty():
				reached[next] = true
				queue.append(next)
	return reached


func _cell(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / CELL), roundi(pos.z / CELL))


func _is_near(reached: Dictionary, pos: Vector3, reach := REACH) -> bool:
	for cell: Vector2i in reached:
		if Vector2(cell.x * CELL - pos.x, cell.y * CELL - pos.z).length() < reach:
			return true
	return false
