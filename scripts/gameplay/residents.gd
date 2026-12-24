class_name Residents
extends LifeModule
## Mieszkancy maja plan dnia, widza kradzieze i pamietaja, kto co zrobil. Opinia o graczu jest w ZulState
## (opinion, od -3 do 3): rosnie za fuchy, spada za kradziez na oczach mieszkanca. Zly mieszkaniec nie da
## fuchy, a dobry doplaca i raz dziennie cos wciska do kieszeni.
## Pani Halina po kradziezy idzie z donosem do dzielnicowego. Po drodze da sie ja przekupic.
## Wiadomosci: prosby "chat" (rozmowa z "n") i "bribe", "snitch" (na kogo idzie doniesc, 0 = nikt).

const Data := preload("res://scripts/npc/npc_data.gd")

## Godzina, od ktorej mieszkaniec jest w danym miejscu: [godzina, miejsce, obrot w stopniach, nazwa].
## Pierwszy wpis to miejsce, w ktorym postac stoi rano.
const PLAN := {
	&"halina": [
		[8.0, Vector3(-33, 0, 6.2), 180.0, "przy swoim domu"], [10.5, Vector3(-9, 0, -5), 200.0, "pod sklepem"],
		[13.0, Vector3(6, 0, -42), 200.0, "przy kościele"], [15.5, Vector3(-3, 0, 4), 180.0, "przy kapliczce"], [18.5, Vector3(-33, 0, 6.2), 180.0, "przy swoim domu"],
	],
	&"zdzisiek": [
		[8.0, Vector3(-6, 0, 28), 160.0, "przy stodole"], [11.5, Vector3(-21, 0, -4), 20.0, "pod sklepem"],
		[13.5, Vector3(-6, 0, 28), 160.0, "przy stodole"], [18.0, Vector3(6, 0, 3.5), 180.0, "przy przystanku"],
	],
	&"soltys": [
		[8.0, Vector3(25, 0, -4.2), 0.0, "przy swoim domu"], [10.0, Vector3(13, 0, 3.8), 180.0, "przy przystanku"],
		[12.5, Vector3(19, 0, 4), 180.0, "pod komisariatem"], [15.0, Vector3(-6, 0, -4), 20.0, "pod sklepem"], [18.0, Vector3(25, 0, -4.2), 0.0, "przy swoim domu"],
	],
	&"jadzia": [
		[8.0, Vector3(-5.2, 0, 5.2), 200.0, "przy kapliczce"], [9.5, Vector3(0, 0, -43), 0.0, "przy kościele"],
		[12.0, Vector3(-36, 0, 4.2), 180.0, "przy swoim domu"], [16.0, Vector3(-5.2, 0, 5.2), 200.0, "przy kapliczce"],
	],
	&"priest": [
		[8.0, Vector3(5, 0, -44), 0.0, "przy kościele"], [12.0, Vector3(-9, 0, 4.5), 180.0, "przy kapliczce"], [14.5, Vector3(5, 0, -44), 0.0, "przy kościele"],
	],
}
## Co dobry mieszkaniec wciska do kieszeni: towar albo grosze.
const GIFTS := { &"halina": &"roll", &"zdzisiek": &"harnol", &"soltys": 300, &"jadzia": &"sausage", &"priest": 500 }

const WALK_SPEED := 1.5
const SNITCH_SPEED := 2.7
## Przy graczu mieszkaniec przystaje.
const STOP_DISTANCE := 2.6
const SIGHT := 15.0
const VIEW_ANGLE := deg_to_rad(75.0)
const EYE := Vector3(0, 1.55, 0)
const SNITCH_SECONDS := 90.0
const BRIBE := 500
## Od takiej opinii mieszkaniec lubi gracza albo nie chce go znac.
const FRIEND := 2
const ENEMY := -2
const BONUS := 0.25
## Kto ma najgorsza opinie, na tego pan Zdzisiek szczuje psem, najwyzej raz na tyle sekund.
const SET_ON_SECONDS := 90.0

## Na kogo Halina idzie doniesc albo 0.
var snitching_on := 0
## Testy innych rzeczy potrzebuja mieszkancow na miejscu i bez donosow.
var frozen := false

