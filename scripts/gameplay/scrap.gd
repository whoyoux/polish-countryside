class_name Scrap
extends LifeModule
## Zlom po wsi i na posesjach. Ten z posesji to kradziez: gdy w domu swieci sie w oknach, wlasciciel
## pilnuje i zawsze przylapie, a po ciemku tylko czasem. Wlasciciel goni gracza; kto ucieknie,
## zatrzymuje lup, a zlapany oddaje go i placi mandat.

const B := preload("res://scripts/village/builder.gd")
const Data := preload("res://scripts/npc/npc_data.gd")

const NAMES := {
	&"pot": "stary garnek",
	&"pipe": "rurę",
	&"cable": "kabel",
	&"gutter": "rynnę",
	&"battery": "akumulator",
	&"radiator": "kaloryfer",
}
const LOOSE: Array[StringName] = [&"pot", &"pipe"]
const YARD: Array[StringName] = [&"pipe", &"cable", &"gutter", &"battery", &"radiator"]
const START_CHANCE := 0.6
const RESPAWN_SECONDS := 14.0
const NOTICE_CHANCE := 0.15
const LIGHT_SECONDS := Vector2(25, 60)
const OWNER_SPEED := 5.1
const CATCH_DISTANCE := 1.4
const GIVE_UP_DISTANCE := 20.0
const GIVE_UP_SECONDS := 22.0

## Rodzaj zlomu w kazdym miejscu albo &"".
var spots: Array[StringName] = []
## Dom -> czy swieci sie w oknach.
var lights: Array[bool] = []

var _nodes: Array[Node3D] = []
var _models := {}
var _lamps: Array[Node3D] = []
var _light_in: Array[float] = []
var _buyer: Node3D
var _respawn_in := RESPAWN_SECONDS
## Dom -> { walker, thief, kind, left }, tylko u gospodarza.
var _chases := {}
## Dom -> postac wlasciciela, u wszystkich.
var _owners := {}


func _ready() -> void:
	_buyer = life.in_village("scrap_buyer")[0]
	for node: Node in life.in_village("scrap_spot"):
		_nodes.append(node as Node3D)
		spots.append(&"")
	for node: Node in life.in_village("house_light"):
		_lamps.append(node as Node3D)
		lights.append(false)
		_light_in.append(randf_range(0.0, LIGHT_SECONDS.y))
	if life.is_authority():
		for i in spots.size():
			if randf() < START_CHANCE:
				_set_spot(i, _random_kind(i))


## Numer domu, do ktorego nalezy zlom, albo -1, gdy jest niczyj.
func house_of(index: int) -> int:
	return int(_nodes[index].get_meta("house"))


func house_node(house: int) -> Node3D:
	return _lamps[house]


func is_chasing(house: int) -> bool:
	return _chases.has(house)


func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in spots.size():
		if spots[i] != &"":
			found.append({ "type": "scrap", "index": i, "point": _nodes[i].global_position + Vector3.UP * 0.25, "reach": Life.REACH, "size": 0.45 })
	if life.local_zul().scrap_weight() > 0:
		found.append({ "type": "sell_scrap", "point": _buyer.global_position + Vector3.UP * 0.8, "reach": Life.TALK_REACH, "size": 0.8 })
	return found


func hint_for(target: Dictionary) -> String:
	if target.type == "sell_scrap":
		return tr("Sprzedaj złom za %s") % Catalog.format_money(life.local_zul().scrap_value())
	var kind := spots[target.index]
	var what := "%s (%d kg)" % [tr(NAMES[kind]), Catalog.SCRAP[kind]["kg"]]
	if house_of(target.index) < 0:
		return tr("Podnieś %s") % what
	return (tr("Ukradnij %s. Właściciel patrzy!") if lights[house_of(target.index)] else tr("Ukradnij %s")) % what


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "i": int(target.get("index", -1)) })


# --- Gospodarz ----------------------------------------------------------------

