class_name Gestures
extends LifeModule
## Gesty z kolka (EmoteWheel): pomachanie, taniec, siad, pokazanie palcem i toast. Wszystkie dzialaja z reklamowka,
## bo robi je lewa reka. Kto komu odmachal, kto z kim stuknal sie puszka i kto poszedl w tany, decyduje gospodarz.
## Wiadomosci: prosba "gesture" (ktory: "g"), a do wszystkich "gesture" (kto "o", ktory "g", co podnosi "p"),
## "clink" (stukneli sie "o" i "w"), "npc_look" (postac "n" patrzy na "o", a gdy "v", to tez macha)
## i "crowd" (postac -> z kim tanczy).

const Data := preload("res://scripts/npc/npc_data.gd")

## Kolejnosc jak na kolku, od gory zgodnie z zegarem. "seconds" 0 trwa, dopoki gracz sie nie ruszy.
const LIST: Array[Dictionary] = [
	{ "id": &"wave", "label": "Pomachaj", "about": "Kto cię lubi, ten odmacha.", "seconds": 2.2 },
	{ "id": &"dance", "label": "Zatańcz", "about": "Przy radiu u Magdy porywa do tańca całą okolicę.", "seconds": 0.0 },
	{ "id": &"sit", "label": "Usiądź", "about": "Na ziemi, bo bliżej. Wstajesz, gdy ruszysz.", "seconds": 0.0 },
	{ "id": &"point", "label": "Pokaż", "about": "Palcem. Mama mówiła, że nieładnie.", "seconds": 2.6 },
	{ "id": &"toast", "label": "Toast", "about": "We dwóch i z procentami w ręku: lżejszy kac i trochę promili.", "seconds": 4.0 },
	{ "id": &"guitar", "label": "Zagraj", "about": "Na gitarze, jeśli jakąś znajdziesz. Czasem ktoś rzuci grosz.", "seconds": 0.0 },
]
## Gitara jedzie w tym samym polu, co puszka z toastu.
const GUITAR := &"guitar"
const COOLDOWN := 0.4
const SEE_DISTANCE := 8.0
## Postac musi stac przed graczem (cosinus kata).
const SEE_CONE := 0.8
const RIVAL_LINES: Array[String] = [
	"Palcem to se w nosie pogrzeb.",
	"No co? Puszek nie widziałeś?",
]
const RIVAL_SECONDS := 8.0

## Toast: tak blisko musza stac i tak dlugo potem ta sama osoba nie dostanie nic za kolejny.
const TOAST_DISTANCE := 3.2
const TOAST_PAUSE := 150.0

## Radio slychac tak daleko, a tanczacy wciaga tych, ktorzy stoja tak blisko niego.
const RADIO_DISTANCE := 14.0
const CROWD_DISTANCE := 8.0
const CROWD_SECONDS := 0.5
const CROWD_LINES := {
	&"magda": "Tylko mi półek nie poprzewracajcie!",
	&"halina": "Kolano mi strzyka, ale w rytm.",
	&"zdzisiek": "Ostatni raz tak hulałem na dożynkach w osiemdziesiątym drugim.",
	&"soltys": "Jako sołtys ogłaszam tańce za otwarte.",
	&"jadzia": "Nieboszczyk mąż tak nie umiał, świeć Panie.",
	&"priest": "Dawid też tańczył. I to przed Arką.",
}

## Postac -> gracz, z ktorym tanczy. U wszystkich.
var crowd := {}

var _next := {}
## U gospodarza: gracz -> do kiedy trzyma puszke w gorze.
var _raised := {}
var _next_bonus := {}
var _crowd_in := 0.0
var _rival_in := 0.0
## Kto juz dzis skomentowal taniec.
var _said := {}


static func info(id: StringName) -> Dictionary:
	for entry: Dictionary in LIST:
		if entry.id == id:
			return entry
	return {}


func is_dancing(id: StringName) -> bool:
	return crowd.has(id)


# --- Gospodarz ----------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "gesture":
		return false
	var id := StringName(message.get("g", ""))
	if info(id).is_empty() or not zul.can_act() or life.is_busy(peer) or life.haul.rides.has(peer) or GameClock.now() < float(_next.get(peer, 0.0)):
		return true
	if id == &"guitar" and not zul.guitar:
		life.tell(peer, { "a": "note", "t": "Nie masz gitary. Podobno czasem jakaś leży pod płotem." })
		return true
	_next[peer] = GameClock.now() + COOLDOWN
	_raised.erase(peer)
	var drink := Life.first_product(zul, true) if id == &"toast" else (GUITAR if id == &"guitar" else &"")
	life.broadcast({ "a": "gesture", "o": peer, "g": id, "p": drink })
	match id:
		&"wave", &"point":
			_noticed(player, zul, id == &"wave")
		&"toast":
			_toast(peer, player, drink)
	return true


