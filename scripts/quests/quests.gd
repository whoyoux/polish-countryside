class_name Quests
extends LifeModule
## Fuchy od mieszkancow w swiecie gry i przez siec. Stan jest wspolny dla calej wsi i trzyma go gospodarz.
## - prosby: "q_ask" (rozmowa ze zleceniodawca: wez, zapytaj albo odbierz zaplate), "q_step" (uderzenie
##   siekiera albo plakat), "q_catch" i "q_drop" (kura),
## - "q_state": stan jednej fuchy, "q_hen": kto niesie kure i gdzie ona jest, "q_chop": zamach siekiera,
##   "q_paid": kto zgarnal zaplate.
## Zasady sa w QuestLog, a tresc i nagrody w quest_data.gd.

const Data := preload("res://scripts/quests/quest_data.gd")
const QuestLog := preload("res://scripts/quests/quest_log.gd")

const HEN_REACH := 2.4
## Gospodarz widzi gracza z opoznieniem, a kura w tym czasie biegnie.
const HEN_HOST_REACH := 4.0
## Przerwa miedzy uderzeniami jednego gracza.
const CHOP_SECONDS := 0.8
const CHOP_ANIMATION := "1H_Melee_Attack_Chop"
## Najpijanszy pudluje tak czesto.
const DRUNK_MISS := 0.6

var book := QuestLog.new()
var hen: Hen
## Kto niesie kure, albo 0.
var hen_holder := 0

var _npcs := {}
var _props: QuestProps
## Gracz -> kiedy moze znowu uderzyc (GameClock).
var _next_chop := {}


func _ready() -> void:
	# Po Life, bo dopisujemy sie do jego podpowiedzi.
	process_physics_priority = 11
	for npc: Npc in life.in_village("npc"):
		_npcs[npc.npc_id] = npc
	_props = QuestProps.new()
	_props.name = "Props"
	add_child(_props)
	_props.add_signs(_npcs)
	hen = Hen.new()
	hen.name = "Hen"
	add_child(hen)
	_refresh()


# --- Lokalny gracz --------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	var carrier := life.world.player_of(hen_holder)
	hen.carrier = carrier
	for player: Player in life.world.players():
		player.carrying = player == carrier or life.night_shift.is_carrying(player.peer_id)
	_props.show_state(book, _payable())
	_update_hints()


## Rozmowa o fusze jest pod osobnym klawiszem, zeby E dalej dawalo zwykla pogawedke.
func _update_hints() -> void:
	var player := life.world.local_player()
	var zul := life.local_zul()
	if player == null or zul == null or not zul.can_act() or not player.has_control() or life.is_busy(player.peer_id):
		return
	if hen_holder == Net.local_id():
		player.hints.append([Keybinds.label_of("alt_use"), tr("Puść kurę")])
		if Input.is_action_just_pressed("alt_use"):
			life.request({ "a": "q_drop" })
	if life.target.get("type", "") != "npc":
		return
	var id := Data.quest_of(life.target.node.npc_id)
	if id == &"":
		return
	player.hints.append([Keybinds.label_of("use"), _ask_hint(id)])
	if Input.is_action_just_pressed("use"):
		life.target.node.talk_to(player)
		life.request({ "a": "q_ask", "q": id })


func _ask_hint(id: StringName) -> String:
	if book.stage_of(id) == QuestLog.Stage.FREE:
		return tr("Weź fuchę: %s") % tr(Data.QUESTS[id]["title"])
	return tr("Odbierz zapłatę: %s") % reward_text(id) if _payable().has(id) else tr("Zapytaj o fuchę")


## Fuchy, za ktore lokalny gracz moze juz odebrac zaplate.
func _payable() -> Array[StringName]:
	var ready_ids: Array[StringName] = []
	var zul := life.local_zul()
	for id: StringName in Data.QUESTS:
		if zul != null and (book.can_pay(id, zul) or (id == &"hen" and hen_holder == Net.local_id())):
			ready_ids.append(id)
	return ready_ids


## Zaplata z dzisiejsza premia.
func money_for(id: StringName) -> int:
	return Data.QUESTS[id]["money"] + life.events.today.job_bonus()


func reward_text(id: StringName) -> String:
	var parts := PackedStringArray()
	var quest: Dictionary = Data.QUESTS[id]
	if money_for(id) > 0:
		parts.append(Catalog.format_money(money_for(id)))
	if quest.has("product"):
		parts.append(tr(Catalog.PRODUCTS[quest["product"]]["name"]))
	return ", ".join(parts)


