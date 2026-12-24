class_name Mushrooms
extends LifeModule
## Grzyby pod lasem, codziennie w innych miejscach. Sa trzy rodzaje i kazdego dnia inny z nich to halucynek:
## Babcia Jadzia powie, ktory, jesli ja zapytac z grzybami w kieszeni. Dobre kupuje, a za lewe sie obraza.
## Po halucynku swiat faluje i widac puszki przez sciany, tylko nie wszystkie sa prawdziwe.
## Wiadomosci: prosby "shroom" (zerwij "i") i "shroom_sell", stan "shroom_all" i "shroom", "trip" (kto "o").

const Data := preload("res://scripts/npc/npc_data.gd")
const Village := preload("res://scripts/village/village.gd")
const B := preload("res://scripts/village/builder.gd")

const KINDS: Array[StringName] = [&"mushroom_brown", &"mushroom_orange", &"mushroom_grey"]
const CAPS := { &"mushroom_brown": Color("7a4a2a"), &"mushroom_orange": Color("d9762b"), &"mushroom_grey": Color("9a968c") }
const PLACES := 24
const PER_DAY := 16
const PRICE := 250
## Grzyby rosna w tym pasie przy granicy wsi.
const EDGE_FROM := 50.0
const EDGE_TO := 60.0
const TRIP_SECONDS := 30.0
const TRIP_PROMILE := 0.4
const VISIONS := 14
const VISION_RANGE := 45.0

## Miejsca liczy gospodarz z siatki drog, wiec do kazdego da sie dojsc: [pozycja, rodzaj albo &""].
var spots: Array[Array] = []
## Ktory rodzaj jest dzis halucynkiem. Znaja go wszystkie kopie gry, ale gracz musi sie dowiedziec.
var bad: StringName = KINDS[0]
## Ile sekund lokalny gracz jeszcze widzi rzeczy.
var trip_left := 0.0

var _models: Array[Node3D] = []
var _jadzia: Npc
var _overlay: ColorRect
var _visions: Array[Label3D] = []


func _ready() -> void:
	for npc: Npc in life.in_village("npc"):
		if npc.npc_id == &"jadzia":
			_jadzia = npc
	var layer := CanvasLayer.new()
	# Pod wszystkimi cenowkami.
	layer.layer = 2
	add_child(layer)
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/trip.gdshader")
	_overlay.material = material
	_overlay.visible = false
	layer.add_child(_overlay)


# --- Lokalny gracz ------------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in spots.size():
		if spots[i][1] != &"":
			found.append({ "type": "shroom", "index": i, "point": (spots[i][0] as Vector3) + Vector3.UP * 0.15, "reach": Life.REACH, "size": 0.35 })
	if _basket(life.local_zul()) > 0:
		found.append({ "type": "shroom_sell", "index": 0, "point": _jadzia.global_position + Vector3.UP * 0.7, "reach": Life.TALK_REACH, "size": 0.35 })
	return found


func hint_for(target: Dictionary) -> String:
	if target.type == "shroom_sell":
		return tr("Sprzedaj grzyby Babci Jadzi (%d)") % _basket(life.local_zul())
	return tr("Zerwij: %s") % tr(Catalog.PRODUCTS[spots[target.index][1]]["name"])


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "i": target.index })


static func _basket(zul: ZulState) -> int:
	var total := 0
	for kind in KINDS:
		total += int(zul.products.get(kind, 0))
	return total


func _process(delta: float) -> void:
	trip_left = maxf(trip_left - delta, 0.0)
	_overlay.visible = trip_left > 0.0
	if trip_left <= 0.0:
		if not _visions.is_empty():
			for vision in _visions:
				vision.queue_free()
			_visions.clear()
		return
	(_overlay.material as ShaderMaterial).set_shader_parameter("strength", smoothstep(0.0, 4.0, trip_left) * smoothstep(0.0, 2.0, TRIP_SECONDS - trip_left))
	for vision in _visions:
		vision.position.y = 0.9 + sin(trip_left * 3.0 + vision.position.x) * 0.25
		vision.modulate = Color.from_hsv(fposmod(trip_left * 0.3 + vision.position.z * 0.05, 1.0), 0.7, 1.0)


## Widac puszki w poblizu przez sciany, a do tego drugie tyle zmyslonych.
func _start_trip() -> void:
	trip_left = TRIP_SECONDS
	var player := life.world.local_player()
	if player == null or not _visions.is_empty():
		return
	var places: Array[Vector3] = []
	for i in life.spots.size():
		var at := life.spot_nodes[i].global_position
		if life.spots[i] != &"" and at.distance_to(player.global_position) < VISION_RANGE and places.size() < VISIONS / 2.0:
			places.append(at)
	while places.size() < VISIONS:
		places.append(player.global_position + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30)))
	for at in places:
		var vision := Label3D.new()
		vision.text = "PUSZKA!"
		vision.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		vision.no_depth_test = true
		vision.font_size = 72
		vision.pixel_size = 0.006
		vision.outline_size = 18
		add_child(vision)
		vision.global_position = at + Vector3.UP
		_visions.append(vision)


