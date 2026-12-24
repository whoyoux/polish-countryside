class_name PropertyGuard
extends LifeModule
## Ktos, kto chodzi po swoim terenie i wyrzuca intruzow: dzialkowiec i stroz w PGR. Nowy straznik ustawia
## w _setup() trase i zmysly, w _is_suspect() mowi, kto mu przeszkadza, a w _punish(), co robi zlapanemu.
## Liczy wszystko gospodarz, a goscie dostaja tylko polozenie i kwestie.

const Data := preload("res://scripts/npc/npc_data.gd")

const WALK_SPEED := 1.6
const EYE := Vector3(0, 1.55, 0)
const CATCH_DISTANCE := 1.4
const PAUSE_SECONDS := 3.0
## Zlapany ma chwile, zeby odejsc spod bramy.
const CALM_SECONDS := 12.0

var id: StringName
var area := Rect2()
var route: Array[Vector3] = []
## Tu laduje wyrzucony.
var gate := Vector3.ZERO
var sight := 14.0
var view_angle := deg_to_rad(70.0)
var chase_speed := 5.0
var chase_seconds := 18.0
## Tyle jeszcze goni kogos, kogo juz nie widzi.
var memory := 2.5
## Kogo teraz goni, albo 0. Tylko u gospodarza.
var prey := 0
## Dla testow: stoi i tylko patrzy.
var frozen := false

var _npc: Npc
var _walker: Walker
var _stop := 0
var _pause := 0.0
var _left := 0.0
var _unseen := 0.0
var _calm := {}


func _ready() -> void:
	_setup()
	_npc = Npc.create(id)
	_npc.position = route[0]
	add_child(_npc)


func _setup() -> void:
	pass


func _is_suspect(_player: Player, _zul: ZulState) -> bool:
	return false


## Kara za zlapanie. Potem straznik wyrzuca za brame.
func _punish(_peer: int, _zul: ZulState) -> void:
	pass


func contains(point: Vector3, margin := 0.0) -> bool:
	return area.grow(margin).has_point(Vector2(point.x, point.z))


func sees(player: Player) -> bool:
	var eye := player.global_position + Vector3.UP * player.head.position.y
	var to := player.global_position - _walker.position
	to.y = 0.0
	if to.length() > sight or (to.length() > 0.1 and Vector3.BACK.rotated(Vector3.UP, _walker.yaw).angle_to(to) > view_angle):
		return false
	var ray := PhysicsRayQueryParameters3D.create(_walker.position + EYE, eye, Item.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func host_tick(delta: float) -> void:
	if _walker == null:
		_walker = Walker.new(life.nav, route[0])
	for peer: int in _calm.keys():
		_calm[peer] -= delta
		if _calm[peer] <= 0.0:
			_calm.erase(peer)
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		# Podejrzenie liczy sie zawsze, bo dzialkowiec porownuje kieszenie z poprzednim krokiem.
		if zul != null and _is_suspect(player, zul) and prey == 0 and zul.can_act() and not _calm.has(player.peer_id) and sees(player):
			_start(player.peer_id)
	if prey != 0:
		_chase(delta)
	elif not frozen:
		_patrol(delta)


func _patrol(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		# Rozglada sie na boki.
		_walker.yaw += sin(_pause / PAUSE_SECONDS * TAU) * delta * 1.6
		return
	_walker.go_to(route[_stop])
	_walker.step(delta, WALK_SPEED)
	if not _walker.is_moving():
		_stop = (_stop + 1) % route.size()
		_pause = PAUSE_SECONDS


func _start(peer: int) -> void:
	prey = peer
	_left = chase_seconds
	_unseen = 0.0
	says(peer, "greet")


func _chase(delta: float) -> void:
	var player := life.world.player_of(prey)
	var zul := life.zul_of(prey)
	_left -= delta
	if player == null or zul == null or not zul.can_act():
		prey = 0
		return
	_unseen = 0.0 if sees(player) else _unseen + delta
	if _left <= 0.0 or _unseen > memory or not contains(player.global_position, 6.0):
		says(prey, "lost")
		_calm[prey] = 3.0
		prey = 0
		return
	_walker.go_to(player.global_position)
	_walker.step(delta, chase_speed)
	if _walker.position.distance_to(player.global_position) < CATCH_DISTANCE:
		var caught := prey
		prey = 0
		_calm[caught] = CALM_SECONDS
		_punish(caught, zul)
		life.send_zul(caught)
		life.tell(caught, { "a": "move", "p": gate })
		says(caught, "caught")


func says(peer: int, topic: String) -> void:
	life.tell(peer, { "a": "line", "w": _npc.display_name, "t": Data.PEOPLE[id]["lines"][topic].pick_random() })


func movers() -> Dictionary:
	return { String(id): [_walker.position, _walker.yaw] } if _walker != null else {}


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == String(id):
		_npc.move_to(pos, yaw)