## Postac, do ktorej gracz macha albo ktora pokazuje palcem, odwraca sie do niego.
func _noticed(player: Player, zul: ZulState, waved: bool) -> void:
	var npc := _npc_ahead(player)
	if npc == null:
		return
	life.broadcast({ "a": "npc_look", "n": npc.npc_id, "o": player.peer_id, "v": waved and not life.residents.is_enemy(zul, npc.npc_id) })
	if npc == life.rival.npc_body() and not waved and GameClock.now() >= _rival_in:
		_rival_in = GameClock.now() + RIVAL_SECONDS
		life.tell(player.peer_id, { "a": "line", "w": npc.display_name, "t": RIVAL_LINES.pick_random() })


func _npc_ahead(player: Player) -> Npc:
	var eye := player.global_position + Vector3.UP * player.head.position.y
	var aim := -Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)).z
	var best: Npc = null
	var best_cos := SEE_CONE
	for npc: Npc in life.in_village("npc"):
		if npc.npc_id == &"dog" or npc.lying or not npc.is_visible_in_tree() or (npc == life.officer.npc_body() and life.officer.state != Officer.State.PATROL):
			continue
		var point := npc.global_position + Vector3.UP * 1.3
		var cos := (point - eye).normalized().dot(aim)
		if cos > best_cos and eye.distance_to(point) < SEE_DISTANCE and life.sees(player, eye, point, 0.6):
			best = npc
			best_cos = cos
	return best


func _toast(peer: int, player: Player, drink: StringName) -> void:
	if drink == &"":
		life.tell(peer, { "a": "note", "t": "Toast na sucho się nie liczy. Potrzebujesz czegoś z procentami." })
		return
	_raised[peer] = GameClock.now() + float(info(&"toast").seconds)
	for other: Player in life.world.players():
		if other == player or GameClock.now() > float(_raised.get(other.peer_id, 0.0)) or other.global_position.distance_to(player.global_position) > TOAST_DISTANCE:
			continue
		_raised.erase(peer)
		_raised.erase(other.peer_id)
		life.broadcast({ "a": "clink", "o": peer, "w": other.peer_id })
		for one: int in [peer, other.peer_id]:
			if GameClock.now() >= float(_next_bonus.get(one, 0.0)) and life.zul_of(one).cheer():
				_next_bonus[one] = GameClock.now() + TOAST_PAUSE
				life.send_zul(one)
				life.tell(one, { "a": "note", "t": "No to zdrowie! Od razu lżej na duszy i wątrobie." })
		return


func host_tick(delta: float) -> void:
	_crowd_in -= delta
	if _crowd_in > 0.0:
		return
	_crowd_in = CROWD_SECONDS
	var now := _find_crowd()
	if now == crowd:
		return
	for id: StringName in now:
		if not crowd.has(id) and not _said.has(id):
			_said[id] = true
			life.tell(now[id], { "a": "line", "w": npc_of(id).display_name, "t": CROWD_LINES[id] })
	life.broadcast({ "a": "crowd", "n": now })


func _find_crowd() -> Dictionary:
	var found := {}
	if not life.events.today.has_power():
		return found
	var radio := life.music.radio_position()
	for player: Player in life.world.players():
		if player.gesture != &"dance" or player.global_position.distance_to(radio) > RADIO_DISTANCE:
			continue
		for id: StringName in CROWD_LINES:
			var npc := npc_of(id)
			if found.has(id) or npc == null or npc.global_position.distance_to(player.global_position) > CROWD_DISTANCE:
				continue
			# Halina z donosem ma wazniejsze sprawy, a obrazony nie tanczy.
			if (id == &"halina" and life.residents.snitching_on != 0) or life.residents.is_enemy(life.zul_of(player.peer_id), id):
				continue
			found[id] = player.peer_id
	return found


func npc_of(id: StringName) -> Npc:
	for npc: Npc in life.in_village("npc"):
		if npc.npc_id == id:
			return npc
	return null


# --- U wszystkich -------------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = [{ "a": "crowd", "n": crowd }]
	for player: Player in life.world.players():
		if player.gesture in [&"sit", &"dance", &"guitar"]:
			messages.append({ "a": "gesture", "o": player.peer_id, "g": player.gesture, "p": GUITAR if player.gesture == &"guitar" else &"" })
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"gesture":
			var player := life.world.player_of(int(message.o))
			if player != null:
				player.start_gesture(StringName(message.g), float(info(StringName(message.g)).seconds), StringName(message.p), life.music.beat)
		"clink":
			var one := life.world.player_of(int(message.o))
			var two := life.world.player_of(int(message.w))
			if one != null and two != null:
				var middle := meeting_point(one, two)
				one.clink(middle)
				two.clink(middle)
		"npc_look":
			var npc := npc_of(StringName(message.n))
			var player := life.world.player_of(int(message.o))
			if npc != null and player != null:
				npc.talk_to(player)
				if message.v:
					npc.wave()
		"crowd":
			for id: StringName in crowd:
				if not message.n.has(id) and npc_of(id) != null:
					npc_of(id).dance_with(null)
			crowd = message.n
			for id: StringName in crowd:
				if npc_of(id) != null:
					npc_of(id).dance_with(life.world.player_of(crowd[id]), life.music.beat, CROWD_LINES.keys().find(id))
		"night":
			_said.clear()


static func meeting_point(one: Player, two: Player) -> Vector3:
	return (one.global_position + two.global_position) / 2.0 + Vector3.UP * 1.2