# --- Gospodarz ------------------------------------------------------------------------------------

func host_tick(_delta: float) -> void:
	if not spots.is_empty():
		return
	var found: Array[Array] = []
	for attempt in 600:
		var along := randf_range(-EDGE_TO, EDGE_TO)
		var out := randf_range(EDGE_FROM, EDGE_TO) * (1.0 if randf() < 0.5 else -1.0)
		var at := Vector3(along, 0, out) if randf() < 0.5 else Vector3(out, 0, along)
		var flat := Vector2(at.x, at.z)
		if absf(at.z) < 6.0 or Village.DOG_YARD.grow(1.0).has_point(flat) or Village.FIELD.has_point(flat) or found.any(func(other: Array) -> bool: return other[0].distance_to(at) < 5.0):
			continue
		var path := life.nav.path(Vector3(0, 0, 1), at)
		if not path.is_empty() and path[-1].distance_to(at) < 0.8:
			found.append([at, &""])
		if found.size() == PLACES:
			break
	life.broadcast(_grow(found))


## Nowy dzien: inne miejsca i inny halucynek.
func _grow(places: Array[Array]) -> Dictionary:
	var fresh: Array[Array] = []
	var order := range(places.size())
	order.shuffle()
	for i in places.size():
		fresh.append([places[i][0], KINDS.pick_random() if order[i] < PER_DAY else &""])
	return { "a": "shroom_all", "s": fresh, "b": KINDS.pick_random() }


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"shroom":
			var i := int(message.get("i", -1))
			if i >= 0 and i < spots.size() and spots[i][1] != &"" and zul.can_act() and player.global_position.distance_to(spots[i][0]) <= Life.HOST_REACH:
				zul.add_product(spots[i][1])
				life.broadcast({ "a": "shroom", "i": i })
			return true
		"shroom_sell":
			if zul.can_act() and life.near(player, _jadzia):
				_sell(peer, zul)
			return true
		"consume":
			# Tylko podglada: samo jedzenie obsluguje Life.
			if StringName(message.get("p", "")) == bad and zul.can_act() and zul.products.get(bad, 0) > 0:
				zul.promile += TRIP_PROMILE
				zul.vow_pay = 0
				life.tell(peer, { "a": "trip" })
		"chat":
			if String(message.get("n", "")) == "jadzia" and _basket(zul) > 0 and life.near(player, _jadzia):
				life.tell(peer, { "a": "shroom_tip" })
	return false


func _sell(peer: int, zul: ZulState) -> void:
	if zul.products.get(bad, 0) > 0:
		zul.change_opinion(&"jadzia", -1)
		_says(peer, "mushrooms_bad")
		return
	var count := _basket(zul)
	if count == 0:
		return
	for kind in KINDS:
		if zul.products.has(kind):
			zul.take_products({ kind: zul.products[kind] })
	zul.add_money(count * PRICE)
	_says(peer, "mushrooms_good")


func _says(peer: int, topic: String) -> void:
	life.tell(peer, { "a": "line", "w": _jadzia.display_name, "t": Data.PEOPLE[&"jadzia"]["lines"][topic].pick_random() })


# --- U wszystkich -----------------------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [{ "a": "shroom_all", "s": spots.duplicate(true), "b": bad }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"shroom_all":
			spots.assign(message.s)
			bad = StringName(message.b)
			_rebuild()
		"shroom":
			spots[int(message.i)][1] = &""
			_models[int(message.i)].visible = false
		"trip":
			_start_trip()
			life.subtitle.emit("", "Oho. Drzewa mają twarze, a puszki świecą przez ściany.")
		"shroom_tip":
			life.subtitle.emit(_jadzia.display_name, tr("Dziś nie ruszaj tych: %s. Staszek raz zjadł i rozmawiał z płotem.") % tr(Catalog.PRODUCTS[bad]["name"]))
		"night":
			if life.is_authority() and not spots.is_empty():
				life.broadcast(_grow(spots))


func _rebuild() -> void:
	for model in _models:
		model.queue_free()
	_models.clear()
	for i in spots.size():
		var model := make_model(spots[i][1], i)
		add_child(model)
		model.position = spots[i][0]
		_models.append(model)


## Kepka trzech grzybow. `variant` obraca ja, zeby kazda byla troche inna.
static func make_model(kind: StringName, variant: int) -> Node3D:
	var root := Node3D.new()
	root.rotation.y = variant * 2.1
	root.visible = kind != &""
	if kind == &"":
		return root
	for data: Array in [[Vector3.ZERO, 1.0], [Vector3(0.17, 0, 0.06), 0.7], [Vector3(-0.1, 0, 0.14), 0.55]]:
		var size: float = data[1]
		B.cylinder(root, 0.035 * size, 0.18 * size, data[0], Color("ece7da"), false)
		B.cylinder(root, 0.12 * size, 0.035 * size, data[0] + Vector3.UP * 0.16 * size, CAPS[kind], false)
		B.cylinder(root, 0.08 * size, 0.04 * size, data[0] + Vector3.UP * 0.19 * size, CAPS[kind], false)
	return root
