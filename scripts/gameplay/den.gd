class_name Den
extends LifeModule
## Melina ekipy: szalas, na ktorego wyposazenie wszyscy sie skladaja po kilka zlotych.
## - materac: kto w nocy jest w melinie, wstaje z polowa kaca,
## - schowek: wspolne puszki i zlom, ktorych nikt nie ukradnie; zlom przestaje tam byc kradziony,
## - aparatura: mozna pedzic bimber (Moonshine),
## - piecyk: goraca kielbasa syci do konca i leczy kaca.
## Wiadomosci: prosby "den_pay" (na "k"), "den_put", "den_get" i "den_cook", stan "den" (wplaty "p", schowek "e" i "s").

const B := preload("res://scripts/village/builder.gd")

## Cena, nazwa w bierniku i miejsce wzgledem srodka meliny.
const GEAR := {
	&"mattress": { "price": 2000, "name": "materac", "at": Vector3(-1.9, 0, -0.7) },
	&"stash": { "price": 3000, "name": "schowek", "at": Vector3(0.4, 0, -1.75) },
	&"stove": { "price": 4000, "name": "piecyk", "at": Vector3(2.35, 0, -1.5) },
	&"still": { "price": 5000, "name": "aparaturę", "at": Vector3(2.4, 0, 0.7) },
}
const PAYMENT := 500
const RADIUS := 3.6
const STASH_CANS := 100
const STASH_SCRAP_KG := 200
const COOK_RELIEF := 50.0

## Rodzaj wyposazenia -> ile groszy juz na nie zebrano.
var paid := {}
## Schowek: rodzaj -> liczba.
var empties := {}
var scrap := {}

var _center: Node3D
var _models := {}


func _ready() -> void:
	_center = life.in_village("den")[0]
	_refresh()


func has(gear: StringName) -> bool:
	return int(paid.get(gear, 0)) >= int(GEAR[gear]["price"])


func is_inside(point: Vector3) -> bool:
	return Vector2(point.x - _center.global_position.x, point.z - _center.global_position.z).length() < RADIUS


func point_of(gear: StringName) -> Vector3:
	return _center.global_transform * (GEAR[gear]["at"] as Vector3)


func basis_of() -> Basis:
	return _center.global_basis


func stash_count() -> int:
	var total := 0
	for amount: int in empties.values() + scrap.values():
		total += amount
	return total


# --- Lokalny gracz ------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var player := life.world.local_player()
	if player == null or player.global_position.distance_to(_center.global_position) > 8.0:
		return found
	var zul := life.local_zul()
	for gear: StringName in GEAR:
		if not has(gear):
			found.append(_candidate("den_pay", point_of(gear) + Vector3.UP * 0.7, gear))
	if has(&"stash"):
		var side := _center.global_basis.x * 0.45
		if zul.empties_count() > 0 or zul.scrap_weight() > 0:
			found.append(_candidate("den_put", point_of(&"stash") - side + Vector3.UP * 0.7))
		if stash_count() > 0:
			found.append(_candidate("den_get", point_of(&"stash") + side + Vector3.UP * 0.7))
	if has(&"stove") and zul.products.get(&"sausage", 0) > 0:
		found.append(_candidate("den_cook", point_of(&"stove") + Vector3.UP * 0.8))
	return found


func _candidate(type: String, point: Vector3, gear := &"") -> Dictionary:
	return { "type": type, "gear": gear, "point": point, "reach": Life.TALK_REACH, "size": 0.45 }


func hint_for(target: Dictionary) -> String:
	match String(target.type):
		"den_pay":
			var gear: Dictionary = GEAR[target.gear]
			return tr("Dorzuć się na %s (%s z %s)") % [tr(gear["name"]), Catalog.format_money(int(paid.get(target.gear, 0))), Catalog.format_money(gear["price"])]
		"den_put":
			return tr("Schowaj puszki i złom")
		"den_get":
			return tr("Weź ze schowka (%d szt.)") % stash_count()
	return tr("Upiecz kiełbasę")


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "k": target.gear })


