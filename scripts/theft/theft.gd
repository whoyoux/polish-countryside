class_name Theft
extends LifeModule
## Podkradanie puszek innym graczom. Zlodziej musi podejsc tak, zeby okradany go nie widzial. Okradany
## dostaje ostrzezenie i ratuje puszki kliknieciem w dobrym momencie (Grab). Nieprzytomny nic nie zauwaza.
## Wiadomosci:
## - prosby: "theft" (siegam do reklamowki gracza "o"), "theft_click" (znacznik byl w "m"),
## - "theft": zlodziej "t" siega do reklamowki "v", zielone pole jest w "z",
## - "theft_end": wynik "r" (Grab.Result), "n" straconych puszek i "s" sekund spokoju dla okradanego.
## Tak samo kradnie sie caly wozek ("k": true), razem z tym, co nie miesci sie w reklamowce.
## WAITING jako wynik znaczy, ze do niczego nie doszlo, na przyklad ktos wyszedl z gry.

const Grab := preload("res://scripts/theft/grab.gd")

## Ktos wlasnie siega do reklamowki lokalnego gracza.
signal warned

## Tyle puszek na raz bierze zlodziej.
const LOOT := 3
## Mietek (Rival) jako zlodziej. Zwykli zlodzieje to numery graczy, zawsze dodatnie.
const MIETEK := -1
## Okradany widzi wszystko, co jest najwyzej o tyle w bok od kierunku jego wzroku.
const VIEW_ANGLE := deg_to_rad(70.0)
## Po kazdej probie okradany przez chwile pilnuje reklamowki. Nieprzytomny nie pilnuje, ale zlodziej
## i tak potrzebuje czasu na kolejna garsc.
const GUARD_SECONDS := 20.0
const ASLEEP_SECONDS := 2.0
## Zapas gospodarza na opoznienie sieci, zanim uzna, ze okradany nie kliknal.
const LAG_SECONDS := 1.5
const ANIMATION := "Interact"
const ANIMATION_SECONDS := 1.2

## Ratowanie puszek lokalnego gracza albo null.
var grab: Grab
## Czy lokalny gracz broni wozka, a nie puszek.
var cart_at_stake := false

## Trwajace kradzieze: okradany -> { thief, zone, left, cart }. Czas liczy tylko gospodarz.
var _thefts := {}
## Ile sekund okradany bedzie jeszcze pilnowal reklamowki.
var _guard := {}
var _answered := false


func _ready() -> void:
	# Po Life, zeby okradany nie zdazyl juz uzyc klikniecia do czegos innego.
	process_physics_priority = 11


func is_busy(peer: int) -> bool:
	return _thefts.has(peer) or _thefts.values().any(func(theft: Dictionary) -> bool: return theft.thief == peer)


# --- Zlodziej -----------------------------------------------------------------

## Celem jest reklamowka przy nogach, bo na wysokosci rak daje sie pol flaszki (DayCycle).
func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if player.is_local or zul == null or zul.is_jailed() or life.is_busy(player.peer_id):
			continue
		var awake := zul.can_act()
		if zul.cart and not life.local_zul().cart and not (awake and zul.cart_gear.has(&"lock")):
			found.append({ "type": "theft", "cart": true, "peer": player.peer_id, "point": life.cart.place_of(player.peer_id) + Vector3.UP * 0.6, "reach": Life.TALK_REACH, "size": 0.5 })
		if zul.empties_count() == 0:
			continue
		found.append({ "type": "theft", "peer": player.peer_id, "point": player.global_position + Vector3.UP * (0.7 if awake else 0.3),
			"reach": Life.REACH, "size": 0.4 if awake else 0.7 })
	return found


func hint_for(target: Dictionary) -> String:
	var obstacle := _obstacle(life.world.local_player(), target.peer, target.has("cart"))
	if not obstacle.is_empty():
		return tr(obstacle)
	return (tr("Ukradnij wózek: %s") if target.has("cart") else tr("Podkradnij puszki: %s")) % _name_of(target.peer)


func use_target(target: Dictionary) -> void:
	if _obstacle(life.world.local_player(), target.peer, target.has("cart")).is_empty():
		life.request({ "a": "theft", "o": target.peer, "k": target.has("cart") })