func host_tick(delta: float) -> void:
	for house in lights.size():
		_light_in[house] -= delta
		if _light_in[house] <= 0.0:
			_light_in[house] = randf_range(LIGHT_SECONDS.x, LIGHT_SECONDS.y)
			life.broadcast({ "a": "light", "h": house, "on": randf() < 0.45 })
	_respawn_in -= delta
	if _respawn_in <= 0.0:
		_respawn_in = RESPAWN_SECONDS
		_respawn()
	for house: int in _chases.keys():
		_tick_chase(house, delta)


func _respawn() -> void:
	var free: Array[int] = []
	for i in spots.size():
		if spots[i] == &"" and not life.player_within(_nodes[i].global_position, Life.RESPAWN_DISTANCE):
			free.append(i)
	if not free.is_empty():
		var index: int = free.pick_random()
		life.broadcast({ "a": "scrap_spot", "i": index, "k": _random_kind(index) })


func _random_kind(index: int) -> StringName:
	return YARD.pick_random() if house_of(index) >= 0 or _nodes[index].has_meta("rich") else LOOSE.pick_random()


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"scrap":
			var index := int(message.get("i", -1))
			if index < 0 or index >= spots.size() or spots[index] == &"" or not zul.can_act() or not life.near(player, _nodes[index]):
				return true
			var kind := spots[index]
			if not zul.add_scrap(kind, house_of(index) >= 0):
				life.tell(peer, { "a": "note", "t": "Więcej nie uniesiesz. Zanieś to do skupu przy stodole." })
				return true
			life.broadcast({ "a": "scrap_spot", "i": index, "k": &"" })
			var house := house_of(index)
			if house >= 0:
				life.residents.saw_crime(peer)
			if house >= 0 and life.heist.covers(house, peer):
				life.tell(peer, { "a": "note", "t": "Właściciel zagadany. Bierz i znikaj!" })
			elif house >= 0 and not _chases.has(house) and (lights[house] or randf() < NOTICE_CHANCE):
				start_chase(house, peer, kind)
			elif house >= 0:
				life.tell(peer, { "a": "note", "t": "Kradzione. Lepiej nie pokazuj tego dzielnicowemu." })
		"sell_scrap":
			if zul.can_act() and life.near(player, _buyer) and zul.sell_scrap() > 0:
				life.tell(peer, { "a": "note", "t": "Złom sprzedany. Nikt nie pyta skąd." })
		_:
			return false
	return true


func start_chase(house: int, thief: int, kind: StringName) -> void:
	# Wlasciciel wychodzi drzwiami, wiec zlodziej za domem ma chwile przewagi.
	var door := _lamps[house].global_transform * Vector3(0, 0, 5)
	_chases[house] = { "walker": Walker.new(life.nav, door), "thief": thief, "kind": kind, "left": GIVE_UP_SECONDS }
	life.broadcast({ "a": "owner", "h": house, "p": door })
	_owner_says(thief, "caught")


func _tick_chase(house: int, delta: float) -> void:
	var chase: Dictionary = _chases[house]
	var walker: Walker = chase.walker
	var player := life.world.player_of(chase.thief)
	var zul := life.zul_of(chase.thief)
	chase.left -= delta
	if player == null or zul == null or chase.left <= 0.0 or walker.position.distance_to(player.global_position) > GIVE_UP_DISTANCE:
		if zul != null:
			_owner_says(chase.thief, "lost")
		_end_chase(house)
		return
	walker.go_to(player.global_position)
	walker.step(delta, OWNER_SPEED)
	if walker.position.distance_to(player.global_position) < CATCH_DISTANCE:
		zul.remove_scrap(chase.kind)
		life.send_zul(chase.thief)
		life.charge_fine(chase.thief)
		_owner_says(chase.thief, "fined")
		_end_chase(house)


