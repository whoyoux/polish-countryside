class_name Station
extends LifeModule
## Komisariat: pouczenia i izba wytrzezwien. Trzecie pouczenie jednego dnia zamyka gracza na 5 minut
## w celi, w ktorej nic nie moze robic. Kumpel moze go wykupic przy biurku.
## Dzielnicowy korzysta u gospodarza z dwoch funkcji: warn(gracz, powod) i lock_up(gracz).
## Jest tez okienko celi: kumple moga przez nie wyciagnac zamknietego, ale rzadko sie to udaje, a zgrzyt kraty
## czesto sciaga dzielnicowego. Gdy on to zobaczy, do izby ida wszyscy, ktorzy ciagneli.
## Wiadomosci: prosby "bail" (wykup gracza "o") i "cell_window" (ciagnij gracza "o"), stan "cell_window" (kogo "o", kto "h",
## ile jeszcze "t") i "cell_window_creak". Reszta idzie w stanie gracza (ZulState).

const Data := preload("res://scripts/npc/npc_data.gd")

const LINES := {
	&"zigzag": [
		"Pan idzie czy pan haftuje? Pouczam: chodnik jest prosty.",
		"Slalom bez nart i bez śniegu. Zapisuję pouczenie.",
		"Zygzak na prostej drodze. Pouczam, póki pana łapię wzrokiem.",
	],
	&"drinking": [
		"To w puszce to pewnie lemoniada? Pouczam lemoniadę i pana.",
		"Pod chmurką się nie pije. Nawet jak nie ma chmur.",
	],
	&"arrest": [
		"Trzecie pouczenie, komplet! Nagroda: pięć minut na pryczy.",
		"Dość tego pouczania. Pakuj się, izba stygnie.",
	],
	&"free": [
		"Wolny. Proszę nas ocenić, pięć gwiazdek mile widziane.",
		"Do widzenia. Znaczy, oby nie.",
	],
	&"asleep": [
		"Hotel pod chmurką zamknięty. Dobę dokończy pan u nas.",
		"Leżał na widoku, to zabrałem. Rower też bym zabrał.",
	],
	&"window": [
		"Wyciąganie osadzonych oknem? To proszę wejść drzwiami. Do środka!",
		"Kumpel chce na zewnątrz, a panowie do środka. Da się załatwić.",
	],
}
const CHECK_SECONDS := 0.5
const CELL_RADIUS := 3.2
## Okienko i miejsce pod nim, wzgledem srodka celi.
const WINDOW := Vector3(-2.45, 2.1, 0)
const UNDER_WINDOW := Vector3(-3.4, 0, 0)
const PULL_SECONDS := 8.0
const PULL_REST := 15.0
## Pod oknem trzeba stac do konca. Kto odejdzie dalej, ten puszcza.
const PULL_REACH := 3.4
const PULL_CHANCE := 0.07
## Kazdy nastepny ciagnacy pomaga o tyle.
const PULL_HELP := 0.03
## Jak czesto zgrzyt kraty sciaga dzielnicowego.
const HEARD_CHANCE := 0.6
const CREAK_SECONDS := 1.6
const PULL_ANIMATION := "Interact"

var _cell: Node3D
var _desk: Node3D
var _exit: Node3D
var _check_in := 0.0
## Kto siedzi w celi, tylko u gospodarza.
var _inside := {}
## Kogo ciagna przez okno (0 = nikogo), kto ciagnie i ile jeszcze sekund.
var pulled := 0
var pullers: Array[int] = []
var _pull_left := 0.0
var _pull_rest := 0.0
var _creak_in := 0.0


func _ready() -> void:
	_cell = life.in_village("station_cell")[0]
	_desk = life.in_village("station_desk")[0]
	_exit = life.in_village("station_exit")[0]


# --- Dla dzielnicowego, u gospodarza --------------------------------------------

## Pouczenie z powodem z LINES (&"zigzag" albo &"drinking"). Zwraca true, gdy to bylo trzecie
## i gracz wlasnie trafil do izby.
func warn(peer: int, reason := &"zigzag") -> bool:
	var zul := life.zul_of(peer)
	if zul == null or not zul.can_act() or life.is_busy(peer):
		return false
	if zul.warn():
		_put_in(peer)
		return true
	life.send_zul(peer)
	_says(peer, reason)
	return false