# --- Gospodarz ------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	var action := String(message.a)
	if not action.begins_with("den_"):
		return false
	if not zul.can_act() or player.global_position.distance_to(_center.global_position) > RADIUS + 2.0:
		return true
	match action:
		"den_pay":
			_pay(peer, zul, StringName(message.get("k", "")))
		"den_put":
			if has(&"stash"):
				_put(zul)
		"den_get":
			if has(&"stash"):
				_get_out(peer, zul)
		"den_cook":
			if has(&"stove") and zul.take_products({ &"sausage": 1 }):
				zul.hunger = 0.0
				zul.hangover = maxf(zul.hangover - COOK_RELIEF, 0.0)
				life.tell(peer, { "a": "note", "t": "Kiełbasa z piecyka! Żołądek śpiewa, głowa cichnie." })
	_send()
	return true


func _pay(peer: int, zul: ZulState, gear: StringName) -> void:
	if not GEAR.has(gear) or has(gear):
		return
	var amount := mini(mini(PAYMENT, zul.money), int(GEAR[gear]["price"]) - int(paid.get(gear, 0)))
	if amount <= 0:
		life.tell(peer, { "a": "note", "t": "Nie masz grosza, a melina sama się nie urządzi." })
		return
	zul.add_money(-amount)
	paid[gear] = int(paid.get(gear, 0)) + amount
	if has(gear):
		life.broadcast({ "a": "den_new", "k": gear })


func _put(zul: ZulState) -> void:
	var count := 0
	for amount: int in empties.values():
		count += amount
	var moved := zul.remove_empties(STASH_CANS - count)
	for kind: StringName in moved:
		empties[kind] = empties.get(kind, 0) + moved[kind]
	var weight := 0
	for kind: StringName in scrap:
		weight += Catalog.SCRAP[kind]["kg"] * scrap[kind]
	for kind: StringName in zul.scrap.keys():
		while zul.scrap.has(kind) and weight + Catalog.SCRAP[kind]["kg"] <= STASH_SCRAP_KG:
			zul.remove_scrap(kind)
			scrap[kind] = scrap.get(kind, 0) + 1
			weight += Catalog.SCRAP[kind]["kg"]


## Tyle, ile gracz uniesie. Reszta czeka.
func _get_out(peer: int, zul: ZulState) -> void:
	var before := stash_count()
	empties = zul.add_empties(empties)
	for kind: StringName in scrap.keys():
		while scrap.get(kind, 0) > 0 and zul.add_scrap(kind):
			scrap[kind] -= 1
		if scrap[kind] == 0:
			scrap.erase(kind)
	if stash_count() == before:
		life.tell(peer, { "a": "note", "t": "Nie masz już gdzie tego wziąć." })


## Wola to DayCycle po nocy: na materacu glowa boli mniej.
func after_night() -> void:
	if not has(&"mattress"):
		return
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if zul != null and not zul.is_out() and is_inside(player.global_position):
			zul.hangover *= 0.5


func _send() -> void:
	life.broadcast(_message())


func _message() -> Dictionary:
	return { "a": "den", "p": paid.duplicate(), "e": empties.duplicate(), "s": scrap.duplicate() }


# --- U wszystkich -----------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"den":
			paid = message.p.duplicate()
			empties = message.e.duplicate()
			scrap = message.s.duplicate()
			_refresh()
		"den_new":
			life.subtitle.emit("", tr("W melinie stoi nowy sprzęt: %s!") % tr(GEAR[StringName(message.k)]["name"]))


## Kupiony sprzet stoi, a na reszte czeka obrys na ziemi z tabliczka.
func _refresh() -> void:
	for gear: StringName in GEAR:
		var state := "ready" if has(gear) else "empty"
		if _models.has(gear) and _models[gear].get_meta("state") == state:
			continue
		if _models.has(gear):
			(_models[gear] as Node).queue_free()
		var model := Node3D.new()
		model.set_meta("state", state)
		add_child(model)
		model.global_transform = Transform3D(_center.global_basis, point_of(gear))
		if has(gear):
			_build(model, gear)
		else:
			B.box(model, Vector3(0.05, 0.75, 0.05), Vector3.ZERO, Color("7a5a3a"), false)
			B.box(model, Vector3(0.75, 0.4, 0.04), Vector3(0, 0.6, 0), Color("ece7da"), false)
			B.sign_text(model, "TU BĘDZIE", Vector3(0, 0.88, 0.03), 0.12, Color("2b2b2b"))
			B.sign_text(model, tr(GEAR[gear]["name"]).to_upper(), Vector3(0, 0.72, 0.03), 0.16, Color("b3282d"))
		_models[gear] = model


