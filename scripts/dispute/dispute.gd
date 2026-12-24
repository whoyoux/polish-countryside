class_name Dispute
extends LifeModule
## Klotnia o puszki: gracz staje z drugim twarza w twarz i proponuje gre. Gdy tamten sie zgodzi, obaj wykladaja
## po tyle samo puszek, a na skrzynce po piwie rozstrzygaja je kosci albo karty. Rzut widza wszyscy dookola.
## Losuje i liczy tylko gospodarz. Kazdy dostaje swoj widok, wiec w wiadomosciach nie ma cudzych kart.
## Wiadomosci:
## - prosby: "dispute" (gracz "o", gra "g", stawka "n"), "dispute_yes", "dispute_no", "dispute_act" (ruch "x"),
## - "dispute_ask": propozycja od "f" do "t" (tylko dla nich dwoch), a z "f" rownym 0 koniec propozycji,
## - "dispute_game": stol "k", gracze "p", stawka "n", przeprosiny "e", puszki "c", miejsce "at" i widok "v" (TableGame.view),
## - "dispute_end": stol znika.

const TableGame := preload("res://scripts/dispute/table_game.gd")
const Dice := preload("res://scripts/dispute/dice.gd")
const Cards := preload("res://scripts/dispute/cards.gd")
const Table := preload("res://scripts/dispute/dispute_table.gd")

const GAMES := { &"dice": Dice, &"cards": Cards }
const STAKES: Array[int] = [1, 3, 5]
## Klawisze ruchow, w kolejnosci z TableGame.actions().
const KEYS: Array[String] = ["interact", "use", "alt_use"]
const ASK_SECONDS := 15.0
const ASK_DISTANCE := 6.0
## Po odmowie ten sam gracz musi chwile poczekac, zanim zapyta znowu.
const SULK_SECONDS := 15.0
## Komu ktos zgarnie puszke tuz przed nosem, ten dostaje podpowiedz, ale nie co chwile.
const NOSE_DISTANCE := 4.5
const NOSE_SECONDS := 45.0
const TURN_SECONDS := 0.6
## Tak daleko slychac, kto wygral.
const HEAR_DISTANCE := 14.0

## Lokalny gracz chce sie poklocic z tym graczem: czas na wybor gry i stawki.
signal wanted(peer: int)
## Ktos proponuje gre lokalnemu graczowi.
signal asked

## Propozycja, w ktorej bierze udzial lokalny gracz: { f, t, g, n, left } albo pusto.
var ask := {}
## Trwajace gry, u wszystkich: numer stolu -> { p, g, n, at, yaw, v }. Numer to gracz, ktory zaczal klotnie.
var games := {}

var _tables := {}
var _turn_left := 0.0
# Tylko u gospodarza.
## Pytany gracz -> { f, g, n, left }.
var _asks := {}
## Numer stolu -> { game, stakes, sent, paid }.
var _host := {}
var _sulk := {}
var _nose := {}


func _ready() -> void:
	# Po Life, zeby klikniecie nie zostalo uzyte dwa razy.
	process_physics_priority = 11


func is_busy(peer: int) -> bool:
	return table_of(peer) != 0


## Numer stolu, przy ktorym siedzi gracz, albo 0.
func table_of(peer: int) -> int:
	for key: int in games:
		if peer in games[key].p:
			return key
	return 0


func name_of(peer: int) -> String:
	return String(Net.players.get(peer, {}).get("name", ""))


## Kto oskarzyl niewinnego, oddaje tyle puszek na przeprosiny.
static func apology(stake: int) -> int:
	return ceili(stake / 2.0)


# --- Propozycja ---------------------------------------------------------------

## Celem jest twarz, bo reklamowka przy nogach to kradziez (Theft), a rece to flaszka (DayCycle).
func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var me := Net.local_id()
	for player: Player in life.world.players():
		var peer := player.peer_id
		if player.is_local or not _can_play(peer, 1):
			continue
		var answering: bool = ask.get("f", 0) == peer and ask.get("t", 0) == me
		if answering or (ask.is_empty() and _can_play(me, 1)):
			found.append({ "type": "dispute_yes" if answering else "dispute", "peer": peer,
				"point": player.global_position + Vector3.UP * player.head.position.y, "reach": Life.TALK_REACH, "size": 0.35 })
	return found