## Od razu do izby, bez pouczen. `topic` to powod z LINES.
func lock_up(peer: int, topic := &"arrest") -> void:
	var zul := life.zul_of(peer)
	if zul != null and not zul.is_out():
		zul.lock_up()
		_put_in(peer, topic)


func _put_in(peer: int, topic := &"arrest") -> void:
	_inside[peer] = true
	life.send_zul(peer)
	life.tell(peer, { "a": "move", "p": _place_in_cell(peer) })
	_says(peer, topic)


## Kazdy ma w celi swoje miejsce, zeby nie stali w sobie.
func _place_in_cell(peer: int) -> Vector3:
	var place := _inside.keys().find(peer) % 4
	return _cell.global_transform * Vector3((place % 2) * 0.9 - 0.4, 0.05, floorf(place / 2.0) * 0.9 - 0.4)


func _says(peer: int, topic: StringName) -> void:
	life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"officer"]["name"], "t": LINES[topic].pick_random() })


func host_tick(delta: float) -> void:
	_tick_window(delta)
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = CHECK_SECONDS
	for peer: int in life.zuls:
		var player := life.world.player_of(peer)
		if player == null:
			continue
		if life.zul_of(peer).is_jailed():
			_inside[peer] = true
			# Takze ten, kto wyszedl z gry i wrocil, zeby ominac odsiadke.
			if player.global_position.distance_to(_cell.global_position) > CELL_RADIUS:
				life.tell(peer, { "a": "move", "p": _place_in_cell(peer) })
		elif _inside.has(peer):
			_inside.erase(peer)
			life.send_zul(peer)
			life.tell(peer, { "a": "move", "p": _exit.global_position + Vector3.UP * 0.05 })
			_says(peer, &"free")
	for peer: int in _inside.keys():
		if not life.zuls.has(peer):
			_inside.erase(peer)


# --- Wykupienie kumpla ------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if not player.is_local and zul != null and zul.is_jailed():
			var found: Array[Dictionary] = [{ "type": "bail", "peer": player.peer_id, "point": _desk.global_transform * Vector3(0, 0.9, -0.8), "reach": Life.TALK_REACH, "size": 0.7 }]
			found.append({ "type": "cell_window", "peer": pulled if pulled != 0 else player.peer_id, "point": _cell.global_transform * WINDOW, "reach": Life.TALK_REACH, "size": 0.6 })
			return found
	return []


func hint_for(target: Dictionary) -> String:
	if target.type == "cell_window":
		if pullers.has(Net.local_id()):
			return tr("Ciągniesz! Nie odchodź (%d s)") % ceili(_pull_left)
		if pulled != 0:
			return tr("Pomóż ciągnąć")
		return tr("Wyciągnij przez okno: %s (marne szanse)") % String(Net.players.get(target.peer, {}).get("name", ""))
	return tr("Wykup z izby: %s (%s)") % [Net.players.get(target.peer, {}).get("name", ""), Catalog.format_money(DayRules.bail(life.day))]


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "o": target.peer })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) == "cell_window":
		_pull(peer, player, zul, int(message.get("o", 0)))
		return true
	if String(message.a) != "bail":
		return false
	var friend := life.zul_of(int(message.get("o", 0)))
	var price := DayRules.bail(life.day)
	if friend == null or friend == zul or not friend.is_jailed() or not zul.can_act() or not life.near(player, _desk):
		return true
	if zul.money < price:
		life.tell(peer, { "a": "note", "t": "Nie stać cię na kaucję. Kumpel posiedzi." })
		return true
	zul.add_money(-price)
	friend.jail_left = 0.0
	life.tell(peer, { "a": "note", "t": "Kaucja wpłacona. Kumpel jest ci winien piwo." })
	return true


# --- Ucieczka przez okno ------------------------------------------------------------

func _under_window(player: Player) -> bool:
	return player != null and player.global_position.distance_to(_cell.global_transform * UNDER_WINDOW) <= PULL_REACH


## Szansa, gdy ciagnie tyle osob.
static func pull_chance(helpers: int) -> float:
	return PULL_CHANCE + PULL_HELP * (helpers - 1)


