extends RefCounted
## Chodzenie postaci po siatce drog, liczone u gospodarza. Polozenie rozsyla Life.

const Nav := preload("res://scripts/npc/village_nav.gd")
## Gdy cel sie rusza, droge liczymy na nowo najwyzej tak czesto.
const REPATH_SECONDS := 0.4

## Kawalek drogi (x, z), ktorym zaraz przejedzie autobus. Ustawia go Bus u gospodarza.
static var danger := Rect2()
const DODGE_SPEED := 5.0

var nav: Nav
var position := Vector3.ZERO
var yaw := 0.0

var _path := PackedVector3Array()
var _goal := Vector3.INF
var _since_path := 0.0


func _init(new_nav: Nav, at: Vector3, facing := 0.0) -> void:
	nav = new_nav
	position = at
	yaw = facing


func go_to(goal: Vector3) -> void:
	if _goal != Vector3.INF and goal.distance_to(_goal) < 0.5:
		return
	if not _path.is_empty() and _since_path < REPATH_SECONDS:
		return
	_goal = goal
	_since_path = 0.0
	_path = nav.path(position, goal)
	# Pierwszy punkt to kratka, na ktorej postac juz stoi.
	if _path.size() > 1:
		_path.remove_at(0)


func stop() -> void:
	_path.clear()
	_goal = Vector3.INF


func is_moving() -> bool:
	return not _path.is_empty()


func step(delta: float, speed: float) -> void:
	_since_path += delta
	if danger.has_area() and _dodge(delta):
		return
	var left := speed * delta
	while left > 0.0 and not _path.is_empty():
		var to := _path[0] - position
		to.y = 0.0
		if to.length() <= left:
			left -= to.length()
			position = _path[0]
			_path.remove_at(0)
		else:
			yaw = lerp_angle(yaw, atan2(to.x, to.z), minf(delta * 10.0, 1.0))
			position += to.normalized() * left
			left = 0.0


## Prawda, gdy postac ustepuje autobusowi: schodzi na najblizszy skraj albo na nim czeka.
func _dodge(delta: float) -> bool:
	var here := Vector2(position.x, position.z)
	if danger.has_point(here):
		var out := danger.end.y if here.y > danger.get_center().y else danger.position.y
		position.z = move_toward(position.z, out + signf(out - danger.get_center().y) * 0.2, DODGE_SPEED * delta)
		return true
	return not _path.is_empty() and danger.has_point(here + Vector2(_path[0].x - here.x, _path[0].z - here.y).limit_length(0.8))


func face(point: Vector3) -> void:
	yaw = atan2(point.x - position.x, point.z - position.z)
