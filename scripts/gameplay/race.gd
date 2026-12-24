class_name Race
extends LifeModule
## Wyscigi wozkow glowna droga: zapisy przy tablicy (stawka wspolna), odliczanie i sprint do mety przy
## wschodnim koncu wsi. Wozek sie rozpedza, dopoki nikt w nic nie wjedzie, wiec wygrywa ten, kto jedzie prosto.
## Samemu tez mozna: wtedy jedzie sie z rekordem wsi, a stawka wraca, gdy sie go pobije.
## Wiadomosci: prosba "race" (zapis), stan "race" (faza "s", kto "r", sekundy "t"), wynik "race_end".

const B := preload("res://scripts/village/builder.gd")

enum Phase { IDLE, SIGNUP, RUN }

const START := Vector3(-46, 0, 0)
const FINISH_X := 44.0
const BOARD := Vector3(-47.2, 0, 4.2)
const START_RADIUS := 6.0
const STAKE := 500
const SIGNUP_SECONDS := 12.0
const RUN_SECONDS := 60.0
const ROAD_HALF := 4.5
const START_RECORD := 21.0
## O tyle szybciej jedzie rozpedzony wozek i po tylu sekundach.
const TOP_BOOST := 0.55
const BOOST_SECONDS := 6.0

var phase := Phase.IDLE
var racers: Array[int] = []
var record := START_RECORD

var _left := 0.0
var _pot := 0
var _count := 0
var _boost := 0.0
var _board_text: Label3D


func _ready() -> void:
	process_physics_priority = 13
	var board := B.group(self, "Board", BOARD, 180.0)
	for x: float in [-0.8, 0.8]:
		B.box(board, Vector3(0.08, 2.0, 0.08), Vector3(x, 0, 0), Color("7a5a3a"), false)
	B.box(board, Vector3(1.9, 1.05, 0.05), Vector3(0, 1.0, 0), Color("ece7da"), false)
	B.sign_text(board, "WIELKI WYŚCIG WÓZKÓW", Vector3(0, 1.85, 0.04), 0.19, Color("b3282d"))
	_board_text = B.sign_text(board, "", Vector3(0, 1.4, 0.04), 0.17, Color("2b2b2b"))
	_board_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for x: float in [START.x + 1.5, FINISH_X]:
		for i in 12:
			for row in 2:
				B.box(self, Vector3(0.5, 0.025, 0.5), Vector3(x + row * 0.5, 0, -2.75 + i * 0.5), Color("ece7da") if (i + row) % 2 else Color("26262a"), false)
	for z: float in [-3.6, 3.6]:
		B.box(self, Vector3(0.1, 3.4, 0.1), Vector3(FINISH_X + 0.3, 0, z), Color("7a5a3a"), false)
	B.box(self, Vector3(0.06, 0.6, 7.2), Vector3(FINISH_X + 0.3, 2.9, 0), Color("ece7da"), false)
	var banner := B.group(self, "Banner", Vector3(FINISH_X + 0.26, 0, 0), -90.0)
	B.sign_text(banner, "META, CZYLI KONIEC", Vector3(0, 3.2, 0), 0.4, Color("b3282d"))


func _process(_delta: float) -> void:
	match phase:
		Phase.IDLE:
			_board_text.text = tr("Stawka %s\nRekord wsi: %.1f s") % [Catalog.format_money(STAKE), record]
		Phase.SIGNUP:
			_board_text.text = tr("Zapisanych: %d\nStart za %d s") % [racers.size(), ceili(_left)]
		Phase.RUN:
			_board_text.text = tr("Wyścig trwa!\n%.1f s") % (RUN_SECONDS - _left)


func is_racing(peer: int) -> bool:
	return phase == Phase.RUN and racers.has(peer)


## Mnoznik predkosci lokalnego gracza (Life). Rosnie w jezdzie, a spada po kazdym zderzeniu.
func speed_boost() -> float:
	return 1.0 + TOP_BOOST * _boost


func _physics_process(delta: float) -> void:
	if not life.is_authority():
		_left = maxf(_left - delta, 0.0)
	var player := life.world.local_player()
	if player == null or not is_racing(Net.local_id()):
		_boost = 0.0
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if speed < Player.SPEED * player.speed_scale * 0.6:
		_boost = maxf(_boost - delta * 1.5, 0.0)
	else:
		_boost = minf(_boost + delta / BOOST_SECONDS, 1.0)


