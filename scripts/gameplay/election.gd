class_name Election
extends LifeModule
## Wybory na soltysa. Zglasza sie przy tablicy wyborczej, a potem przez kilka dni cala ekipa rozdaje kielbase
## i przewraca tabliczki soltysa. Glosowanie jest w ostatnia noc kampanii, a kto wygra, wybiera jedno prawo na trzy dni.
## Zasady i liczby sa w ElectionRules, ekran w ElectionMenu.
## Wiadomosci: prosby "elect_join", "elect_sausage" (komu "n"), "elect_sign" (tabliczka "i") i "elect_law" (prawo "l"),
## stan "elect" (faza "s", kandydat "n", dzien konca "d", poparcie "p", prawo "l", stojace tabliczki "x")
## i "elect_result" (kto "n", glosy "v", czy wygral "w").

const B := preload("res://scripts/village/builder.gd")
const Rules := preload("res://scripts/gameplay/election_rules.gd")

enum Phase { IDLE, CAMPAIGN, TERM }

signal board_opened
signal changed
## Glosy policzone: kandydat, jego glosy, czy wygral.
signal counted(who: String, votes: int, won: bool)

const BOARD := Vector3(31.6, 0, -4.3)
const SIGNS: Array[Vector3] = [Vector3(-27, 0, 4.9), Vector3(-13.5, 0, -4.9), Vector3(12.5, 0, -4.9), Vector3(37, 0, 4.9), Vector3(47, 0, -4.9)]
const SIGN_REACH := 2.8
const THANKS: Array[String] = [
	"Program wyborczy krótki, ale treściwy. Popieram.",
	"Dobra ta demokracja. Z czosnkiem?",
	"Ja się nie dam kupić. Ale zjeść mogę.",
	"Sołtys dał czajnik. Ale kiełbasa też robi wrażenie.",
]
const FULL := "Kolejna? Dziś już ledwo na ten program patrzę."
const REFUSAL := "Od ciebie to ja nawet kiełbasy nie wezmę."

var phase := Phase.IDLE
var candidate := ""
## Kampania: dzien, po ktorym jest glosowanie. Rzady: ostatni dzien rzadow.
var last_day := 0
var support := {}
var law := &""
var signs: Array[bool] = [false, false, false, false, false]

var _models: Array[Node3D] = []
var _text: Label3D
## Ile kto dzis dostal, tylko u gospodarza.
var _eaten := {}


func _ready() -> void:
	var board := B.group(self, "Board", BOARD)
	for x: float in [-0.75, 0.75]:
		B.box(board, Vector3(0.1, 2.0, 0.1), Vector3(x, 0, 0), Color("7a5a3a"))
	B.box(board, Vector3(1.7, 1.05, 0.06), Vector3(0, 0.95, 0), Color("f3e9c4"), false)
	B.sign_text(board, "WYBORY NA SOŁTYSA", Vector3(0, 1.84, 0.05), 0.2, Color("b3282d"))
	_text = B.sign_text(board, "", Vector3(0, 1.38, 0.05), 0.15, Color("2b2b2b"))
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for i in SIGNS.size():
		var stake := B.model(self, "props/stake_sign", SIGNS[i], 180.0 if SIGNS[i].z > 0.0 else 0.0)
		B.sign_text(stake, "GŁOSUJ NA", Vector3(0, 0.9, 0.03), 0.13, Color("2b2b2b"))
		B.sign_text(stake, "BOGDANA", Vector3(0, 0.75, 0.03), 0.18, Color("2b4a80"))
		_models.append(stake)
	_show()


func _exit_tree() -> void:
	DayRules.flask_rate = 1.0


## Czy to prawo teraz obowiazuje.
func has_law(id: StringName) -> bool:
	return phase == Phase.TERM and law == id


func votes() -> int:
	return Rules.votes_for(support)