static func _build(model: Node3D, gear: StringName) -> void:
	match gear:
		&"mattress":
			B.box(model, Vector3(1.1, 0.12, 2.1), Vector3.ZERO, Color("7a5a3a"), false)
			B.box(model, Vector3(1.05, 0.2, 2.0), Vector3(0, 0.12, 0), Color("c9c2ae"), false)
			for i in 6:
				B.box(model, Vector3(1.06, 0.205, 0.08), Vector3(0, 0.12, -0.8 + i * 0.32), Color("6f86a8"), false)
			B.box(model, Vector3(0.7, 0.12, 0.4), Vector3(0, 0.32, -0.75), Color("ece7da"), false)
			B.cylinder(model, 0.16, 0.01, Vector3(0.2, 0.325, 0.4), Color("a08a5a"), false)
		&"stash":
			for x: float in [-0.45, 0.45]:
				B.box(model, Vector3(0.88, 1.5, 0.5), Vector3(x, 0, 0), Color("5f7a6a"), false)
				B.box(model, Vector3(0.8, 1.4, 0.02), Vector3(x, 0.05, 0.255), Color("6f8c7a"), false)
				B.box(model, Vector3(0.04, 0.14, 0.04), Vector3(x + 0.3, 0.75, 0.28), Color("2b2b2b"), false)
				for i in 3:
					B.box(model, Vector3(0.4, 0.02, 0.01), Vector3(x, 1.2 + i * 0.06, 0.27), Color("2b2b2b"), false)
			B.sign_text(model, "NIE RUSZAĆ. BHP", Vector3(-0.45, 1.05, 0.275), 0.09, Color("ece7da"))
		&"still":
			B.cylinder(model, 0.34, 0.12, Vector3(0, 0, 0.0), Color("2b2b2b"), false)
			B.glow(model, Vector3(0.3, 0.05, 0.3), Vector3(0, 0.1, 0), Color("5a9dff"))
			B.cylinder(model, 0.3, 0.6, Vector3(0, 0.18, 0), Color("aeb6bb"), false)
			B.cylinder(model, 0.12, 0.25, Vector3(0, 0.78, 0), Color("c4662f"), false)
			B.box(model, Vector3(0.05, 0.05, 0.75), Vector3(0, 0.98, 0.35), Color("c4662f"), false)
			B.box(model, Vector3(0.05, 0.6, 0.05), Vector3(0, 0.42, 0.7), Color("c4662f"), false)
			B.cylinder(model, 0.14, 0.42, Vector3(0, 0, 0.7), Color("cfe3dc"), false)
		&"stove":
			for x: float in [-0.3, 0.3]:
				for z: float in [-0.2, 0.2]:
					B.box(model, Vector3(0.06, 0.2, 0.06), Vector3(x, 0, z), Color("2b2b2b"), false)
			B.box(model, Vector3(0.8, 0.6, 0.6), Vector3(0, 0.2, 0), Color("3a3a3c"), false)
			B.box(model, Vector3(0.86, 0.05, 0.66), Vector3(0, 0.8, 0), Color("55565a"), false)
			B.box(model, Vector3(0.36, 0.26, 0.03), Vector3(0, 0.35, 0.31), Color("55565a"), false)
			B.glow(model, Vector3(0.26, 0.05, 0.02), Vector3(0, 0.4, 0.33), Color("ff7a2a"))
			B.cylinder(model, 0.07, 1.8, Vector3(-0.25, 0.85, -0.15), Color("55565a"), false)
			B.cylinder(model, 0.18, 0.05, Vector3(0.15, 0.85, 0.05), Color("2b2b2b"), false)