func hint_for(target: Dictionary) -> String:
	return tr("Dobra, gramy!") if target.type == "dispute_yes" else tr("Pokłóć się o puszki: %s") % name_of(target.peer)


func use_target(target: Dictionary) -> void:
	if target.type == "dispute_yes":
		life.request({ "a": "dispute_yes" })
	else:
		wanted.emit(target.peer)


func _can_play(peer: int, stake: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and zul.can_act() and not life.is_busy(peer) and zul.empties_count() >= stake


# --- Lokalny gracz ------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not ask.is_empty():
		ask.left -= delta
	for key: int in games:
		games[key].v.l = maxf(games[key].v.l - delta, 0.0)
	var player := life.world.local_player()
	if player == null or not player.has_control():
		return
	var game: Dictionary = games.get(table_of(player.peer_id), {})
	if game.is_empty():
		if ask.get("t", 0) == player.peer_id and player.items.held_by(player.peer_id) == null and Input.is_action_just_pressed("alt_use"):
			life.request({ "a": "dispute_no" })
		return
	if _turn_left > 0.0:
		_turn_left -= delta
		_look_at_table(player, game.at, delta)
	var actions: Array = game.v.x
	for i in actions.size():
		if Input.is_action_just_pressed(KEYS[i]):
			life.request({ "a": "dispute_act", "x": actions[i] })
			return


func _look_at_table(player: Player, at: Vector3, delta: float) -> void:
	var to := at + Vector3.UP * 0.75 - (player.global_position + Vector3.UP * player.head.position.y)
	var weight := 1.0 - exp(-8.0 * delta)
	player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), weight)
	player.pitch = lerpf(player.pitch, atan2(to.y, Vector2(to.x, to.z).length()), weight)


# --- Gospodarz ----------------------------------------------------------------

