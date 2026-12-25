class_name Items
extends Node3D
## Wszystkie przedmioty w swiecie i ich synchronizacja. Kazdy komputer buduje te same przedmioty
## startowe z tymi samymi numerami, a potem wymienia tylko zmiany:
## - "pick": gracz prosi gospodarza o przedmiot; gospodarz odpowiada "held" albo nic,
## - "release": trzymajacy odklada albo rzuca; gospodarz rozsyla "released",
## - "hit" i "bump": wlasciciel lecacego przedmiotu zglasza trafienie gracza i stuk,
## - "spawn" / "gone": gospodarz tworzy albo usuwa przedmiot w trakcie gry,
## - "sync": gospodarz wysyla nowemu graczowi stan wszystkich przedmiotow.

## Przedmioty tworzone w trakcie gry dostaja numery od tej liczby, zeby nie zderzyc sie ze startowymi.
const FIRST_DYNAMIC_ID := 1000

var world: World
var _items := {}
var _known_peers := {}
var _next_dynamic := FIRST_DYNAMIC_ID


## Przedmiot z nazwy typu. Nowy rodzaj przedmiotu dopisz tutaj.
static func make(type: String) -> Item:
	match type:
		"crate":
			return Crate.new()
		"ball":
			return Ball.new()
	return null


func _ready() -> void:
	for i in Field.ITEMS.size():
		var type: String = Field.ITEMS[i][0]
		var item := make(type)
		var spot: Vector3 = Field.ITEMS[i][1]
		_add(item, i + 1, type, Transform3D(Basis.IDENTITY, spot + Vector3.UP * (item.bottom + 0.01)))
	Net.item_message.connect(_on_message)
	Net.item_state.connect(_on_state)
	Net.players_changed.connect(_on_players_changed)
	for id: int in Net.players:
		_known_peers[id] = true


func _add(item: Item, id: int, type: String, xf: Transform3D) -> void:
	item.item_id = id
	item.type = type
	item.name = "%s%d" % [type.capitalize(), id]
	item.items = self
	item.spawn_transform = xf
	item.transform = xf
	_items[id] = item
	add_child(item)


func _remove(id: int) -> void:
	var item := item_by_id(id)
	if item != null:
		_items.erase(id)
		item.queue_free()


func item_by_id(id: int) -> Item:
	return _items.get(id) as Item


func count() -> int:
	return _items.size()


func player_of(peer: int) -> Player:
	return world.player_of(peer) if world != null else null


func held_by(peer: int) -> Item:
	for item: Item in _items.values():
		if item.holder == peer:
			return item
	return null


# --- Prosby lokalnego gracza --------------------------------------------------

func request_pick(item: Item) -> void:
	if item.is_held() or held_by(Net.local_id()) != null:
		return
	if Net.is_host() or not Net.is_online():
		_grant_pick(Net.local_id(), item)
	else:
		Net.send_item({ "a": "pick", "i": item.item_id }, 1)


## Trzymajacy puszcza przedmiot od razu u siebie, a reszta dowiaduje sie przez gospodarza.
func release(item: Item, xf: Transform3D, linear: Vector3, angular: Vector3, placed := false) -> void:
	var me := Net.local_id()
	if item.holder != me:
		return
	item.set_released(me, xf, linear, angular, placed)
	# Swiezo rzucony przedmiot nie zderza sie z rzucajacym, nawet gdy ten patrzy pod nogi.
	var thrower := player_of(me)
	if thrower != null:
		item.add_collision_exception_with(thrower)
		get_tree().create_timer(Item.THROWER_GRACE).timeout.connect(func():
			if is_instance_valid(item) and is_instance_valid(thrower):
				item.remove_collision_exception_with(thrower))
	var message := { "a": "release", "i": item.item_id, "p": xf.origin, "q": xf.basis.get_rotation_quaternion(), "k": placed }
	if Net.is_host():
		message.a = "released"
		message.o = me
		Net.send_item(message)
	elif Net.is_online():
		Net.send_item(message, 1)


func send_state(item: Item, state: Dictionary, reliable: bool) -> void:
	Net.send_item_state(item.item_id, state, reliable)


## Wlasciciel slyszy stuk od razu, pozostali dostaja wiadomosc, bo u nich przedmiot nie liczy zderzen.
func report_bump(item: Item, speed: float) -> void:
	item.play_bump(speed)
	Net.send_item({ "a": "bump", "i": item.item_id, "s": speed })


func report_hit(victim: int, push: Vector3) -> void:
	_apply_hit(victim, push)
	Net.send_item({ "a": "hit", "v": victim, "d": push })


# --- Gospodarz ----------------------------------------------------------------

## Gospodarz tworzy nowy przedmiot i rozsyla go wszystkim.
func host_spawn(type: String, xf: Transform3D) -> Item:
	var item := make(type)
	var id := _next_dynamic
	_next_dynamic += 1
	_add(item, id, type, xf)
	Net.send_item({ "a": "spawn", "i": id, "t": type, "p": xf.origin, "q": xf.basis.get_rotation_quaternion() })
	return item


func host_remove(item: Item) -> void:
	Net.send_item({ "a": "gone", "i": item.item_id })
	_remove(item.item_id)


## Przedmioty, ktorych nikt nie trzyma, w tej odleglosci.
func loose_near(point: Vector3, distance: float) -> Array[Item]:
	var found: Array[Item] = []
	for item: Item in _items.values():
		if not item.is_held() and item.global_position.distance_to(point) <= distance:
			found.append(item)
	return found