func _pull(peer: int, player: Player, zul: ZulState, who: int) -> void:
	var friend := life.zul_of(who)
	if who == peer or friend == null or not friend.is_jailed() or not zul.can_act() or life.is_busy(peer) or not _under_window(player) or pullers.has(peer):
		return
	if pulled != 0:
		if who == pulled:
			pullers.append(peer)
			_send_window()
		return
	if _pull_rest > 0.0:
		life.tell(peer, { "a": "note", "t": "Krata jeszcze drży. Odczekaj chwilę." })
		return
	pulled = who
	pullers = [peer]
	_pull_left = PULL_SECONDS
	_creak_in = 0.0
	_send_window()
	life.tell(who, { "a": "note", "t": "Kumple ciągną cię przez okno! Wciągnij brzuch." })
	if randf() < HEARD_CHANCE and life.officer.check_out(_cell.global_transform * UNDER_WINDOW):
		life.tell(peer, { "a": "note", "t": "Krata zgrzytnęła na całą wieś. Dzielnicowy idzie sprawdzić!" })


func _tick_window(delta: float) -> void:
	_pull_rest = maxf(_pull_rest - delta, 0.0)
	if pulled == 0:
		return
	for peer in pullers.duplicate():
		var zul := life.zul_of(peer)
		var player := life.world.player_of(peer)
		if zul == null or not zul.can_act() or not _under_window(player) or player.is_fallen():
			pullers.erase(peer)
			_send_window()
		elif life.officer.spots(player):
			_caught_pulling()
			return
	var friend := life.zul_of(pulled)
	if pullers.is_empty() or friend == null or not friend.is_jailed():
		_stop_pulling()
		return
	_creak_in -= delta
	if _creak_in <= 0.0:
		_creak_in = CREAK_SECONDS
		life.broadcast({ "a": "cell_window_creak" })
	_pull_left -= delta
	if _pull_left > 0.0:
		return
	if randf() < pull_chance(pullers.size()):
		_pulled_out()
		return
	for peer in pullers + [pulled]:
		life.tell(peer, { "a": "note", "t": "Utknął w połowie i wpadł z powrotem. Można próbować dalej." })
	_stop_pulling()


## Udalo sie. Uciekinier laduje pod oknem, ale dzielnicowy przez chwile go szuka.
func _pulled_out() -> void:
	var peer := pulled
	for helper in pullers:
		life.tell(helper, { "a": "note", "t": "Poszło! Kumpel na wolności, w nogi!" })
	_stop_pulling()
	_inside.erase(peer)
	life.zul_of(peer).jail_left = 0.0
	life.send_zul(peer)
	var at := _cell.global_transform * UNDER_WINDOW
	life.tell(peer, { "a": "move", "p": at + Vector3.UP * 0.05 })
	life.officer.tip_off(peer, at)


func _caught_pulling() -> void:
	var guilty := pullers.duplicate()
	life.tell(pulled, { "a": "note", "t": "Dzielnicowy wszystko widział. Będzie wam raźniej." })
	_stop_pulling()
	for peer: int in guilty:
		lock_up(peer, &"window")


func _stop_pulling() -> void:
	pulled = 0
	pullers.clear()
	_pull_rest = PULL_REST
	_send_window()


func _send_window() -> void:
	life.broadcast(_window_message())


func _window_message() -> Dictionary:
	return { "a": "cell_window", "o": pulled, "h": pullers.duplicate(), "t": _pull_left }


func sync_messages() -> Array[Dictionary]:
	return [_window_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"cell_window":
			var helpers: Array = message.h
			pulled = int(message.o)
			pullers.assign(helpers.duplicate())
			_pull_left = float(message.t)
		"cell_window_creak":
			var at := _cell.global_transform * WINDOW
			GameSound.play(GameSound.Kind.CLATTER, self, at, 7.0, 0.5)
			Effects.burst(Effects.Kind.DUST, self, at, 0.6)
			for peer in pullers:
				var player := life.world.player_of(peer)
				if player != null:
					player.play_action(PULL_ANIMATION, 0.9)


func _process(delta: float) -> void:
	if pulled != 0 and not life.is_authority():
		_pull_left = maxf(_pull_left - delta, 0.0)