## Dlaczego nie da sie teraz krasc, jako klucz tlumaczenia. Pusty tekst, gdy sie da.
func _obstacle(thief: Player, victim: int, cart: bool) -> String:
	var zul := life.zul_of(thief.peer_id)
	if not cart and zul.empties_count() >= zul.bag_capacity():
		return zul.full_bag_note()
	if _guard.has(victim):
		return "Pilnuje reklamówki. Spróbuj za chwilę."
	if life.zul_of(victim).can_act() and in_view(life.world.player_of(victim), thief.global_position):
		return "Patrzy na ciebie. Zajdź od tyłu."
	return ""


static func in_view(player: Player, point: Vector3) -> bool:
	var to := point - player.global_position
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, player.yaw)
	return ahead.angle_to(Vector3(to.x, 0.0, to.z)) <= VIEW_ANGLE


func _name_of(peer: int) -> String:
	if peer == MIETEK:
		return life.rival.npc_body().display_name
	return String(Net.players.get(peer, {}).get("name", ""))


# --- Okradany -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for peer: int in _guard.keys():
		_guard[peer] -= delta
		if _guard[peer] <= 0.0:
			_guard.erase(peer)
	if grab == null or _answered:
		return
	grab.tick(delta)
	var player := life.world.local_player()
	if player != null and player.has_control() and Input.is_action_just_pressed("use"):
		grab.press()
	if grab.result != Grab.Result.WAITING:
		_answered = true
		life.request({ "a": "theft_click", "m": grab.marker })


# --- Gospodarz ----------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"theft":
			_try_to_rob(peer, player, zul, int(message.get("o", 0)), bool(message.get("k", false)))
		"theft_click":
			if _thefts.has(peer):
				_finish(peer, Grab.judge(float(message.get("m", 1.0)), _thefts[peer].zone))
		_:
			return false
	return true


func _try_to_rob(peer: int, player: Player, zul: ZulState, victim: int, cart: bool) -> void:
	var victim_zul := life.zul_of(victim)
	var victim_player := life.world.player_of(victim)
	if victim == peer or victim_zul == null or victim_player == null or victim_zul.is_jailed() or not zul.can_act():
		return
	if (cart and (zul.cart or not victim_zul.cart or (victim_zul.can_act() and victim_zul.cart_gear.has(&"lock")))) or (not cart and victim_zul.empties_count() == 0):
		return
	if life.is_busy(peer) or life.is_busy(victim) or not life.near(player, victim_player):
		return
	var obstacle := _obstacle(player, victim, cart)
	if not obstacle.is_empty():
		life.tell(peer, { "a": "note", "t": obstacle })
	elif victim_zul.can_act():
		life.broadcast({ "a": "theft", "t": peer, "v": victim, "z": Grab.random_zone(), "k": cart })
	else:
		_take(peer, victim, Grab.Result.LATE, ASLEEP_SECONDS, cart)


## Czy Mietek moze teraz siegnac do reklamowki tego gracza.
func can_be_robbed(victim: int) -> bool:
	var zul := life.zul_of(victim)
	return zul != null and not zul.is_jailed() and not zul.is_out() and (zul.empties_count() > 0 or _tempts_rival(zul)) and not life.is_busy(victim) and not _guard.has(victim)


func _tempts_rival(zul: ZulState) -> bool:
	return zul.cart and not life.rival.cart and not zul.cart_gear.has(&"lock")


## Nieprzytomnemu Mietek zabiera polowe puszek, czyli tyle, ile i tak by przepadlo. Wozek bierze chetniej
## niz puszki, a przytomnemu tylko czasem.
func rob_as_rival(victim: int) -> void:
	if not can_be_robbed(victim):
		return
	var zul := life.zul_of(victim)
	var cart := _tempts_rival(zul) and (zul.is_passed_out() or zul.empties_count() == 0 or randf() < life.rival.cart_chance)
	if zul.is_passed_out():
		_take(MIETEK, victim, Grab.Result.LATE, GUARD_SECONDS, cart)
	else:
		life.broadcast({ "a": "theft", "t": MIETEK, "v": victim, "z": Grab.random_zone(), "k": cart })


func host_tick(delta: float) -> void:
	for victim: int in _thefts.keys():
		var theft: Dictionary = _thefts[victim]
		theft.left -= delta
		var zul := life.zul_of(victim)
		var thief := life.zul_of(theft.thief)
		var thief_ready: bool = theft.thief == MIETEK or (thief != null and thief.can_act())
		if zul == null or zul.is_jailed() or not thief_ready:
			_finish(victim, Grab.Result.WAITING)
		elif theft.left <= 0.0 or not zul.can_act():
			_finish(victim, Grab.Result.LATE)


func _finish(victim: int, result: Grab.Result) -> void:
	_take(_thefts[victim].thief, victim, result, 0.0 if result == Grab.Result.WAITING else GUARD_SECONDS, _thefts[victim].cart)