var _npcs := {}
var _walkers := {}
var _snitch_left := 0.0
var _set_on_in := 0.0
## [gracz, postac] -> juz dostal dzis prezent.
var _gifted := {}


func _ready() -> void:
	for npc: Npc in life.in_village("npc"):
		if PLAN.has(npc.npc_id):
			_npcs[npc.npc_id] = npc


func body_rids() -> Array[RID]:
	var rids: Array[RID] = []
	for npc: Npc in _npcs.values():
		rids.append_array(npc.body_rids())
	return rids


# --- Plan dnia ----------------------------------------------------------------------

## Wpis z planu na te godzine. U wszystkich taki sam, bo zegar jest wspolny.
func plan_of(id: StringName) -> Array:
	var now: Array = PLAN[id][0]
	for entry: Array in PLAN[id]:
		if life.day_cycle.hour() >= float(entry[0]):
			now = entry
	return now


## Gdzie teraz szukac tej postaci, jako klucz tlumaczenia.
func place_of(id: StringName) -> String:
	return String(PLAN[id][0][3] if frozen else plan_of(id)[3]) if PLAN.has(id) else ""


func host_tick(delta: float) -> void:
	if _walkers.is_empty():
		for id: StringName in _npcs:
			_walkers[id] = Walker.new(life.nav, _npcs[id].position, _npcs[id].rotation.y)
	if frozen:
		return
	_set_on_in -= delta
	if _set_on_in <= 0.0:
		_set_dog_on_enemies()
	if snitching_on != 0:
		_go_snitching(delta)
	for id: StringName in _walkers:
		if id == &"halina" and snitching_on != 0:
			continue
		var walker: Walker = _walkers[id]
		if life.player_within(walker.position, STOP_DISTANCE) or life.gestures.is_dancing(id):
			continue
		var entry := plan_of(id)
		if walker.is_moving() or walker.position.distance_to(entry[1]) > 1.0:
			walker.go_to(entry[1])
		walker.step(delta, WALK_SPEED)
		if not walker.is_moving():
			walker.yaw = deg_to_rad(entry[2])


func _set_dog_on_enemies() -> void:
	_set_on_in = 1.0
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if zul != null and zul.can_act() and opinion_of(zul, &"zdzisiek") <= -ZulState.MAX_OPINION and _sees(&"zdzisiek", player) and life.dog.set_on(player.peer_id):
			_set_on_in = SET_ON_SECONDS
			_says(player.peer_id, &"zdzisiek", "set_dog")
			return


func movers() -> Dictionary:
	var found := {}
	for id: StringName in _walkers:
		found["res_" + id] = [_walkers[id].position, _walkers[id].yaw]
	return found


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key.begins_with("res_"):
		var npc: Npc = _npcs.get(StringName(key.trim_prefix("res_")))
		if npc != null:
			npc.move_to(pos, yaw)


# --- Swiadkowie i donos -------------------------------------------------------------

## U gospodarza: ten gracz wlasnie cos ukradl.
func saw_crime(peer: int) -> void:
	var thief := life.world.player_of(peer)
	if frozen or thief == null:
		return
	var heard := false
	for id: StringName in _walkers:
		if not _sees(id, thief):
			continue
		life.zul_of(peer).change_opinion(id, -1)
		if not heard:
			heard = true
			_says(peer, id, "saw")
		if id == &"halina" and snitching_on == 0:
			_snitch_left = SNITCH_SECONDS
			life.broadcast({ "a": "snitch", "o": peer })
	if heard:
		life.send_zul(peer)


