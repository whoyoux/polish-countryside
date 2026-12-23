class_name Life
extends Node3D
## Zycie zula w swiecie gry: puszki lezace po wsi, smietniki, sklep, picie i stan kazdego gracza.
## O wszystkim decyduje gospodarz. Gracze wysylaja prosby, a dostaja wynik:
## - prosby: "collect", "search", "sell", "buy", "consume", "reset",
## - "sync": caly stan, gdy ktos wchodzi do gry,
## - "spot" i "bin": zmiana w jednym miejscu z puszka albo w smietniku,
## - "zul": stan jednego gracza, "said": kwestia postaci, "note": komunikat, "move": pobudka gdzie indziej.
## Zasady i liczby sa w ZulState, Catalog i DayRules.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const EmptiesModel := preload("res://scripts/gameplay/empties_model.gd")
const Npc := preload("res://scripts/npc/npc.gd")

## Tekst na ekranie: kto mowi (albo pusto) i co. Oba to polskie klucze tlumaczen.
signal subtitle(who: String, text: String)
signal shop_opened
## Pani Magda odpowiada na zakupy.
signal shop_said(text: String)

const EMPTY_NAMES := {
	&"can": "puszkę",
	&"crushed_can": "zgniecioną puszkę",
	&"plastic_bottle": "plastikową butelkę",
	&"glass_bottle": "szklaną butelkę",
}
## Co lezy na ziemi i jak czesto (wagi).
const LITTER := { &"can": 60, &"crushed_can": 10, &"plastic_bottle": 18, &"glass_bottle": 12 }
const START_LITTER := 26
const MAX_LITTER := 30
const RESPAWN_SECONDS := 6.0
## Puszka nie pojawia sie na oczach gracza.
const RESPAWN_DISTANCE := 10.0
const BIN_SECONDS := 60.0
const BIN_EMPTY_CHANCE := 0.25
const STATE_SECONDS := 0.5
## Gospodarz widzi innych z opoznieniem, wiec sprawdza odleglosc z zapasem.
const HOST_REACH := 5.0
const REACH := 2.6
const TALK_REACH := 3.4
const TOO_DRUNK := 3.0

var world: World
var village: Node3D
## Zmienia ja dopiero zegar dnia (E03-03).
var day := 1
## Rodzaj opakowania w kazdym miejscu albo &"".
var spots: Array[StringName] = []
## Sekundy, po ktorych smietnik da sie znowu przeszukac.
var bins: Array[float] = []
## To, na co patrzy lokalny gracz: { type, index, point }. Puste, gdy nic.
var target := {}

var _zuls := {}
## Stan graczy, ktorzy wyszli. Po powrocie dostaja go z powrotem.
var _left := {}
var _keys := {}
var _spot_nodes: Array[Node3D] = []
var _bin_nodes: Array[Node3D] = []
var _models := {}
var _respawn_in := RESPAWN_SECONDS
var _state_in := 0.0


func _ready() -> void:
	# Po graczu, bo dopisujemy sie do podpowiedzi, ktore on co krok czysci.
	process_physics_priority = 10
	for node: Node in _in_village("can_spot"):
		_spot_nodes.append(node as Node3D)
		spots.append(&"")
	for node: Node in _in_village("trash_bin"):
		_bin_nodes.append(node as Node3D)
		bins.append(0.0)
	Net.game_message.connect(_on_message)
	Net.players_changed.connect(_on_players_changed)
	_on_players_changed()
	if _is_authority():
		for i in START_LITTER:
			_drop_litter(false)
		Net.send_game(_sync_message())


func _in_village(group: String) -> Array:
	return get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return village.is_ancestor_of(node))


func _is_authority() -> bool:
	return Net.is_host() or not Net.is_online()


func zul_of(peer: int) -> ZulState:
	return _zuls.get(peer) as ZulState


func local_zul() -> ZulState:
	return zul_of(Net.local_id())


func litter_count() -> int:
	return spots.size() - spots.count(&"")


# --- Prosby lokalnego gracza --------------------------------------------------