func _take(thief: int, victim: int, result: Grab.Result, guard: float, cart: bool) -> void:
	var count := 0
	if result == Grab.Result.EARLY or result == Grab.Result.LATE:
		if cart:
			count = 1 if _move_cart(thief, life.zul_of(victim)) else 0
		elif thief == MIETEK:
			count = life.rival.steal_from(life.zul_of(victim), LOOT)
		else:
			count = life.zul_of(thief).steal_from(life.zul_of(victim), LOOT)
		if not cart:
			life.zul_of(victim).note_deed("robbed", count)
		if thief != MIETEK:
			if count > 0 and not cart:
				life.chronicle.host_stolen(thief, victim, count)
			life.send_zul(thief)
			if count > 0:
				life.residents.saw_crime(thief)
		life.send_zul(victim)
	life.broadcast({ "a": "theft_end", "t": thief, "v": victim, "r": result, "n": count, "s": guard, "k": cart })


func _move_cart(thief: int, victim: ZulState) -> bool:
	if not victim.cart or (life.rival.cart if thief == MIETEK else life.zul_of(thief).cart):
		return false
	victim.robbed = victim.robbed or victim.is_passed_out()
	var cargo := victim.take_cart()
	if thief == MIETEK:
		life.rival.take_cart(cargo)
		return true
	return life.zul_of(thief).give_cart(cargo)


# --- U wszystkich -------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for victim: int in _thefts:
		messages.append({ "a": "theft", "t": _thefts[victim].thief, "v": victim, "z": _thefts[victim].zone, "k": _thefts[victim].cart })
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"theft":
			_start(int(message.t), int(message.v), float(message.z), bool(message.k))
		"theft_end":
			_end(int(message.t), int(message.v), int(message.r) as Grab.Result, int(message.n), float(message.s), bool(message.k))
		"night":
			# Wszyscy zasneli, zanim cokolwiek zniknelo.
			_thefts.clear()
			grab = null


func _start(thief: int, victim: int, zone: float, cart: bool) -> void:
	_thefts[victim] = { "thief": thief, "zone": zone, "left": Grab.SECONDS + LAG_SECONDS, "cart": cart }
	_reach_out(thief)
	if victim == Net.local_id():
		grab = Grab.new(zone, life.local_zul().sway())
		cart_at_stake = cart
		_answered = false
		warned.emit()
	elif thief == Net.local_id():
		life.subtitle.emit("", "Zwijasz wózek. Oby nie skrzypiał!" if cart else "Kitrasz puszki. Ani drgnij!")


func _end(thief: int, victim: int, result: Grab.Result, count: int, guard: float, cart: bool) -> void:
	# Nieprzytomnego okrada sie od razu, bez wczesniejszego "theft".
	var warned_before := _thefts.erase(victim)
	if not warned_before:
		_reach_out(thief)
	if guard > 0.0:
		_guard[victim] = guard
	if victim == Net.local_id():
		grab = null
		if warned_before:
			life.subtitle.emit("", _victim_text(thief, result, count, cart))
	elif thief == Net.local_id():
		if result == Grab.Result.SAVED:
			life.subtitle.emit("", tr("%s trzyma reklamówkę. Nic z tego.") % _name_of(victim))
		elif count > 0 and cart:
			life.subtitle.emit("", "Wózek jest twój! Pchaj, zanim się kapnie.")
		elif count > 0:
			life.subtitle.emit("", tr("Skitrane puszki: %d") % count)


## Kto kradl, dowiaduje sie tylko ten, kto zlapal zlodzieja za reke.
func _victim_text(thief: int, result: Grab.Result, count: int, cart: bool) -> String:
	if cart and result != Grab.Result.SAVED:
		return tr("Wózek odjechał! Goń złodzieja!") if count > 0 else ""
	match result:
		Grab.Result.SAVED when cart:
			return tr("Łapy precz, %s! Wózek uratowany.") % _name_of(thief)
		Grab.Result.SAVED:
			return tr("Łapy precz, %s! Puszki uratowane.") % _name_of(thief)
		Grab.Result.EARLY:
			return tr("Za wcześnie! Zniknęły puszki: %d") % count
		Grab.Result.LATE:
			return tr("Za późno! Zniknęły puszki: %d") % count
	return ""


func _reach_out(thief: int) -> void:
	var player := life.world.player_of(thief)
	if player != null:
		player.play_action(ANIMATION, ANIMATION_SECONDS)