## Co teraz trzeba zrobic, dla listy fuch na ekranie. Pusty tekst, gdy nikt jej nie wzial.
func describe(id: StringName) -> String:
	var stage := book.stage_of(id)
	if stage == QuestLog.Stage.FREE or stage == QuestLog.Stage.RESTING:
		return ""
	var quest: Dictionary = Data.QUESTS[id]
	if stage == QuestLog.Stage.READY:
		return tr("Zrobione! Po zapłatę: %s (%s)") % [tr(_npcs[quest["giver"]].display_name), tr(life.residents.place_of(quest["giver"]))]
	match id:
		&"wood":
			return tr("Pieniek przy stodole: %d/%d") % [book.progress_of(id), quest["goal"]]
		&"hen":
			if hen_holder == Net.local_id():
				return tr("Masz ją! Zanieś ją pani Halinie.")
			if hen_holder != 0:
				return tr("%s niesie kurę do pani Haliny.") % _player_name(hen_holder)
			return tr("Ostatnio widziana %s. Podejdź na kucaka.") % tr(Data.HEN_PLACES[book.place_of(id)][1])
		&"groceries":
			var items := PackedStringArray()
			for product: StringName in quest["wants"]:
				items.append("%s ×%d" % [tr(Catalog.PRODUCTS[product]["name"]), quest["wants"][product]])
			return tr("Kup u pani Magdy i przynieś: %s") % ", ".join(items)
	var left := PackedStringArray()
	for i in Data.POSTERS.size():
		if not book.is_step_done(id, i):
			left.append(tr(Data.POSTERS[i][2]))
	return tr("Zostało: %s") % ", ".join(left)


func giver_name(id: StringName) -> String:
	return _npcs[Data.QUESTS[id]["giver"]].display_name


func _player_name(peer: int) -> String:
	return String(Net.players.get(peer, {}).get("name", ""))


func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if book.stage_of(&"wood") == QuestLog.Stage.ACTIVE:
		found.append({ "type": "wood", "point": Data.WOOD_BLOCK + Vector3.UP * 0.6, "reach": Life.REACH, "size": 0.6 })
	if book.stage_of(&"posters") == QuestLog.Stage.ACTIVE:
		for i in Data.POSTERS.size():
			if not book.is_step_done(&"posters", i):
				found.append({ "type": "poster", "index": i, "point": Data.POSTERS[i][0], "reach": Life.REACH, "size": 0.6 })
	if _hen_is_loose():
		found.append({ "type": "hen", "point": hen.global_position + Vector3.UP * 0.3, "reach": HEN_REACH, "size": 0.45 })
	return found


func hint_for(target: Dictionary) -> String:
	match String(target.type):
		"wood":
			return tr("Rąb")
		"poster":
			return tr("Powieś plakat")
	return tr("Łap kurę")


func use_target(target: Dictionary) -> void:
	match String(target.type):
		"wood":
			life.request({ "a": "q_step", "q": &"wood" })
		"poster":
			life.request({ "a": "q_step", "q": &"posters", "i": target.index })
		"hen":
			life.request({ "a": "q_catch" })


func _hen_is_loose() -> bool:
	return book.stage_of(&"hen") == QuestLog.Stage.ACTIVE and hen_holder == 0


# --- Gospodarz ----------------------------------------------------------------

func host_tick(delta: float) -> void:
	for id in book.tick(delta):
		send_quest(id)
	if hen_holder != 0:
		var zul := life.zul_of(hen_holder)
		if zul == null or not zul.can_act():
			_drop_hen()
	if _hen_is_loose():
		hen.think(delta, life.world.players())


func movers() -> Dictionary:
	return { "hen": [hen.spot, hen.facing] } if _hen_is_loose() else {}


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	var action := String(message.a)
	if not action.begins_with("q_"):
		return false
	if not zul.can_act():
		return true
	var id := StringName(message.get("q", ""))
	match action:
		"q_ask":
			if Data.QUESTS.has(id) and life.near(player, _npcs[Data.QUESTS[id]["giver"]]):
				_talk(peer, zul, id)
		"q_step":
			if id == &"wood":
				_chop(peer, player, zul)
			elif id == &"posters":
				var index := int(message.get("i", -1))
				if index >= 0 and index < Data.POSTERS.size() and _near(player, Data.POSTERS[index][0]) and book.do_step(id, index):
					send_quest(id)
		"q_catch":
			if _hen_is_loose() and player.global_position.distance_to(hen.spot) <= HEN_HOST_REACH:
				hen_holder = peer
				_send_hen()
		"q_drop":
			if hen_holder == peer:
				_drop_hen()
	return true


func _near(player: Player, point: Vector3) -> bool:
	return player.global_position.distance_to(point) <= Life.HOST_REACH


