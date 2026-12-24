extends RefCounted
## Siatka drog dla chodzacych postaci (tylko u gospodarza). Kratka co metr, wolna, gdy miesci sie w niej
## stojaca postac. Drzwi sklepu sa na to za waskie, wiec w srodku nikt gracza nie goni.

const Village := preload("res://scripts/village/village.gd")

## Wzdluz drogi (X) wies jest dluzsza niz w poprzek (Z).
const HALF_X := int(Village.Outskirts.EDGE_X) - 1
const HALF := int(Village.HALF_SIZE) - 1

var _grid := AStarGrid2D.new()


## `exclude` to kolizje postaci, ktore same chodza.
func build(space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> void:
	_grid.region = Rect2i(-HALF_X, -HALF, HALF_X * 2 + 1, HALF * 2 + 1)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	# Wolane drugi raz, gdy zdarzenie dnia cos postawi albo zabierze.
	_grid.fill_solid_region(_grid.region, false)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Item.LAYER_WORLD
	query.exclude = exclude
	for x in range(-HALF_X, HALF_X + 1):
		for z in range(-HALF, HALF + 1):
			query.transform.origin = Vector3(x, 0.95, z)
			if not space.intersect_shape(query, 1).is_empty():
				_grid.set_point_solid(Vector2i(x, z))


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var start := _free_near(from)
	var goal := _free_near(to)
	if _grid.is_point_solid(start) or _grid.is_point_solid(goal):
		return points
	for cell: Vector2i in _grid.get_id_path(start, goal, true):
		points.append(Vector3(cell.x, 0, cell.y))
	return points


func _free_near(point: Vector3) -> Vector2i:
	var center := Vector2i(clampi(roundi(point.x), -HALF_X, HALF_X), clampi(roundi(point.z), -HALF, HALF))
	var best := center
	var best_distance := INF
	for x in range(-2, 3):
		for z in range(-2, 3):
			var cell := center + Vector2i(x, z)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			var distance := Vector2(cell.x - point.x, cell.y - point.z).length()
			if distance < best_distance:
				best = cell
				best_distance = distance
	return best