# --- Lokalny gracz -------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = [{ "type": "elect_board", "point": BOARD + Vector3.UP * 1.4, "reach": Life.TALK_REACH, "size": 0.8 }]
	if phase != Phase.CAMPAIGN:
		return found
	for i in SIGNS.size():
		if signs[i]:
			found.append({ "type": "elect_sign", "index": i, "point": SIGNS[i] + Vector3.UP * 0.7, "reach": SIGN_REACH, "size": 0.5 })
	if life.local_zul().products.get(&"sausage", 0) > 0:
		for id: StringName in Rules.HOUSEHOLDS:
			var npc := life.gestures.npc_of(id)
			if npc != null:
				# Nizej niz rozmowa: kielbase podaje sie do reki.
				found.append({ "type": "elect_sausage", "npc": id, "point": npc.global_position + Vector3.UP * 0.8, "reach": Life.TALK_REACH, "size": 0.5 })
	return found


func hint_for(target: Dictionary) -> String:
	match String(target.type):
		"elect_board":
			return tr("Wybory na sołtysa")
		"elect_sign":
			return tr("Przewróć tabliczkę sołtysa")
	return tr("Wręcz kiełbasę wyborczą (poparcie %d%%)") % int(support.get(target.npc, 0.0))


func use_target(target: Dictionary) -> void:
	match String(target.type):
		"elect_board":
			board_opened.emit()
		"elect_sign":
			life.request({ "a": "elect_sign", "i": target.index })
		"elect_sausage":
			life.request({ "a": "elect_sausage", "n": target.npc })


# --- Gospodarz -----------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"elect_join":
			if phase == Phase.IDLE and _at_board(player, zul):
				_join(peer, zul)
		"elect_sausage":
			var id := StringName(message.get("n", ""))
			var npc := life.gestures.npc_of(id) if Rules.HOUSEHOLDS.has(id) else null
			if phase == Phase.CAMPAIGN and npc != null and life.near(player, npc):
				_feed(peer, zul, npc)
		"elect_sign":
			var index := int(message.get("i", -1))
			if phase == Phase.CAMPAIGN and index >= 0 and index < signs.size() and signs[index] and zul.can_act() and player.global_position.distance_to(SIGNS[index]) <= Life.HOST_REACH:
				_drop_sign(index)
				life.residents.saw_crime(peer)
		"elect_law":
			var wanted := StringName(message.get("l", ""))
			if phase == Phase.TERM and law == &"" and Rules.LAWS.has(wanted) and zul.can_act():
				law = wanted
				_send()
				life.broadcast({ "a": "elect_decree" })
		_:
			return false
	return true


func _drop_sign(index: int) -> void:
	signs[index] = false
	for id: StringName in Rules.HOUSEHOLDS:
		support[id] = minf(float(support.get(id, 0.0)) + Rules.SIGN_GAIN, 100.0)
	_send()


## Koza zjada tabliczke, przy ktorej stoi. O to nikt nie ma pretensji.
func goat_eats_sign(point: Vector3) -> bool:
	if phase != Phase.CAMPAIGN:
		return false
	for i in SIGNS.size():
		if signs[i] and SIGNS[i].distance_to(point) < SIGN_REACH:
			_drop_sign(i)
			return true
	return false


func _at_board(player: Player, zul: ZulState) -> bool:
	return zul.can_act() and player.global_position.distance_to(BOARD) <= Life.HOST_REACH


func _join(peer: int, zul: ZulState) -> void:
	if zul.money < Rules.FEE:
		life.tell(peer, { "a": "note", "t": "Komitet wyborczy kosztuje, a w kieszeni pusto. Demokracja nie jest dla każdego." })
		return
	zul.add_money(-Rules.FEE)
	candidate = String(Net.players[peer].name)
	phase = Phase.CAMPAIGN
	last_day = life.day + Rules.CAMPAIGN_DAYS - 1
	law = &""
	_eaten.clear()
	support = {}
	for id: StringName in Rules.HOUSEHOLDS:
		support[id] = Rules.start_support(int(zul.opinion.get(id, 0)))
	signs.fill(true)
	_send()
	life.broadcast({ "a": "elect_start", "n": candidate })