func _sees(id: StringName, player: Player) -> bool:
	var walker: Walker = _walkers[id]
	var to := player.global_position - walker.position
	to.y = 0.0
	if to.length() > SIGHT * (0.5 if player.crouching else 1.0):
		return false
	if to.length() > 2.0 and Vector3.BACK.rotated(Vector3.UP, walker.yaw).angle_to(to) > VIEW_ANGLE:
		return false
	var ray := PhysicsRayQueryParameters3D.create(walker.position + EYE, player.global_position + Vector3.UP * player.head.position.y, Item.LAYER_WORLD, _npcs[id].body_rids())
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _go_snitching(delta: float) -> void:
	var walker: Walker = _walkers[&"halina"]
	_snitch_left -= delta
	var thief := life.world.player_of(snitching_on)
	if thief == null or _snitch_left <= 0.0:
		life.broadcast({ "a": "snitch", "o": 0 })
		return
	var officer := life.officer.npc_body().position
	walker.go_to(officer)
	walker.step(delta, SNITCH_SPEED)
	if walker.position.distance_to(officer) < 3.0:
		life.officer.tip_off(snitching_on, thief.global_position)
		_says(snitching_on, &"halina", "snitched")
		walker.stop()
		life.broadcast({ "a": "snitch", "o": 0 })


# --- Pamiec -------------------------------------------------------------------------

func opinion_of(zul: ZulState, id: StringName) -> int:
	return int(zul.opinion.get(id, 0))


func is_enemy(zul: ZulState, id: StringName) -> bool:
	return opinion_of(zul, id) <= ENEMY


## Zaplata za fuche, powiekszona, gdy zleceniodawca lubi gracza.
func bonus_for(zul: ZulState, id: StringName, money: int) -> int:
	return roundi(money * BONUS / 50.0) * 50 if opinion_of(zul, id) >= FRIEND else 0


## Dopisek do podpowiedzi "Zagadaj", zeby bylo widac, z kim jak sie stoi.
func mood_text(zul: ZulState, id: StringName) -> String:
	if opinion_of(zul, id) >= FRIEND:
		return tr("lubi cię")
	return tr("ma cię na oku") if is_enemy(zul, id) else ""


## Temat zwyklej pogawedki.
func topic_for(zul: ZulState, id: StringName) -> String:
	if not PLAN.has(id):
		return "greet"
	if is_enemy(zul, id):
		return "angry"
	return "friendly" if opinion_of(zul, id) >= FRIEND and randf() < 0.5 else "greet"


func _says(peer: int, id: StringName, topic: String) -> void:
	life.tell(peer, { "a": "line", "w": _npcs[id].display_name, "t": Data.PEOPLE[id]["lines"][topic].pick_random() })


# --- Prosby -------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	if snitching_on != Net.local_id():
		return []
	return [{ "type": "bribe", "point": _npcs[&"halina"].global_position + Vector3.UP * 1.3, "reach": Life.TALK_REACH, "size": 0.7 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Daj Halinie %s, niech zapomni") % Catalog.format_money(BRIBE)


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "bribe" })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"chat":
			var id := StringName(message.get("n", ""))
			if _npcs.has(id) and zul.can_act() and life.near(player, _npcs[id]) and opinion_of(zul, id) >= FRIEND and not _gifted.has([peer, id]):
				_gifted[[peer, id]] = true
				if GIFTS[id] is int:
					zul.add_money(GIFTS[id])
				else:
					zul.add_product(GIFTS[id])
				_says(peer, id, "gift")
			# Rozmowy sluchaja tez inne moduly, na przyklad Mushrooms.
			return false
		"bribe":
			if snitching_on != peer or not zul.can_act() or not life.near(player, _npcs[&"halina"]):
				return true
			if zul.money < BRIBE:
				life.tell(peer, { "a": "note", "t": "Halina milczy od pięciu złotych w górę. Nie masz tyle." })
				return true
			zul.add_money(-BRIBE)
			_says(peer, &"halina", "bribed")
			life.broadcast({ "a": "snitch", "o": 0 })
		_:
			return false
	return true


func sync_messages() -> Array[Dictionary]:
	return [{ "a": "snitch", "o": snitching_on }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"snitch":
			snitching_on = int(message.o)
			if snitching_on == Net.local_id():
				life.subtitle.emit("", "Halina leci z donosem do dzielnicowego! Dogoń ją albo się schowaj.")
		"night":
			_gifted.clear()
			snitching_on = 0
			# Rano kazdy jest u siebie.
			if not frozen:
				for id: StringName in _walkers:
					_walkers[id].stop()
					_walkers[id].position = PLAN[id][0][1]
					_walkers[id].yaw = deg_to_rad(PLAN[id][0][2])