func request(message: Dictionary) -> void:
	if _is_authority():
		_handle_request(Net.local_id(), message)
	else:
		Net.send_game(message, 1)


func _physics_process(delta: float) -> void:
	if _is_authority():
		_host_tick(delta)
	target = {}
	var player := world.local_player()
	var zul := local_zul()
	if player == null or zul == null:
		return
	_apply_to_players()
	if not player.has_control():
		return
	if zul.is_out():
		player.hints = [[Keybinds.label_of("interact"), tr("Zacznij od nowa")]]
		if Input.is_action_just_pressed("interact"):
			request({ "a": "reset" })
		return
	if zul.is_passed_out():
		player.hints = []
		return
	if Input.is_action_just_pressed("drink"):
		_consume_first(zul, true)
	elif Input.is_action_just_pressed("eat"):
		_consume_first(zul, false)
	if player.focus != null or player.items.held_by(player.peer_id) != null:
		return
	target = _find_target(player)
	if target.is_empty():
		return
	player.hints = [[Keybinds.label_of("interact"), _hint_for(target)]]
	if Input.is_action_just_pressed("interact"):
		_use_target()


func _apply_to_players() -> void:
	for player: Player in world.players():
		var zul := zul_of(player.peer_id)
		if zul != null:
			player.lying = not zul.can_act()
			player.speed_scale = zul.speed_multiplier()
			player.sway = zul.sway()


## Pierwszy pasujacy towar z kieszeni: alkohol albo jedzenie.
static func first_product(zul: ZulState, drink: bool) -> StringName:
	for product: StringName in Catalog.PRODUCTS:
		if zul.products.get(product, 0) > 0 and (Catalog.PRODUCTS[product]["promile"] > 0.0) == drink:
			return product
	return &""


func _consume_first(zul: ZulState, drink: bool) -> void:
	var product := first_product(zul, drink)
	if product != &"":
		request({ "a": "consume", "p": product })


## Rzecz najblizej celownika, ktora jest w zasiegu i ktorej nic nie zaslania.
func _find_target(player: Player) -> Dictionary:
	var eye := player.global_position + Vector3.UP * player.head.position.y
	var aim := -Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)).z
	var best := {}
	var best_miss := INF
	for entry: Dictionary in _candidates():
		var point: Vector3 = entry.point
		var along := (point - eye).dot(aim)
		if along < 0.2 or eye.distance_to(point) > float(entry.reach):
			continue
		var miss := (eye + aim * along).distance_to(point)
		if miss > float(entry.size) + along * 0.06 or miss >= best_miss or not _sees(player, eye, point, float(entry.size)):
			continue
		best = entry
		best_miss = miss
	return best


func _candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in spots.size():
		if spots[i] != &"":
			found.append({ "type": "spot", "index": i, "point": _spot_nodes[i].global_position + Vector3.UP * 0.1, "reach": REACH, "size": 0.3 })
	for i in bins.size():
		found.append({ "type": "bin", "index": i, "point": _bin_nodes[i].global_position + Vector3.UP * 0.7, "reach": REACH, "size": 0.6 })
	for npc: Node in _in_village("npc"):
		var height := 0.6 if npc.npc_id == &"dog" else 1.3
		found.append({ "type": "npc", "node": npc, "point": (npc as Node3D).global_position + Vector3.UP * height, "reach": TALK_REACH, "size": 0.55 })
	return found


func _sees(player: Player, eye: Vector3, point: Vector3, size: float) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eye, point, Item.LAYER_WORLD, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) <= size


func _hint_for(what: Dictionary) -> String:
	match String(what.type):
		"spot":
			return tr("Podnieś %s") % tr(EMPTY_NAMES[spots[what.index]])
		"bin":
			return tr("Przeszukaj śmietnik") if bins[what.index] <= 0.0 else tr("Śmietnik jest pusty")
	return tr("Zakupy") if what.node.npc_id == &"magda" else tr("Zagadaj")