func _end_chase(house: int) -> void:
	_chases.erase(house)
	life.broadcast({ "a": "owner_gone", "h": house })


func _owner_says(peer: int, topic: String) -> void:
	life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"owner"]["name"], "t": Data.PEOPLE[&"owner"]["lines"][topic].pick_random() })


func movers() -> Dictionary:
	var found := {}
	for house: int in _chases:
		found["owner%d" % house] = [_chases[house].walker.position, _chases[house].walker.yaw]
	return found


# --- U wszystkich -------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = [{ "a": "scrap_all", "s": Array(spots), "l": Array(lights) }]
	for house: int in _chases:
		messages.append({ "a": "owner", "h": house, "p": _chases[house].walker.position })
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"scrap_all":
			for i in mini(spots.size(), message.s.size()):
				_set_spot(i, message.s[i])
			for house in mini(lights.size(), message.l.size()):
				_set_light(house, message.l[house])
		"scrap_spot":
			_set_spot(int(message.i), message.k)
		"light":
			_set_light(int(message.h), bool(message.on))
		"owner":
			var house := int(message.h)
			if not _owners.has(house):
				var npc := Npc.create(&"owner")
				npc.position = message.p
				_owners[house] = npc
				add_child(npc)
		"owner_gone":
			if _owners.has(int(message.h)):
				(_owners[int(message.h)] as Node).queue_free()
				_owners.erase(int(message.h))


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key.begins_with("owner"):
		var npc: Npc = _owners.get(int(key.trim_prefix("owner")))
		if npc != null:
			npc.move_to(pos, yaw)


func _set_light(house: int, on: bool) -> void:
	lights[house] = on
	_lamps[house].visible = on


func _set_spot(index: int, kind: StringName) -> void:
	if spots[index] == kind:
		return
	spots[index] = kind
	if _models.has(index):
		(_models[index] as Node).queue_free()
		_models.erase(index)
	if kind != &"":
		var model := make_model(kind)
		model.rotation.y = index * 1.3
		_models[index] = model
		add_child(model)
		model.global_position = _nodes[index].global_position


static func make_model(kind: StringName) -> Node3D:
	var root := Node3D.new()
	var rust := Color("8a4b2c")
	var steel := Color("8d959a")
	match kind:
		&"pot":
			B.cylinder(root, 0.2, 0.24, Vector3.ZERO, steel, false)
			B.box(root, Vector3(0.56, 0.04, 0.06), Vector3(0, 0.17, 0), Color("3a3a3c"), false)
		&"pipe":
			B.box(root, Vector3(1.2, 0.1, 0.1), Vector3.ZERO, rust, false)
			B.box(root, Vector3(0.1, 0.1, 0.4), Vector3(0.55, 0, 0.2), rust, false)
		&"cable":
			for i in 3:
				B.cylinder(root, 0.26 - i * 0.03, 0.06, Vector3(0, i * 0.06, 0), Color("c4662f") if i % 2 == 0 else Color("2b2b2b"), false)
		&"gutter":
			B.box(root, Vector3(1.7, 0.12, 0.18), Vector3.ZERO, Color("b9c0c4"), false)
			B.box(root, Vector3(0.12, 0.5, 0.18), Vector3(0.8, 0, 0), Color("b9c0c4"), false)
		&"battery":
			B.box(root, Vector3(0.42, 0.3, 0.26), Vector3.ZERO, Color("23262b"), false)
			for x: float in [-0.13, 0.13]:
				B.cylinder(root, 0.035, 0.36, Vector3(x, 0, 0), Color("c8432b") if x < 0.0 else steel, false)
		&"radiator":
			for i in 7:
				B.box(root, Vector3(0.1, 0.6, 0.18), Vector3(-0.39 + i * 0.13, 0, 0), Color("e6e2d6"), false)
			B.box(root, Vector3(0.95, 0.06, 0.08), Vector3(0, 0.08, 0), Color("cfcabb"), false)
	return root