## Liczy sie opinia tego, kto daje. Kielbasa od wroga nie smakuje.
func _feed(peer: int, zul: ZulState, npc: Npc) -> void:
	var id := npc.npc_id
	var today := int(_eaten.get(id, 0))
	var gain := Rules.gain(int(zul.opinion.get(id, 0)), today)
	if gain <= 0.0:
		life.tell(peer, { "a": "line", "w": npc.display_name, "t": REFUSAL })
		return
	if not zul.take_products({ &"sausage": 1 }):
		return
	_eaten[id] = today + 1
	support[id] = minf(float(support.get(id, 0.0)) + gain, 100.0)
	_send()
	life.tell(peer, { "a": "line", "w": npc.display_name, "t": FULL if today >= 4 else THANKS.pick_random() })


## Wola to DayCycle, zanim zacznie sie nowy dzien.
func before_night() -> void:
	match phase:
		Phase.CAMPAIGN:
			if life.day >= last_day:
				_count()
				return
			for id: StringName in support:
				support[id] *= Rules.NIGHT_KEEPS
			signs.fill(true)
		Phase.TERM:
			if life.day < last_day:
				return
			phase = Phase.IDLE
			law = &""
			candidate = ""
		_:
			return
	_eaten.clear()
	_send()


func _count() -> void:
	var mine := votes()
	var won := mine >= Rules.needed()
	life.broadcast({ "a": "elect_result", "n": candidate, "v": mine, "w": won })
	phase = Phase.TERM if won else Phase.IDLE
	last_day = life.day + Rules.TERM_DAYS
	support = {}
	signs.fill(false)
	_eaten.clear()
	if not won:
		candidate = ""
	_send()


func _send() -> void:
	life.broadcast(_message())


func _message() -> Dictionary:
	return { "a": "elect", "s": phase, "n": candidate, "d": last_day, "p": support.duplicate(), "l": law, "x": Array(signs) }


func saved() -> Dictionary:
	return _message()


# --- U wszystkich --------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"elect":
			phase = int(message.s) as Phase
			candidate = String(message.n)
			last_day = int(message.d)
			support = (message.p as Dictionary).duplicate()
			law = StringName(message.l)
			signs.assign((message.x as Array).duplicate())
			DayRules.flask_rate = Rules.FLASK_RATE if has_law(&"flask") else 1.0
			_show()
			changed.emit()
		"elect_start":
			life.subtitle.emit("", tr("%s startuje na sołtysa! Rozdawajcie kiełbasę wyborczą i przewracajcie tabliczki.") % String(message.n))
		"elect_decree":
			life.subtitle.emit("", tr("Nowe prawo we wsi: %s. %s") % [tr(Rules.LAWS[law]["title"]), tr(Rules.LAWS[law]["about"])])
		"elect_result":
			counted.emit(String(message.n), int(message.v), bool(message.w))


func _show() -> void:
	for i in _models.size():
		# Przewrocona lezy do rana.
		_models[i].visible = phase == Phase.CAMPAIGN
		_models[i].rotation.x = 0.0 if signs[i] else -1.45


func _process(_delta: float) -> void:
	match phase:
		Phase.CAMPAIGN:
			_text.text = "%s\n%s" % [candidate, tr("%d głosów, potrzeba %d") % [votes(), Rules.needed()]]
		Phase.TERM:
			_text.text = "%s\n%s" % [tr("Sołtys: %s") % candidate, tr(Rules.LAWS[law]["title"]) if law != &"" else tr("Czeka na nowe prawo")]
		_:
			_text.text = tr("Sołtys: %s") % "Bogdan" + "\n" + tr("Brak chętnych na jego miejsce")
