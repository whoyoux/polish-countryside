class_name DayEvents
extends LifeModule
## Zdarzenie dnia przez siec. Gospodarz losuje je po kazdej nocy, a pierwszy dzien jest zwykly.
## Tu sa tez dwie rzeczy do wziecia raz na gracza: poczestunek na dozynkach i piwo od Mietka za zyczenia.
## Zasady sa w DayEvent, wyglad wsi w EventScene, a inspektor z gminy w Inspector.
## - prosba: "treat" (poczestunek albo zyczenia),
## - "event": zdarzenie "e", piwo z promocji "p" i gracze "s", ktorzy juz cos dostali.

const DayEvent := preload("res://scripts/gameplay/day_event.gd")
const EventScene := preload("res://scripts/village/event_scene.gd")
const GIFT := &"harnol"

## Nowe zdarzenie albo ktos juz odebral swoje.
signal changed

## Testy innych rzeczy nie moga zalezec od losu, wiec main.gd to w nich wylacza.
static var random_days := true

var today := DayEvent.new()

var _past: Array[StringName] = []
var _served: Array = []
var _scene: EventScene


# --- Lokalny gracz --------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	var player := life.world.local_player()
	if player != null:
		var on_road: bool = life.village.is_on_road(player.global_position)
		player.grip = minf(today.grip(on_road), life.weather.grip(on_road))


func candidates() -> Array[Dictionary]:
	var point := _treat_point()
	if point == Vector3.INF or _served.has(Net.local_id()):
		return []
	return [{ "type": "treat", "point": point, "reach": Life.TALK_REACH, "size": 0.7 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Złóż Mietkowi życzenia") if today.id == DayEvent.BIRTHDAY else tr("Zjedz pajdę ze smalcem")


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "treat" })


## Gdzie dzis cos daja, albo Vector3.INF.
func _treat_point() -> Vector3:
	match today.id:
		DayEvent.HARVEST:
			return EventScene.STALL + Vector3.UP * 1.1
		DayEvent.BIRTHDAY:
			return life.rival.npc_body().global_position + Vector3.UP * 1.3
	return Vector3.INF


# --- Gospodarz ----------------------------------------------------------------

## Zaczyna zdarzenie od razu. Puste id konczy je i dzien jest zwykly.
func start(id: StringName) -> void:
	_served = []
	var product: StringName = Catalog.BEERS.pick_random() if id == DayEvent.PROMO else &""
	life.broadcast(_message(id, product))
	if today.litter() > 1:
		life.fill_litter()


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if message.a != "treat":
		return false
	var point := _treat_point()
	if point == Vector3.INF or _served.has(peer) or not zul.can_act() or player.global_position.distance_to(point) > Life.HOST_REACH:
		return true
	_served.append(peer)
	if today.id == DayEvent.HARVEST:
		zul.eat(DayEvent.FEAST_FOOD)
		life.tell(peer, { "a": "note", "t": "Pajda ze smalcem i ogórek. Tak smakuje kultura ludowa." })
	else:
		zul.add_product(GIFT)
		var rival := life.rival.npc_body()
		life.tell(peer, { "a": "line", "w": rival.display_name, "t": rival.say("birthday_gift") })
	life.broadcast(_message(today.id, today.product))
	return true


## Kto juz dostal poczestunek, tego sie nie pamieta, bo numery graczy beda inne.
func saved() -> Dictionary:
	return { "event": today.id, "product": today.product, "past": Array(_past) }


func restore(data: Dictionary) -> void:
	_past.assign(data.past)
	apply({ "a": "event", "e": data.event, "p": data.product, "s": [] })


func sync_messages() -> Array[Dictionary]:
	return [_message(today.id, today.product)]


func _message(id: StringName, product: StringName) -> Dictionary:
	return { "a": "event", "e": id, "p": product, "s": _served }


# --- U wszystkich -------------------------------------------------------------

func apply(message: Dictionary) -> void:
	match String(message.a):
		"event":
			_served = message.s
			if today.id != message.e or today.product != message.p:
				today.id = message.e
				today.product = message.p
				_change_scene()
			changed.emit()
		"night":
			if life.is_authority():
				start(DayEvent.draw(_past) if random_days else &"")


func _change_scene() -> void:
	if _scene != null:
		remove_child(_scene)
		_scene.queue_free()
		_scene = null
	if today.id != &"":
		_scene = EventScene.new()
		_scene.name = "Scene"
		_scene.life = life
		_scene.event = today
		add_child(_scene)


## Kwestia na dzisiaj, gdy postac ma cos do powiedzenia o zdarzeniu.
func greeting_of(npc: Npc) -> String:
	var topic := "event_" + String(today.id)
	return topic if npc.has_topic(topic) else "greet"
