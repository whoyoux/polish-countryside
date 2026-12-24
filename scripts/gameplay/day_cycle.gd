class_name DayCycle
extends LifeModule
## Dzien i wieczor: zegar (swiatlo liczy z niego Daylight), flaszka na noc (cala albo na pol) i wspolna kasa.

const Crew := preload("res://scripts/gameplay/crew.gd")

## Noc na ekranie: numer nowego dnia i ile polowek wypil lokalny gracz.
signal night_passed(new_day: int, halves: int)

## Doba w grze trwa od 8:00 do 22:00.
const MORNING_HOUR := 8.0
const EVENING_HOUR := 22.0
const REMIND_SECONDS := 120.0
const SYNC_SECONDS := 2.0

var time := 0.0
## Ile swiatla zabieraja chmury, od 0 do 1. Ustawia to ulewa (EventScene).
var gloom := 0.0
var crew := Crew.new()

var _sync_in := 0.0
var _reminded := false
var _daylight: Daylight


func _ready() -> void:
	_daylight = life.village.get_node("Daylight")


func _physics_process(delta: float) -> void:
	time = minf(time + delta, DayRules.DAY_SECONDS)
	_daylight.hour = hour()
	_daylight.gloom = gloom
	if not _reminded and time > DayRules.DAY_SECONDS - REMIND_SECONDS:
		_reminded = true
		var zul := life.local_zul()
		if zul != null and zul.flask_halves == 0:
			life.subtitle.emit("", "Zaraz wieczór, a ty bez flaszki. Leć do pani Magdy!")


func hour() -> float:
	return lerpf(MORNING_HOUR, EVENING_HOUR, time / DayRules.DAY_SECONDS)


## Godzina do pokazania, np. "14:30". Skacze co 10 minut.
func clock_text() -> String:
	var minutes := int(hour() * 6.0) * 10
	return "%d:%02d" % [int(minutes / 60.0), minutes % 60]


# --- Dzielenie sie flaszka ----------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if life.local_zul().flask_halves == 0:
		return found
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if not player.is_local and zul != null and zul.flask_halves < 2 and zul.can_act():
			found.append({ "type": "share", "peer": player.peer_id, "point": player.global_position + Vector3.UP * 1.1, "reach": Life.REACH, "size": 0.5 })
	return found


func hint_for(_target: Dictionary) -> String:
	return tr("Daj pół flaszki")


func use_target(target: Dictionary) -> void:
	life.request({ "a": "share", "o": target.peer })


# --- Gospodarz ----------------------------------------------------------------

func host_tick(delta: float) -> void:
	_sync_in -= delta
	if _sync_in <= 0.0:
		_sync_in = SYNC_SECONDS
		Net.send_game(_day_message())
	if time >= DayRules.DAY_SECONDS and not life.night_shift.holds_night():
		host_night()


## Kazdy wypija to, co ma na wieczor, i zaczyna sie nowy dzien.
func host_night() -> void:
	life.finale.before_night()
	life.election.before_night()
	var halves := {}
	for peer: int in life.zuls:
		var zul := life.zul_of(peer)
		if not zul.is_out():
			halves[peer] = zul.flask_halves
			zul.sleep_through_night()
	life.den.after_night()
	life.barrow.after_night()
	life.busking.after_night()
	life.goat.after_night()
	for peer: int in halves:
		life.send_zul(peer)
	life.broadcast({ "a": "night", "d": life.day + 1, "h": halves })
	life.chronicle.host_morning()
	life.save_game.call_deferred()


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"flask":
			if life.at_counter(player) and zul.can_act() and zul.flask_halves == 0:
				life.magda_says(peer, "sold" if DayRules.buy_flask(peer, zul, crew, life.day) else "no_money")
		"share":
			var other := int(message.get("o", 0))
			var friend := life.zul_of(other)
			if other == peer or friend == null or not life.near(player, life.world.player_of(other)):
				return true
			if zul.give_flask_half(friend):
				life.send_zul(other)
				life.tell(other, { "a": "note", "t": "Dostałeś pół flaszki na wieczór. Swój chłop!" })
				life.tell(peer, { "a": "note", "t": "Poszło na pół." })
		"crew_join":
			crew.join(peer)
		"crew_leave":
			crew.leave(peer)
		"crew_in":
			crew.pay_in(peer, zul, mini(int(message.get("n", 0)), zul.money))
		"crew_out":
			crew.take_out(peer, zul, mini(int(message.get("n", 0)), crew.fund))
		_:
			return false
	life.broadcast(_crew_message())
	return true


## Dzien jest w zapisie Life, a czlonkow ekipy poznaje sie po tym, kto wrocil.
func saved() -> Dictionary:
	return { "time": time, "fund": crew.fund }


func restore(data: Dictionary) -> void:
	time = float(data.time)
	crew.fund = int(data.fund)


func sync_messages() -> Array[Dictionary]:
	return [_day_message(), _crew_message()]


func _day_message() -> Dictionary:
	return { "a": "day", "d": life.day, "t": time }


func _crew_message() -> Dictionary:
	return { "a": "crew", "f": crew.fund, "m": Array(crew.members) }


func apply(message: Dictionary) -> void:
	match String(message.a):
		"day":
			life.day = int(message.d)
			time = float(message.t)
		"night":
			life.day = int(message.d)
			time = 0.0
			_reminded = false
			var halves: Dictionary = message.h
			if halves.has(Net.local_id()):
				night_passed.emit(life.day, int(halves[Net.local_id()]))
		"crew":
			crew.fund = int(message.f)
			crew.members.assign(message.m)
