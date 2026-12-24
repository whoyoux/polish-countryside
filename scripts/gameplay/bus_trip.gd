class_name BusTrip
extends LifeModule
## Kurs PKS-em do miasta. Przednie drzwi to bilet, tylne to jazda na gape, a po drodze czasem wchodzi kanar.
## Gdzie jest pasazer, wynika z zegara i z tego, ktorym kursem pojechal (ZulState.trip), wiec kazda kopia gry
## sama sadza go w autobusie. W miescie jest tylko ekran (TownMenu), a cialo czeka daleko za mapa.
## - prosby: "bus" (wsiadanie, "f" to na gape), "bus_off", "town" (zajecie "k" z TownRules.PLACES),
## - "town": koniec zajecia "k", co sie stalo "t" i ile groszy "n" gracz zarobil.

const TownRules := preload("res://scripts/gameplay/town_rules.gd")

## Co powiedzialo miasto: tekst (klucz tlumaczenia) i zarobek w groszach.
signal town_said(text: String, earned: int)

enum Stage { HOME, OUT, TOWN, BACK }

## Miejsca wzgledem autobusu, po jednym na slot. Nogi chowaja sie w podlodze, wiec glowa siega okna.
const SEATS: Array[Vector3] = [Vector3(-0.62, 0.72, 1.15), Vector3(0.62, 0.72, 1.15), Vector3(-0.62, 0.72, 0.2), Vector3(0.62, 0.72, 0.2)]
const FRONT_DOOR := Vector3(-1.25, 1.2, 3.88)
const REAR_DOOR := Vector3(-1.25, 1.2, -3.55)
## Tu czekaja ciala tych, ktorzy sa w miescie.
const AWAY := Vector3(500, 0, 0)
## Wysiada sie po polnocnej stronie drogi, przy przednich drzwiach powrotnego.
const CURB := Vector3(6.6, 0.05, -3.9)
## Kanar wchodzi za przystankiem, a kto nie zaplaci, laduje na poboczu.
const CHECK_X := 40.0
const ROADSIDE := 4.2
const THROW := Vector3(6.0, 4.5, 3.0)
## Tyle po zatrzymaniu otwieraja sie drzwi.
const DOOR_SECONDS := 0.6

## Za ostatnia chalupa nie ma juz czego ogladac, wiec miasto zaczyna sie tyle sekund przed koncem drogi.
const EDGE_SECONDS := 2.4

## Testy ustawiaja 0 albo 1.
var inspector_chance := TownRules.INSPECTOR_CHANCE

var _was := Stage.HOME
## Ostatni sprawdzony kurs: dzien i numer. Tylko u gospodarza.
var _checked := Vector2i.ZERO


func _ready() -> void:
	# Po graczu i po Life: poprawiamy ich polozenie i podpowiedzi.
	process_priority = 10
	process_physics_priority = 20


## Gdzie jest ten gracz. Po powrocie zostaje w autobusie, dopoki gospodarz go nie wysadzi.
func stage(peer: int) -> Stage:
	var zul := life.zul_of(peer)
	if zul == null or zul.trip.is_empty():
		return Stage.HOME
	var time := life.day_cycle.time
	if time < arrives_at(zul.trip.r):
		return Stage.OUT
	return Stage.TOWN if time < returns_at(zul.trip.r) else Stage.BACK


## Sekunda dnia, o ktorej pasazer tego kursu jest juz w miescie.
static func arrives_at(run: int) -> float:
	return Bus.ends(run) - EDGE_SECONDS


## Sekunda dnia, o ktorej pasazer tego kursu siedzi juz w powrotnym.
static func returns_at(run: int) -> float:
	return Train.seconds_at(Bus.RUNS[run + 1][0]) + EDGE_SECONDS