# --- Zapisy --------------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	if phase == Phase.RUN or racers.has(Net.local_id()):
		return []
	return [{ "type": "race", "point": BOARD + Vector3.UP * 1.5, "reach": Life.TALK_REACH, "size": 0.9 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Zapisz się na wyścig (%s)") % Catalog.format_money(STAKE) if life.local_zul().cart else tr("Na wyścig trzeba mieć wózek")


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "race" })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "race":
		return false
	if phase == Phase.RUN or racers.has(peer) or not zul.cart or not zul.can_act() or player.global_position.distance_to(BOARD) > Life.HOST_REACH:
		return true
	if zul.money < STAKE:
		life.tell(peer, { "a": "note", "t": "Nie masz na stawkę. Sława też kosztuje." })
		return true
	zul.add_money(-STAKE)
	_pot += STAKE
	var signed := racers.duplicate()
	signed.append(peer)
	if phase == Phase.IDLE:
		_left = SIGNUP_SECONDS
		_count = 4
		life.broadcast({ "a": "note", "t": "Wyścig wózków! Zapisy przy tablicy na zachodnim końcu drogi, start za chwilę." })
	_send(Phase.SIGNUP, signed)
	return true


# --- Gospodarz ------------------------------------------------------------------------------

func host_tick(delta: float) -> void:
	if phase == Phase.IDLE:
		return
	_left -= delta
	for peer: int in racers.duplicate():
		var zul := life.zul_of(peer)
		if zul == null or not zul.cart or not zul.can_act() or life.world.player_of(peer) == null:
			var rest := racers.duplicate()
			rest.erase(peer)
			_send(phase, rest)
	if racers.is_empty():
		_finish(0)
		return
	if phase == Phase.SIGNUP:
		_count_in()
		return
	for peer: int in racers:
		var at := life.world.player_of(peer).global_position
		if at.x >= FINISH_X and absf(at.z) <= ROAD_HALF:
			_finish(peer)
			return
	if _left <= 0.0:
		_finish(0)


func _count_in() -> void:
	if _left <= 0.0:
		var ready_ones: Array[int] = []
		for peer: int in racers:
			if life.world.player_of(peer).global_position.distance_to(START) <= START_RADIUS:
				ready_ones.append(peer)
			else:
				life.tell(peer, { "a": "note", "t": "Falstart w drugą stronę: nie było cię na linii." })
		_left = RUN_SECONDS
		_send(Phase.RUN, ready_ones)
		_tell_racers("START! Pchaj, ile sił!")
	elif ceili(_left) < _count and ceili(_left) <= 3:
		_count = ceili(_left)
		_tell_racers(["", "Jeden...", "Dwa...", "Trzy..."][_count])


func _tell_racers(text: String) -> void:
	for peer: int in racers:
		life.tell(peer, { "a": "note", "t": text })


func _finish(winner: int) -> void:
	var seconds := RUN_SECONDS - _left
	var alone := _pot <= STAKE
	var prize := 0
	if winner != 0 and (not alone or seconds < record):
		prize = _pot
		life.zul_of(winner).add_money(prize)
		life.wardrobe.give(winner)
		life.send_zul(winner)
	var best := minf(record, seconds) if winner != 0 else record
	life.broadcast({ "a": "race_end", "w": winner, "n": prize, "t": seconds, "r": best })
	_pot = 0
	var nobody: Array[int] = []
	_send(Phase.IDLE, nobody)


func _send(new_phase: Phase, who: Array) -> void:
	life.broadcast({ "a": "race", "s": new_phase, "r": who, "t": _left, "b": record })


# --- U wszystkich ---------------------------------------------------------------------------

## Zostaje rekord wsi.
func saved() -> Dictionary:
	return { "record": record }


func restore(data: Dictionary) -> void:
	record = float(data.record)


func sync_messages() -> Array[Dictionary]:
	return [{ "a": "race", "s": phase, "r": Array(racers), "t": _left, "b": record }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"race":
			phase = int(message.s) as Phase
			racers.assign(message.r)
			_left = float(message.t)
			record = float(message.b)
		"race_end":
			var beaten := float(message.r) < record
			record = float(message.r)
			var winner := int(message.w)
			if winner == 0:
				life.subtitle.emit("", "Wyścig bez zwycięzcy. Stawka przepadła na cele statutowe.")
			elif int(message.n) == 0:
				life.subtitle.emit("", tr("%s: %.1f s. Rekord wsi dalej stoi.") % [Net.players.get(winner, {}).get("name", ""), float(message.t)])
			else:
				life.subtitle.emit("", (tr("%s wygrywa w %.1f s i bije rekord! Nagroda: %s") if beaten else tr("%s wygrywa w %.1f s! Nagroda: %s"))
					% [Net.players.get(winner, {}).get("name", ""), float(message.t), Catalog.format_money(int(message.n))])