func _use_target() -> void:
	match String(target.type):
		"spot":
			request({ "a": "collect", "i": target.index })
		"bin":
			if bins[target.index] <= 0.0:
				request({ "a": "search", "i": target.index })
		"npc":
			var npc: Npc = target.node
			if npc.npc_id == &"magda":
				shop_opened.emit()
				shop_said.emit(npc.say("too_drunk" if local_zul().promile >= TOO_DRUNK else "greet"))
			else:
				subtitle.emit(npc.display_name, npc.say())


# --- Gospodarz ----------------------------------------------------------------

func _host_tick(delta: float) -> void:
	var sobering := DayRules.sobering_multiplier(day)
	for zul: ZulState in _zuls.values():
		zul.tick(delta, sobering)
	for i in bins.size():
		if bins[i] > 0.0:
			bins[i] = maxf(bins[i] - delta, 0.0)
			if bins[i] == 0.0:
				Net.send_game({ "a": "bin", "i": i, "t": 0.0 })
	_respawn_in -= delta
	if _respawn_in <= 0.0:
		_respawn_in = RESPAWN_SECONDS
		if litter_count() < MAX_LITTER:
			_drop_litter(true)
	_state_in -= delta
	if _state_in <= 0.0:
		_state_in = STATE_SECONDS
		for peer: int in _zuls:
			_send_zul(peer)


func _handle_request(peer: int, message: Dictionary) -> void:
	var zul := zul_of(peer)
	var player := world.player_of(peer)
	if zul == null or player == null:
		return
	var index := int(message.get("i", -1))
	var product := StringName(message.get("p", ""))
	match String(message.get("a", "")):
		"collect":
			if index < 0 or index >= spots.size() or spots[index] == &"" or not _near(player, _spot_nodes[index]):
				return
			if zul.collect(spots[index]):
				_set_spot(index, &"")
				Net.send_game({ "a": "spot", "i": index, "k": &"" })
			elif zul.can_act():
				_tell(peer, { "a": "note", "t": "Reklamówka jest pełna. Oddaj puszki u pani Magdy." })
		"search":
			if index < 0 or index >= bins.size() or bins[index] > 0.0 or not zul.can_act() or not _near(player, _bin_nodes[index]):
				return
			bins[index] = BIN_SECONDS
			Net.send_game({ "a": "bin", "i": index, "t": BIN_SECONDS })
			_search_bin(peer, zul)
		"sell":
			if _at_counter(player) and zul.sell_empties() > 0:
				_magda_says(peer, "empties")
		"buy":
			if not _at_counter(player) or not zul.can_act() or not Catalog.PRODUCTS.has(product):
				return
			_magda_says(peer, "sold" if zul.buy(product) else "no_money")
		"consume":
			zul.consume(product)
		"reset":
			if zul.is_out():
				zul.reset()
				_tell(peer, { "a": "move", "p": player.spawn_point })
	_send_zul(peer)


func _search_bin(peer: int, zul: ZulState) -> void:
	if randf() < BIN_EMPTY_CHANCE:
		_tell(peer, { "a": "note", "t": "Same obierki." })
		return
	var found := 0
	for i in randi_range(1, 3):
		if zul.collect(_random_litter()):
			found += 1
	_tell(peer, { "a": "note", "t": "Coś się znalazło!" if found > 0 else "Reklamówka jest pełna. Oddaj puszki u pani Magdy." })


func _near(player: Player, node: Node3D) -> bool:
	return player.global_position.distance_to(node.global_position) <= HOST_REACH


func _at_counter(player: Player) -> bool:
	return _near(player, _in_village("shop_counter")[0])


func _magda_says(peer: int, topic: String) -> void:
	_tell(peer, { "a": "said", "t": topic })


static func _random_litter() -> StringName:
	var total := 0
	for weight: int in LITTER.values():
		total += weight
	var roll := randi() % total
	for kind: StringName in LITTER:
		roll -= LITTER[kind]
		if roll < 0:
			return kind
	return &"can"