func is_away(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and not zul.trip.is_empty()


func is_busy(peer: int) -> bool:
	return is_away(peer)


# --- Wsiadanie --------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	if life.bus.boarding(life.day_cycle.time) < 0:
		return []
	return [
		{ "type": "bus", "free": false, "point": life.bus.seat(FRONT_DOOR), "reach": Life.TALK_REACH, "size": 0.8 },
		{ "type": "bus", "free": true, "point": life.bus.seat(REAR_DOOR), "reach": Life.TALK_REACH, "size": 0.8 },
	]


func hint_for(target: Dictionary) -> String:
	if target.free:
		return tr("Wsiądź tyłem, na gapę")
	return tr("Jedź do miasta (bilet %s)") % Catalog.format_money(TownRules.ticket_price(life.local_zul()))


func use_target(target: Dictionary) -> void:
	life.request({ "a": "bus", "f": target.free })


# --- Gospodarz ----------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"bus":
			_board(peer, player, zul, bool(message.get("f", false)))
		"bus_off":
			if stage(peer) == Stage.OUT and life.bus.boarding(life.day_cycle.time) == zul.trip.r:
				_let_out(peer, zul, life.bus.seat(FRONT_DOOR + Vector3(-1.1 - player.slot * 0.7, 0, 0)))
				life.tell(peer, { "a": "note", "t": "Wysiadasz. Kierowca pieniędzy nie oddaje, bo i po co." })
		"town":
			var what := StringName(message.get("k", ""))
			if stage(peer) == Stage.TOWN and TownRules.refusal(what, zul, life.day, time_left(zul)).is_empty():
				TownRules.start(what, zul, life.day, life.day_cycle.time)
		_:
			return false
	return true


## Ile sekund zostalo do odjazdu powrotnego.
func time_left(zul: ZulState) -> float:
	return returns_at(zul.trip.r) - life.day_cycle.time


func _board(peer: int, player: Player, zul: ZulState, free: bool) -> void:
	var run := life.bus.boarding(life.day_cycle.time)
	var door := life.bus.seat(REAR_DOOR if free else FRONT_DOOR)
	if run < 0 or not zul.can_act() or life.is_busy(peer) or player.global_position.distance_to(door) > Life.HOST_REACH:
		return
	var price := 0 if free else TownRules.ticket_price(zul)
	var refusal := _refusal(peer, zul, price)
	if not refusal.is_empty():
		life.tell(peer, { "a": "line", "w": "Kierowca", "t": refusal })
		return
	zul.add_money(-price)
	zul.trip = { "r": run, "d": life.day, "t": not free, "k": &"", "u": 0.0, "j": false }
	life.tell(peer, { "a": "note", "t": "Siadasz z tyłu i udajesz plecak." if free else "Bilet w kieszeni, miejsce przy oknie. Pełna kultura." })


func _refusal(peer: int, zul: ZulState, price: int) -> String:
	if life.quests.hen_holder == peer:
		return "Z drobiem nie wożę. Ostatnia kura zjadła rozkład."
	if life.haul.rider_of(peer) != 0:
		return "Z nieprzytomnym w wózku? To PKS, nie karetka."
	if life.haul.rides.has(peer) or life.world.items.held_by(peer) != null:
		return "Najpierw odłóż to, co niesiesz."
	return "Bez pieniędzy nie ma biletu. Tylnych drzwi nie widziałem." if zul.money < price else ""


func host_tick(_delta: float) -> void:
	var time := life.day_cycle.time
	for peer: int in life.zuls:
		var zul := life.zul_of(peer)
		if zul.trip.is_empty():
			continue
		if zul.is_jailed():
			zul.trip = {}
		elif zul.is_out() or _is_over(zul.trip, time):
			_come_home(peer, zul, time)
		elif zul.trip.k != &"" and time >= zul.trip.u:
			_finish(peer, zul)
	_check_tickets(time)


## Powrotny stoi na przystanku albo przyszedl nowy dzien, takze dla kogos, kto wlasnie wrocil do gry.
func _is_over(trip: Dictionary, time: float) -> bool:
	return trip.d != life.day or time >= Bus.stands(trip.r + 1).x + DOOR_SECONDS or time < Bus.stands(trip.r).x - 1.0


func _finish(peer: int, zul: ZulState) -> void:
	var what: StringName = zul.trip.k
	var cans := zul.empties_count()
	var result := TownRules.finish(zul)
	if what == &"buyback":
		life.finale.crew_sold(cans)
	life.send_zul(peer)
	life.tell(peer, { "a": "town", "k": what, "t": result[0], "n": result[1] })


func _come_home(peer: int, zul: ZulState, time: float) -> void:
	if zul.trip.k != &"":
		_finish(peer, zul)
	var on_time: bool = zul.trip.d == life.day and life.bus.where(time)[0] == zul.trip.r + 1
	_let_out(peer, zul, CURB + Vector3(life.world.player_of(peer).slot * 0.9, 0, 0) if life.world.player_of(peer) != null else CURB)
	life.tell(peer, { "a": "note", "t": "Błotnica Kaucyjna. Nic się nie zmieniło, i dobrze." if on_time else "Do wsi podrzucił cię kombajnista. Nie pytaj, ile jechał." })


func _let_out(peer: int, zul: ZulState, to: Vector3) -> void:
	zul.trip = {}
	# Najpierw stan, zeby kopia gracza przestala go trzymac na siedzeniu.
	life.send_zul(peer)
	life.tell(peer, { "a": "move", "p": Vector3(to.x, 0.05, to.z) })


## Kanar wchodzi raz na kurs albo wcale i sprawdza wszystkich naraz.
func _check_tickets(time: float) -> void:
	var now := life.bus.where(time)
	var run := Vector2i(life.day, now[0])
	if now[0] < 0 or now[3] < 0.0 or now[1] < CHECK_X or _checked == run:
		return
	_checked = run
	var riders := life.zuls.keys().filter(func(peer: int) -> bool: return stage(peer) == Stage.OUT)
	if riders.is_empty() or randf() >= inspector_chance:
		return
	for peer: int in riders:
		_check_ticket(peer, life.zul_of(peer), now[1])


func _check_ticket(peer: int, zul: ZulState, x: float) -> void:
	var says := "Kontrola biletów! O, jest bilet. Oprawię sobie w ramkę."
	if not zul.trip.t and zul.money < DayRules.fine(life.day):
		says = "Na gapę i bez grosza? To od tego miejsca pieszo."
		if life.world.player_of(peer) != null and zul.can_act():
			_let_out(peer, zul, Vector3(x, 0.05, ROADSIDE))
			life.slapstick.throw(peer, THROW)
	elif not zul.trip.t:
		life.charge_fine(peer)
		# Mandat wazny jest tak samo jak bilet.
		zul.trip.t = true
		says = "Plecak, który oddycha? Będzie mandat, plecaku."
	life.tell(peer, { "a": "line", "w": "Kanar", "t": says })


# --- U wszystkich -------------------------------------------------------------------

func apply(message: Dictionary) -> void:
	if String(message.a) == "town":
		town_said.emit(String(message.t), int(message.n))


func _place_of(player: Player, smooth: bool) -> Vector3:
	if stage(player.peer_id) == Stage.TOWN:
		return AWAY + Vector3(player.slot * 1.2, 0, 0)
	return life.bus.seat(SEATS[player.slot % SEATS.size()], smooth)


## Cudze postacie jada w tym autobusie, ktory widac tutaj, a nie tam, gdzie byl u nich przed chwila.
func _process(_delta: float) -> void:
	for player: Player in life.world.players():
		player.in_bus = is_away(player.peer_id)
		if player.in_bus and not player.is_local:
			player.position = _place_of(player, true)


## Polozenie gracza liczy jego wlasna kopia gry, wiec pasazer sam siada w autobusie.
func _physics_process(_delta: float) -> void:
	var player := life.world.local_player()
	if player == null or life.local_zul() == null:
		return
	var now := stage(player.peer_id)
	var changed := now != _was
	_was = now
	if now == Stage.HOME:
		return
	player.velocity = Vector3.ZERO
	player.position = _place_of(player, false)
	if changed:
		player.yaw = PI / 2.0 if now == Stage.BACK else -PI / 2.0
		player.pitch = 0.0
		player.reset_physics_interpolation()
	if now == Stage.OUT and player.has_control() and life.bus.boarding(life.day_cycle.time) >= 0:
		player.hints = [[Keybinds.label_of("interact"), tr("Wysiądź")]]
		# Klawisz, ktorym gracz wsiadl, nie moze go od razu wysadzic.
		if Input.is_action_just_pressed("interact") and not changed:
			life.request({ "a": "bus_off" })
