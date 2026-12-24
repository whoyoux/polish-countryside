class_name Wedding
extends LifeModule
## Impreza w remizie: w srode stypa, w sobote wesele. Kto wejdzie na krzywy ryj, moze zbierac talerze ze stolow,
## ale im dluzej siedzi i im wiecej bierze, tym bardziej wujek jest ciekaw, z ktorej jest strony. Na koncu wyrzuca.
## Po imprezie resztki leza do rana, a dookola jest pelno butelek.
## Wiadomosci: prosba "plate" (talerz "i"), stan "party" (czy trwa "on", talerze "s").

const Data := preload("res://scripts/npc/npc_data.gd")
const B := preload("res://scripts/village/builder.gd")
const East := preload("res://scripts/village/places_east.gd")

const FROM_HOUR := 16.0
const TO_HOUR := 20.0
const FUNERAL_DAY := 3
const WEDDING_DAY := 6
const FOOD: Array[StringName] = [&"sausage", &"roll", &"vodka_small"]
## Po tylu sekundach na sali wujek wie juz wszystko. Talerz kosztuje cwierc jego cierpliwosci.
const PATIENCE_SECONDS := 30.0
const PLATE_COST := 0.24

var on := false
var plates: Array[StringName] = []
## Gracz -> 0-1, jak bardzo jest podejrzany, a po wyrzuceniu 1 do konca imprezy. Tylko u gospodarza.
var suspicion := {}

var _nodes: Array[Node3D] = []
var _models: Array[Node3D] = []
var _guests: Array[Npc] = []
var _door: Node3D
var _hall := Rect2()
var _time := 0.0


func _ready() -> void:
	_door = life.in_village("hall_door")[0]
	_hall = Rect2(East.FIREHOUSE.x - East.HALL.x / 2.0, East.FIREHOUSE.z - East.HALL.y / 2.0, East.HALL.x, East.HALL.y)
	for node: Node3D in life.in_village("plate_spot"):
		var model := B.group(self, "Plate", Vector3.ZERO)
		B.cylinder(model, 0.18, 0.02, Vector3.ZERO, Color("f2efe6"), false)
		if FOOD[_nodes.size() % FOOD.size()] == &"vodka_small":
			B.cylinder(model, 0.05, 0.22, Vector3.UP * 0.02, Color("cfe3dc"), false)
			B.cylinder(model, 0.03, 0.05, Vector3.UP * 0.24, Color("b3282d"), false)
		else:
			B.cylinder(model, 0.1, 0.07, Vector3.UP * 0.02, Color("b5653a") if FOOD[_nodes.size() % FOOD.size()] == &"sausage" else Color("d9a860"), false)
		model.global_position = node.global_position
		model.visible = false
		_nodes.append(node)
		_models.append(model)
		plates.append(&"")


## Ktory to dzien tygodnia, od 1 do 7.
static func weekday(day: int) -> int:
	return (day - 1) % 7 + 1


func is_party_time() -> bool:
	return weekday(life.day) in [FUNERAL_DAY, WEDDING_DAY] and life.day_cycle.hour() >= FROM_HOUR and life.day_cycle.hour() < TO_HOUR


func in_hall(point: Vector3) -> bool:
	return _hall.has_point(Vector2(point.x, point.z))


func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in plates.size():
		if plates[i] != &"":
			found.append({ "type": "plate", "index": i, "point": _nodes[i].global_position + Vector3.UP * 0.08, "reach": Life.REACH, "size": 0.35 })
	return found


func hint_for(target: Dictionary) -> String:
	return tr("Zwiń ze stołu: %s") % tr(Catalog.PRODUCTS[plates[target.index]]["name"])


func use_target(target: Dictionary) -> void:
	life.request({ "a": "plate", "i": target.index })


# --- Gospodarz ------------------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "plate":
		return false
	var i := int(message.get("i", -1))
	if i < 0 or i >= plates.size() or plates[i] == &"" or not zul.can_act() or not life.near(player, _nodes[i]):
		return true
	zul.add_product(plates[i])
	var left := plates.duplicate()
	left[i] = &""
	_send(on, left)
	if on:
		suspicion[peer] = float(suspicion.get(peer, 0.0)) + PLATE_COST
	return true


func host_tick(delta: float) -> void:
	if is_party_time() != on:
		if on:
			_send(false, plates)
			life.fill_event("wedding")
		else:
			var full: Array[StringName] = []
			for i in plates.size():
				full.append(FOOD[i % FOOD.size()])
			suspicion.clear()
			_send(true, full)
			life.broadcast({ "a": "note", "t": "W remizie wesele! Rodzina młodego myśli, że jesteś od młodej." if weekday(life.day) == WEDDING_DAY else "W remizie stypa. Nieboszczyka nie znałeś, ale kiełbasę owszem." })
	if not on:
		return
	for player: Player in life.world.players():
		_watch(player, delta)


func _watch(player: Player, delta: float) -> void:
	var peer := player.peer_id
	var zul := life.zul_of(peer)
	if zul == null or not zul.can_act():
		return
	var before := float(suspicion.get(peer, 0.0))
	if not in_hall(player.global_position):
		# Na dworze wujek zapomina, chyba ze juz raz wyrzucil.
		if before > 0.0 and before < 1.0:
			suspicion[peer] = maxf(before - delta / PATIENCE_SECONDS, 0.0)
		return
	var now := before + delta / PATIENCE_SECONDS
	suspicion[peer] = now
	if now >= 1.0:
		suspicion[peer] = 1.0
		life.tell(peer, { "a": "move", "p": _door.global_position + Vector3(0, 0.05, 1.0) })
		_says(peer, "thrown_out")
	elif now >= 0.5 and before < 0.5:
		_says(peer, "suspicious")


func _says(peer: int, topic: String) -> void:
	life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"guest"]["name"], "t": Data.PEOPLE[&"guest"]["lines"][topic].pick_random() })


func _send(running: bool, food: Array[StringName]) -> void:
	life.broadcast({ "a": "party", "on": running, "s": Array(food) })


# --- U wszystkich -----------------------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [{ "a": "party", "on": on, "s": Array(plates) }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"party":
			_set_guests(bool(message.on))
			for i in mini(plates.size(), message.s.size()):
				_set_plate(i, message.s[i])
		"night":
			_set_guests(false)
			for i in plates.size():
				_set_plate(i, &"")


func _set_plate(i: int, food: StringName) -> void:
	plates[i] = food
	_models[i].visible = food != &""


func _set_guests(running: bool) -> void:
	if running == on:
		return
	on = running
	for guest in _guests:
		guest.queue_free()
	_guests.clear()
	if not on:
		return
	for node: Node3D in life.in_village("guest_spot"):
		var guest := Npc.create(&"guest")
		add_child(guest)
		guest.global_position = node.global_position
		_guests.append(guest)


## Goscie tancza w kolko, kazdy w swoim rytmie. To tylko widok, wiec kazda kopia gry liczy go sama.
func _process(delta: float) -> void:
	_time += delta
	for i in _guests.size():
		_guests[i].rotation.y = _time * (1.4 if i % 2 else -1.1) + i * 1.7