func handle(peer: int, player: Player, _zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"collect":
			_notice_collected(peer, player, int(message.get("i", -1)))
			return false
		"dispute":
			_propose(peer, int(message.get("o", 0)), StringName(message.get("g", "")), int(message.get("n", 0)))
		"dispute_yes":
			_accept(peer)
		"dispute_no":
			if _asks.has(peer):
				_sulk[_asks[peer].f] = SULK_SECONDS
				_cancel(peer, "Nie to nie. Obejdzie się bez kłótni.")
		"dispute_act":
			var key := table_of(peer)
			if _host.has(key):
				_host[key].game.act(games[key].p.find(peer), StringName(message.get("x", "")))
		_:
			return false
	return true


## Komus obok wlasnie sprzatnieto puszke sprzed nosa: dobry powod do klotni.
func _notice_collected(peer: int, player: Player, index: int) -> void:
	if index < 0 or index >= life.spots.size() or life.spots[index] == &"" or not life.near(player, life.spot_nodes[index]) or not _can_play(peer, 1):
		return
	for other: Player in life.world.players():
		var id := other.peer_id
		if id != peer and not _nose.has(id) and _can_play(id, 1) and other.global_position.distance_to(life.spot_nodes[index].global_position) < NOSE_DISTANCE:
			_nose[id] = NOSE_SECONDS
			life.tell(id, { "a": "note", "t": "Puszka sprzed nosa! Spójrz w oczy i się pokłóć." })


func _propose(from: int, to: int, game: StringName, stake: int) -> void:
	if from == to or not GAMES.has(game) or not stake in STAKES or not _close(from, to):
		return
	var problem := ""
	if _sulk.has(from):
		problem = "Dopiero co była odmowa. Daj ochłonąć."
	elif not _can_play(from, stake) or not _can_play(to, stake):
		problem = "Ktoś z was nie ma tylu puszek albo ma ręce zajęte."
	elif _asks.has(to) or _asks.has(from) or _asks.values().any(func(other: Dictionary) -> bool: return other.f == from or other.f == to):
		problem = "Jedna kłótnia naraz."
	if not problem.is_empty():
		life.tell(from, { "a": "note", "t": problem })
		return
	_asks[to] = { "f": from, "g": game, "n": stake, "left": ASK_SECONDS }
	for peer: int in [from, to]:
		life.tell(peer, { "a": "dispute_ask", "f": from, "t": to, "g": game, "n": stake, "left": ASK_SECONDS })


func _close(first: int, second: int) -> bool:
	var a := life.world.player_of(first)
	var b := life.world.player_of(second)
	return a != null and b != null and a.global_position.distance_to(b.global_position) <= ASK_DISTANCE


func _cancel(to: int, note := "") -> void:
	var from: int = _asks[to].f
	_asks.erase(to)
	for peer: int in [from, to]:
		if life.zul_of(peer) != null:
			life.tell(peer, { "a": "dispute_ask", "f": 0 })
	if not note.is_empty() and life.zul_of(from) != null:
		life.tell(from, { "a": "note", "t": note })


func _accept(to: int) -> void:
	if not _asks.has(to):
		return
	var offer: Dictionary = _asks[to]
	_cancel(to)
	if _can_play(offer.f, offer.n) and _can_play(to, offer.n) and _close(offer.f, to):
		start(offer.f, to, offer.g, offer.n)


func start(first: int, second: int, game_name: StringName, stake: int, game_seed := 0) -> void:
	var game: TableGame = GAMES[game_name].new(game_seed)
	# Puszki leza na stole, wiec nikt ich w tym czasie nie ukradnie ani nie sprzeda.
	var stakes := [life.zul_of(first).remove_empties(stake), life.zul_of(second).remove_empties(stake)]
	if game is Cards:
		for side in 2:
			game.can_accuse[side] = life.zul_of([first, second][side]).empties_count() > 0
	var a := life.world.player_of(first).global_position
	var b := life.world.player_of(second).global_position
	var kinds: Array[StringName] = []
	for part: Dictionary in stakes:
		for kind: StringName in part:
			for i: int in part[kind]:
				kinds.append(kind)
	games[first] = { "p": [first, second], "g": game_name, "n": stake, "e": 0, "c": kinds, "v": game.view(TableGame.NOBODY),
		"at": Vector3((a.x + b.x) / 2.0, minf(a.y, b.y), (a.z + b.z) / 2.0), "yaw": atan2(b.x - a.x, b.z - a.z) }
	_host[first] = { "game": game, "stakes": stakes, "sent": -1, "paid": false }
	life.send_zul(first)
	life.send_zul(second)
	_send_views(first)


func host_tick(delta: float) -> void:
	for times: Dictionary in [_sulk, _nose]:
		for peer: int in times.keys():
			times[peer] -= delta
			if times[peer] <= 0.0:
				times.erase(peer)
	for to: int in _asks.keys():
		var offer: Dictionary = _asks[to]
		offer.left -= delta
		if not _can_play(offer.f, offer.n) or not _can_play(to, offer.n) or not _close(offer.f, to):
			_cancel(to, "Kłótnia rozeszła się po kościach.")
		elif offer.left <= 0.0:
			_cancel(to, "Cisza. Nikt się nie przyznaje do tych puszek.")
	for key: int in _host.keys():
		_tick_game(key, delta)


func _tick_game(key: int, delta: float) -> void:
	var table: Dictionary = _host[key]
	var game: TableGame = table.game
	game.tick(delta)
	if game.phase != TableGame.Phase.RESULT or game.winner == TableGame.NOBODY:
		for side in 2:
			var zul := life.zul_of(games[key].p[side])
			if zul == null or not zul.can_act():
				game.forfeit(side)
				break
	if game.phase == TableGame.Phase.RESULT and game.winner != TableGame.NOBODY and not table.paid:
		table.paid = true
		_pay(key)
	if game.is_over:
		_close_table(key)
	elif game.version != table.sent:
		_send_views(key)


func _pay(key: int) -> void:
	var table: Dictionary = _host[key]
	var game: TableGame = table.game
	var winner := life.zul_of(games[key].p[game.winner])
	var loser := life.zul_of(games[key].p[1 - game.winner])
	if winner == null:
		return
	if game.liar != TableGame.NOBODY and loser != null:
		var sorry := loser.remove_empties(apology(games[key].n))
		games[key].e = sorry.values().reduce(func(sum: int, amount: int) -> int: return sum + amount, 0)
		table.stakes.append(sorry)
	for part: Dictionary in table.stakes:
		var rest := winner.add_empties(part)
		# Co sie nie miesci w reklamowce, wraca do przegranego.
		if loser != null:
			loser.add_empties(rest)
	for peer: int in games[key].p:
		if life.zul_of(peer) != null:
			life.send_zul(peer)


func _send_views(key: int) -> void:
	_host[key].sent = _host[key].game.version
	# Swiezo policzone puszki maja dojsc przed wynikiem.
	for peer: int in life.zuls:
		life.tell(peer, _message(key, games[key].p.find(peer)))


func _message(key: int, side: int) -> Dictionary:
	var game: Dictionary = games[key]
	return { "a": "dispute_game", "k": key, "p": game.p, "g": game.g, "n": game.n, "e": game.e, "c": game.c, "at": game.at, "yaw": game.yaw,
		"v": _host[key].game.view(side) }


func _close_table(key: int) -> void:
	_host.erase(key)
	life.broadcast({ "a": "dispute_end", "k": key })


## Noca wszyscy zasneli nad stolem: kazdy bierze swoje.
func _call_off() -> void:
	for to: int in _asks.keys():
		_cancel(to)
	for key: int in _host.keys():
		if not _host[key].paid:
			for side in 2:
				var zul := life.zul_of(games[key].p[side])
				if zul != null:
					zul.add_empties(_host[key].stakes[side])
					life.send_zul(games[key].p[side])
		_close_table(key)


# --- U wszystkich -------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for key: int in _host:
		messages.append(_message(key, TableGame.NOBODY))
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"dispute_ask":
			ask = message.duplicate() if int(message.f) != 0 else {}
			if ask.get("t", 0) == Net.local_id():
				asked.emit()
		"dispute_game":
			_show_game(int(message.k), message)
		"dispute_end":
			games.erase(int(message.k))
			if _tables.has(int(message.k)):
				(_tables[int(message.k)] as Node).queue_free()
				_tables.erase(int(message.k))
		"night":
			if life.is_authority():
				_call_off()


func _show_game(key: int, message: Dictionary) -> void:
	var before: int = games[key].v.p if _tables.has(key) else -1
	games[key] = message
	var mine: bool = Net.local_id() in message.p
	if not _tables.has(key):
		var table := Table.new()
		_tables[key] = table
		add_child(table)
		table.global_position = message.at
		table.rotation.y = message.yaw
		table.set_up(message.g, message.c, [name_of(message.p[0]), name_of(message.p[1])], mine)
		if mine:
			_turn_left = TURN_SECONDS
	(_tables[key] as Table).show_view(message.v)
	if message.v.p == before:
		return
	match int(message.v.p):
		TableGame.Phase.DEAL:
			for peer: int in message.p:
				_animate(peer, "Interact", 1.2)
		TableGame.Phase.RESULT:
			_show_result(message, mine)


func _show_result(game: Dictionary, mine: bool) -> void:
	var winner: int = game.v.w
	if winner == TableGame.NOBODY:
		return
	_animate(game.p[winner], "Cheer", 2.5)
	_animate(game.p[1 - winner], "Hit_A", 0.8)
	var player := life.world.local_player()
	if not mine and player != null and player.global_position.distance_to(game.at) < HEAR_DISTANCE:
		life.subtitle.emit("", tr("%s wygrywa kłótnię i zgarnia puszki: %d") % [name_of(game.p[winner]), game.n * 2 + game.e])


func _animate(peer: int, animation: String, seconds: float) -> void:
	var player := life.world.player_of(peer)
	if player != null:
		player.play_action(animation, seconds)