## Kopniety przedmiot przejmuje gospodarz i to on liczy dalej jego lot.
func host_push(item: Item, push: Vector3) -> void:
	var xf := item.global_transform
	item.set_released(Net.local_id(), xf, push, Vector3(push.z, 0.0, -push.x) * 1.5)
	Net.send_item({ "a": "released", "i": item.item_id, "o": Net.local_id(), "p": xf.origin, "q": xf.basis.get_rotation_quaternion() })


## Odklada przedmiot w inne miejsce, na przyklad pilke na srodek boiska.
func host_place(item: Item, at: Vector3) -> void:
	item.set_released(Net.local_id(), Transform3D(Basis.IDENTITY, at), Vector3.ZERO, Vector3.ZERO)
	Net.send_item({ "a": "released", "i": item.item_id, "o": Net.local_id(), "p": at, "q": Quaternion.IDENTITY })


func _grant_pick(peer: int, item: Item) -> void:
	if item.is_held() or held_by(peer) != null:
		return
	item.set_held(peer)
	Net.send_item({ "a": "held", "i": item.item_id, "h": peer })


func _on_players_changed() -> void:
	if not Net.is_host():
		return
	for id: int in Net.players:
		if not _known_peers.has(id):
			_known_peers[id] = true
			# Odroczone, zeby nowy gracz najpierw dostal start gry i zbudowal swiat.
			_send_sync.call_deferred(id)
	for id: int in _known_peers.keys():
		if not Net.players.has(id):
			_known_peers.erase(id)
			_drop_items_of(id)


## Przedmioty gracza, ktory wyszedl, przejmuje gospodarz i zostawia tam, gdzie byly.
func _drop_items_of(peer: int) -> void:
	for item: Item in _items.values():
		if item.holder == peer or item.owner_peer == peer:
			var xf := item.global_transform
			item.set_released(1, xf, Vector3.ZERO, Vector3.ZERO)
			Net.send_item({ "a": "released", "i": item.item_id, "o": 1, "p": xf.origin, "q": xf.basis.get_rotation_quaternion() })


func _send_sync(peer: int) -> void:
	var list := []
	for item: Item in _items.values():
		list.append({ "i": item.item_id, "t": item.type, "h": item.holder, "o": item.owner_peer,
			"p": item.global_position, "q": item.global_basis.get_rotation_quaternion() })
	Net.send_item({ "a": "sync", "l": list }, peer)


# --- Wiadomosci -----------------------------------------------------------------

func _on_message(sender: int, message: Dictionary) -> void:
	var item := item_by_id(int(message.get("i", 0)))
	match String(message.get("a", "")):
		"pick":
			if Net.is_host() and item != null:
				_grant_pick(sender, item)
		"release":
			if Net.is_host() and item != null and item.holder == sender:
				item.set_released(sender, _xf(message), Vector3.ZERO, Vector3.ZERO, bool(message.get("k", false)))
				message.a = "released"
				message.o = sender
				Net.send_item(message)
		"held":
			if sender == 1 and item != null:
				item.set_held(int(message.h))
		"released":
			# Puszczajacy juz to zrobil u siebie.
			if sender == 1 and item != null and int(message.o) != Net.local_id():
				item.set_released(int(message.o), _xf(message), Vector3.ZERO, Vector3.ZERO, bool(message.get("k", false)))
		"bump":
			if item != null and sender == item.owner_peer:
				item.play_bump(float(message.get("s", 0.0)))
		"hit":
			_apply_hit(int(message.get("v", 0)), message.get("d", Vector3.ZERO) as Vector3)
		"spawn":
			if sender == 1:
				_spawn_local(int(message.i), String(message.t), _xf(message))
		"gone":
			if sender == 1:
				_remove(int(message.i))
		"sync":
			if sender == 1:
				_apply_sync(message.get("l", []))


func _spawn_local(id: int, type: String, xf: Transform3D) -> Item:
	if not _items.has(id):
		var item := make(type)
		if item == null:
			push_error("Nieznany typ przedmiotu: %s" % type)
			return null
		_add(item, id, type, xf)
	return _items[id]


## Stan wszystkich przedmiotow po dolaczeniu w trakcie gry. Czego nie ma na liscie, tego nie ma w grze
## (np. startowy przedmiot, ktory gospodarz juz usunal).
func _apply_sync(list: Array) -> void:
	var listed := {}
	for entry: Dictionary in list:
		var id := int(entry.i)
		listed[id] = true
		var item := _spawn_local(id, String(entry.t), _xf(entry))
		if item == null:
			continue
		if int(entry.h) != 0:
			item.set_held(int(entry.h))
		else:
			item.set_released(int(entry.o), _xf(entry), Vector3.ZERO, Vector3.ZERO)
	for id: int in _items.keys():
		if not listed.has(id):
			_remove(id)


func _on_state(sender: int, id: int, state: Dictionary) -> void:
	var item := item_by_id(id)
	if item != null:
		item.receive_state(sender, state)


func _apply_hit(victim: int, push: Vector3) -> void:
	var player := player_of(victim)
	if player != null:
		player.take_hit(push)


static func _xf(message: Dictionary) -> Transform3D:
	return Transform3D(Basis(message.get("q", Quaternion.IDENTITY) as Quaternion), message.get("p", Vector3.ZERO) as Vector3)