## Kladzie nowe opakowanie w losowym pustym miejscu.
func _drop_litter(away_from_players: bool) -> void:
	var free: Array[int] = []
	for i in spots.size():
		if spots[i] == &"" and not (away_from_players and _player_within(_spot_nodes[i].global_position, RESPAWN_DISTANCE)):
			free.append(i)
	if free.is_empty():
		return
	var index: int = free.pick_random()
	_set_spot(index, _random_litter())
	Net.send_game({ "a": "spot", "i": index, "k": spots[index] })


func _player_within(point: Vector3, distance: float) -> bool:
	for player: Player in world.players():
		if player.global_position.distance_to(point) < distance:
			return true
	return false


## Po urwanym filmie budzi sie w losowym miejscu wsi.
func _on_woke_up(peer: int) -> void:
	var spot: Node3D = _spot_nodes.pick_random()
	_tell(peer, { "a": "move", "p": spot.global_position + Vector3.UP * 0.05 })
	_tell(peer, { "a": "note", "t": "Gdzie ja jestem? I gdzie moje puszki?" })
	_send_zul(peer)


func _send_zul(peer: int) -> void:
	Net.send_game({ "a": "zul", "o": peer, "z": zul_of(peer).to_dict() })


## Wiadomosc dla jednego gracza, takze gdy to sam gospodarz.
func _tell(peer: int, message: Dictionary) -> void:
	if peer == Net.local_id():
		_apply(message)
	else:
		Net.send_game(message, peer)


func _on_players_changed() -> void:
	for id: int in Net.players:
		if _zuls.has(id):
			continue
		var zul := ZulState.new()
		_zuls[id] = zul
		_keys[id] = NetSession.slot_key(Net.players[id].name, Net.players[id].steam_id)
		if _is_authority():
			if _left.has(_keys[id]):
				zul.from_dict(_left[_keys[id]])
				_left.erase(_keys[id])
			zul.woke_up.connect(_on_woke_up.bind(id))
			if id != Net.local_id():
				# Odroczone, zeby nowy gracz najpierw dostal start gry i zbudowal swiat.
				_send_sync.call_deferred(id)
	for id: int in _zuls.keys():
		if not Net.players.has(id):
			_left[_keys[id]] = zul_of(id).to_dict()
			_zuls.erase(id)
			_keys.erase(id)


func _send_sync(peer: int) -> void:
	if Net.players.has(peer):
		Net.send_game(_sync_message(), peer)


func _sync_message() -> Dictionary:
	var all := {}
	for peer: int in _zuls:
		all[peer] = zul_of(peer).to_dict()
	return { "a": "sync", "s": Array(spots), "b": Array(bins), "z": all }


# --- Wiadomosci -----------------------------------------------------------------

func _on_message(sender: int, message: Dictionary) -> void:
	if _is_authority():
		_handle_request(sender, message)
	elif sender == 1:
		_apply(message)


func _apply(message: Dictionary) -> void:
	match String(message.get("a", "")):
		"sync":
			for i in mini(spots.size(), message.s.size()):
				_set_spot(i, message.s[i])
			for i in mini(bins.size(), message.b.size()):
				bins[i] = message.b[i]
			for peer: int in message.z:
				if _zuls.has(peer):
					zul_of(peer).from_dict(message.z[peer])
		"spot":
			_set_spot(int(message.i), message.k)
		"bin":
			bins[int(message.i)] = float(message.t)
		"zul":
			if _zuls.has(int(message.o)):
				zul_of(int(message.o)).from_dict(message.z)
		"move":
			var player := world.local_player()
			if player != null:
				player.teleport(message.p)
		"note":
			subtitle.emit("", String(message.t))
		"said":
			for npc: Node in _in_village("npc"):
				if npc.npc_id == &"magda":
					shop_said.emit(npc.say(String(message.t)))


func _set_spot(index: int, kind: StringName) -> void:
	if spots[index] == kind:
		return
	spots[index] = kind
	if _models.has(index):
		(_models[index] as Node).queue_free()
		_models.erase(index)
	if kind != &"":
		var model := EmptiesModel.make(kind, index)
		_models[index] = model
		add_child(model)
		model.global_position = _spot_nodes[index].global_position