## Jedna prosba na wszystko: o tym, czy to wziecie fuchy, pytanie czy wyplata, decyduje jej stan u gospodarza.
func _talk(peer: int, zul: ZulState, id: StringName) -> void:
	var topic := "job_wait"
	var giver: StringName = Data.QUESTS[id]["giver"]
	if book.stage_of(id) == QuestLog.Stage.RESTING:
		topic = "job_rest"
	elif book.stage_of(id) == QuestLog.Stage.FREE and life.residents.is_enemy(zul, giver):
		topic = "angry"
	elif book.stage_of(id) == QuestLog.Stage.FREE:
		topic = "job_offer"
		var place := randi() % Data.HEN_PLACES.size() if id == &"hen" else 0
		book.take(id, place)
		send_quest(id)
		if id == &"hen":
			hen.place_at(Data.HEN_PLACES[place][0])
			_send_hen()
	else:
		if id == &"hen" and hen_holder == peer:
			book.do_step(id, 0)
		if book.pay(id, zul, life.events.today.job_bonus()):
			topic = "job_done"
			var bonus := life.residents.bonus_for(zul, giver, Data.QUESTS[id]["money"])
			if bonus > 0:
				zul.add_money(bonus)
				life.tell(peer, { "a": "note", "t": "Za starą znajomość jest dopłata." })
			zul.change_opinion(giver, 1)
			if id == &"hen":
				hen_holder = 0
				_send_hen()
			send_quest(id)
			zul.note_deed("jobs")
			life.broadcast({ "a": "q_paid", "q": id, "o": peer })
	var npc: Npc = _npcs[Data.QUESTS[id]["giver"]]
	life.tell(peer, { "a": "line", "w": npc.display_name, "t": npc.say(topic) })


func _chop(peer: int, player: Player, zul: ZulState) -> void:
	if book.stage_of(&"wood") != QuestLog.Stage.ACTIVE or not _near(player, Data.WOOD_BLOCK) or GameClock.now() < float(_next_chop.get(peer, 0.0)):
		return
	_next_chop[peer] = GameClock.now() + CHOP_SECONDS
	var hit := randf() >= zul.sway() * DRUNK_MISS
	if hit:
		book.do_step(&"wood", book.progress_of(&"wood"))
		send_quest(&"wood")
	else:
		life.tell(peer, { "a": "note", "t": "Pudło! Pieniek stoi, tylko ty się kiwasz." })
	life.broadcast({ "a": "q_chop", "o": peer, "h": hit })


## Niosacy sie przewrocil.
func lose_hen() -> void:
	if hen_holder != 0:
		_drop_hen()


## U gospodarza: kopnieta kura odlatuje w te strone. Falsz, gdy nie ma jej akurat na wolnosci.
func kick_hen(way: Vector3) -> bool:
	if not _hen_is_loose():
		return false
	hen.launch(way)
	life.broadcast({ "a": "kick_hen", "p": hen.spot })
	return true


## Kura wyrywa sie tam, gdzie stal niosacy.
func _drop_hen() -> void:
	var player := life.world.player_of(hen_holder)
	var point := player.global_position if player != null else hen.global_position
	hen_holder = 0
	hen.place_at(Vector3(point.x, 0, point.z))
	_send_hen()


func send_quest(id: StringName) -> void:
	life.broadcast(_quest_message(id))


func _quest_message(id: StringName) -> Dictionary:
	return { "a": "q_state", "q": id, "s": book.to_dict(id) }


func _send_hen() -> void:
	life.broadcast(_hen_message())


func _hen_message() -> Dictionary:
	return { "a": "q_hen", "h": hen_holder, "p": hen.spot, "y": hen.facing }


## Gospodarz bierze wszystkie fuchy naraz, do zrzutow ekranu.
func take_all() -> void:
	for id: StringName in Data.QUESTS:
		_talk(Net.local_id(), life.local_zul(), id)


# --- U wszystkich -------------------------------------------------------------

## Wzieta fucha zostaje wzieta. Niesiona kura wraca na swoje miejsce.
func saved() -> Dictionary:
	var stages := {}
	for id: StringName in Data.QUESTS:
		stages[id] = book.to_dict(id)
	return { "stages": stages }


func restore(data: Dictionary) -> void:
	for id: StringName in data.stages:
		book.from_dict(id, data.stages[id])
	_refresh()


func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for id: StringName in Data.QUESTS:
		messages.append(_quest_message(id))
	messages.append(_hen_message())
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"q_state":
			book.from_dict(StringName(message.q), message.s)
			_refresh()
		"q_hen":
			hen_holder = int(message.h)
			hen.place_at(message.p, message.y)
			_refresh()
		"kick_hen":
			hen.hop()
		"q_chop":
			var player := life.world.player_of(int(message.o))
			if player != null:
				player.play_action(CHOP_ANIMATION, CHOP_SECONDS)
		"q_paid":
			if int(message.o) != Net.local_id():
				life.subtitle.emit("", tr("%s zgarnia zapłatę: %s") % [_player_name(int(message.o)), reward_text(message.q)])


## Spozniony pakiet nie moze ruszyc kury, ktora ktos juz niesie albo ktora wrocila do domu.
func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "hen" and _hen_is_loose():
		hen.spot = pos
		hen.facing = yaw


## Kura jest we wsi, gdy trzeba ja zlapac, a po odprowadzeniu siedzi przez jakis czas u pani Haliny.
func _refresh() -> void:
	var stage := book.stage_of(&"hen")
	hen.visible = stage == QuestLog.Stage.ACTIVE or stage == QuestLog.Stage.RESTING
	if stage == QuestLog.Stage.RESTING:
		var home: Node3D = _npcs[&"halina"]
		hen.place_at(home.global_position + home.global_basis * Vector3(0.9, 0, 0.5), home.global_rotation.y)
