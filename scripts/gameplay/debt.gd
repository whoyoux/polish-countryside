class_name Debt
extends LifeModule
## Zeszyt u pani Magdy: po dziesiec zlotych na raz, a do oddania o jedna piata wiecej, nastepnego dnia do
## 14:00. Kto nie odda, po tego przychodzi syn Seba: goni, a zlapanemu zabiera gotowke, a gdy jej brakuje,
## to puszki i wozek. Potem dlug jest wyrownany. Zasady dlugu sa w ZulState.
## Wiadomosci: prosby "debt_take" i "debt_pay", "son" (kogo goni "o" i skad wychodzi "p", 0 = wraca).

const Data := preload("res://scripts/npc/npc_data.gd")

const LOAN := 1000
const LIMIT := 3
const DUE_HOUR := 14.0
const SPEED := 4.9
const CATCH_DISTANCE := 1.4
const CHASE_SECONDS := 45.0
## Tyle przerwy miedzy probami, gdy dluznik uciekl.
const REST_SECONDS := 60.0
const DOOR := Vector3(-18, 0, -5)
const TIRED_AFTER := 20.0
const TIRED_SPEED := 4.0

## Kogo teraz goni syn, albo 0.
var prey := 0

var _npc: Npc
var _walker: Walker
var _left := 0.0
var _rest := 0.0


## Splata razem z odsetkami.
static func owed_for(loans: int) -> int:
	return roundi(loans * LOAN * 1.2)


func is_overdue(zul: ZulState) -> bool:
	return zul.debt > 0 and (life.day > zul.debt_due or (life.day == zul.debt_due and life.day_cycle.hour() >= DUE_HOUR))


func can_borrow(zul: ZulState) -> bool:
	return zul.can_act() and zul.debt < owed_for(LIMIT) and not is_overdue(zul)


func text_for(zul: ZulState) -> String:
	if zul.debt == 0:
		return tr("Zeszyt: czysty")
	if is_overdue(zul):
		return tr("Zeszyt: %s, po terminie!") % Catalog.format_money(zul.debt)
	return tr("Zeszyt: %s do dnia %d, 14:00") % [Catalog.format_money(zul.debt), zul.debt_due]


# --- Gospodarz ------------------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"debt_take":
			if not life.at_counter(player) or not zul.can_act():
				return true
			if not can_borrow(zul):
				life.magda_says(peer, "debt_no")
				return true
			if zul.debt == 0:
				zul.debt_due = life.day + 1
			zul.debt += owed_for(1)
			zul.add_money(LOAN)
			life.magda_says(peer, "debt_take")
		"debt_pay":
			if not life.at_counter(player) or zul.debt == 0:
				return true
			var paid := mini(zul.money, zul.debt)
			zul.debt -= paid
			zul.add_money(-paid)
			life.magda_says(peer, "debt_paid" if zul.debt == 0 else "no_money")
			if zul.debt == 0 and prey == peer:
				_go_away()
		_:
			return false
	return true


func host_tick(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if prey == 0:
		if _rest <= 0.0:
			_look_for_debtor()
		return
	_left -= delta
	var player := life.world.player_of(prey)
	var zul := life.zul_of(prey)
	if player == null or zul == null or not zul.can_act() or _left <= 0.0:
		if zul != null:
			_says(prey, "lost")
		_go_away()
		return
	_walker.go_to(player.global_position)
	_walker.step(delta, SPEED if CHASE_SECONDS - _left < TIRED_AFTER else TIRED_SPEED)
	if _walker.position.distance_to(player.global_position) < CATCH_DISTANCE:
		_collect(prey, zul)
		_go_away()


func _look_for_debtor() -> void:
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if zul != null and zul.can_act() and is_overdue(zul) and not life.trip.is_away(player.peer_id):
			_walker = Walker.new(life.nav, DOOR)
			_left = CHASE_SECONDS
			life.broadcast({ "a": "son", "o": player.peer_id, "p": DOOR })
			_says(player.peer_id, "greet")
			return


## Najpierw gotowka, potem puszki, na koncu wozek. Reszta dlugu przepada razem z godnoscia.
func _collect(peer: int, zul: ZulState) -> void:
	var paid := mini(zul.money, zul.debt)
	zul.add_money(-paid)
	zul.debt -= paid
	if zul.debt > 0:
		var before := zul.empties_value()
		zul.remove_empties(zul.empties_count())
		zul.debt = maxi(zul.debt - before, 0)
	if zul.debt > 0 and zul.cart:
		zul.take_cart()
		_says(peer, "took_cart")
	else:
		_says(peer, "collected")
	zul.debt = 0
	life.send_zul(peer)


func _go_away() -> void:
	_rest = REST_SECONDS
	life.broadcast({ "a": "son", "o": 0, "p": DOOR })


func _says(peer: int, topic: String) -> void:
	life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"son"]["name"], "t": Data.PEOPLE[&"son"]["lines"][topic].pick_random() })


func movers() -> Dictionary:
	return { "son": [_walker.position, _walker.yaw] } if prey != 0 else {}


# --- U wszystkich -----------------------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [{ "a": "son", "o": prey, "p": _walker.position if prey != 0 else DOOR }]


func apply(message: Dictionary) -> void:
	if String(message.a) != "son":
		return
	prey = int(message.o)
	if _npc != null:
		_npc.queue_free()
		_npc = null
	if prey != 0:
		_npc = Npc.create(&"son")
		_npc.position = message.p
		add_child(_npc)


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "son" and _npc != null:
		_npc.move_to(pos, yaw)
