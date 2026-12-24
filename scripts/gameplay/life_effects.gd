class_name LifeEffects
extends LifeModule
## Drobinki i kopniecia kamery przy tym, co sie dzieje we wsi. Jak LifeSounds: niczego nie zmienia,
## tylko patrzy na wiadomosci i stan graczy, wiec kazdy widzi to samo.

const QuestData := preload("res://scripts/quests/quest_data.gd")
const EmptiesModel := preload("res://scripts/gameplay/empties_model.gd")
## Reklamowka wzgledem stop gracza, przed obrotem.
const BAG := Vector3(0.28, 0.75, -0.25)
const DUST_STRIDE := 1.15
const SNORE_SECONDS := 2.6
## Od tej predkosci kurzy sie za butami.
const DUST_SPEED := 5.2

var _before := {}
var _ran := {}
var _snore_in := {}


func _ready() -> void:
	set_process(DisplayServer.get_name() != "headless")
	if is_processing():
		for chimney: Node3D in life.in_village("chimney"):
			Effects.smoke(chimney)


func apply(message: Dictionary) -> void:
	if not is_processing():
		return
	match String(message.a):
		"spot":
			if message.k == &"":
				_picked(int(message.i))
		"sip":
			var player := life.world.player_of(int(message.o))
			if player != null and float(Catalog.PRODUCTS[StringName(message.p)]["promile"]) > 0.0:
				Effects.burst(Effects.Kind.FOAM, self, _in_front(player, 1.25))
		"scratched":
			var lucky := life.world.player_of(int(message.o))
			if lucky != null and message.p != &"":
				Effects.burst(Effects.Kind.STARS, self, _in_front(lucky, 1.4), 3.0 if message.p == &"flask" else 1.0)
				Effects.burst(Effects.Kind.COINS, self, _in_front(lucky, 1.2), 3.0 if message.p == &"flask" else 1.0)
		"clink":
			var one := life.world.player_of(int(message.o))
			var two := life.world.player_of(int(message.w))
			if one != null and two != null:
				Effects.burst(Effects.Kind.FOAM, self, Gestures.meeting_point(one, two), 2.0)
		"q_chop":
			var block := QuestData.WOOD_BLOCK + Vector3.UP * 0.6
			Effects.burst(Effects.Kind.CHIPS, self, block, 1.0 if message.h else 0.3)
			_kick(int(message.o), 0.35)
			if int(message.o) == Net.local_id():
				life.world.local_player().hands.swing()
		"q_hen":
			Effects.burst(Effects.Kind.FEATHERS, self, (message.p as Vector3) + Vector3.UP * 0.4)
		"kick_hen":
			Effects.burst(Effects.Kind.FEATHERS, self, (message.p as Vector3) + Vector3.UP * 0.4, 1.8)
		"kick_can":
			Effects.burst(Effects.Kind.DUST, self, life.spot_nodes[int(message.i)].global_position + Vector3.UP * 0.1, 0.6)
		"fall":
			_crash(int(message.o))
		"bin":
			if float(message.t) > 0.0:
				Effects.burst(Effects.Kind.DUST, self, life.bin_position(int(message.i)) + Vector3.UP * 1.1)


## Kurz tam, gdzie padl, i gwiazdki nad glowa, dopoki lezy.
func _crash(peer: int) -> void:
	await get_tree().create_timer(0.45, false).timeout
	var player := life.world.player_of(peer)
	if player == null:
		return
	Effects.burst(Effects.Kind.DUST, self, player.global_position + Vector3.UP * 0.1, 2.0)
	for i in 2:
		await get_tree().create_timer(0.35, false).timeout
		if is_instance_valid(player) and player.is_fallen():
			Effects.burst(Effects.Kind.STARS, self, player.head_place() + Vector3.UP * 0.4, 0.6)


## Puszka leci do tego, kto stoi najblizej: gracza albo Mietka.
func _picked(index: int) -> void:
	var kind := life.spots[index]
	if kind == &"":
		return
	var at := life.spot_nodes[index].global_position
	var taker: Node3D = life.rival.npc_body()
	var closest := at.distance_to(taker.global_position)
	for player: Player in life.world.players():
		var distance := player.global_position.distance_to(at)
		if distance < closest:
			closest = distance
			taker = player
	if closest > Life.HOST_REACH:
		return
	_fly(EmptiesModel.make(kind, index), at, taker)


func _fly(model: Node3D, at: Vector3, taker: Node3D) -> void:
	add_child(model)
	model.global_position = at
	Effects.burst(Effects.Kind.SPARK, self, at + Vector3.UP * 0.12)
	# Cialo gracza sie nie obraca, robi to tylko jego model.
	if taker == life.world.local_player():
		(taker as Player).hands.grab()
	Effects.fly_to(model, taker, Basis(Vector3.UP, (taker as Player).yaw) * BAG if taker is Player else Vector3.UP * 0.75)


func _process(delta: float) -> void:
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if zul != null:
			_compare(player, zul)
			if player.hands != null:
				player.hands.fill(zul.empties, zul.bag_capacity())
			_snore(player, zul, delta)
		_kick_up_dust(player, delta)


func _compare(player: Player, zul: ZulState) -> void:
	var now := { "money": zul.money, "down": zul.is_passed_out(), "hits": player.hits_taken }
	var before: Dictionary = _before.get(player.peer_id, now)
	_before[player.peer_id] = now
	if now.money > before.money:
		Effects.burst(Effects.Kind.COINS, self, _in_front(player, 1.0), clampf((now.money - before.money) / 300.0, 0.4, 2.0))
	if now.down and not before.down:
		Effects.burst(Effects.Kind.DUST, self, player.global_position + Vector3.UP * 0.1, 2.0)
	if now.hits != before.hits:
		Effects.burst(Effects.Kind.STARS, self, player.global_position + Vector3.UP * 1.7)


func _snore(player: Player, zul: ZulState, delta: float) -> void:
	if not zul.is_passed_out():
		_snore_in.erase(player.peer_id)
		return
	_snore_in[player.peer_id] = float(_snore_in.get(player.peer_id, 1.0)) - delta
	if _snore_in[player.peer_id] <= 0.0:
		_snore_in[player.peer_id] = SNORE_SECONDS
		Effects.burst(Effects.Kind.SNORE, self, player.global_position + Vector3.UP * 0.7)


func _kick_up_dust(player: Player, delta: float) -> void:
	var speed := player.ground_speed()
	if speed < DUST_SPEED:
		_ran[player.peer_id] = 0.0
		return
	_ran[player.peer_id] = float(_ran.get(player.peer_id, 0.0)) + speed * delta
	if _ran[player.peer_id] >= DUST_STRIDE:
		_ran[player.peer_id] = 0.0
		Effects.burst(Effects.Kind.DUST, self, player.global_position + Vector3.UP * 0.08, 0.5)


## Punkt przed twarza gracza, zeby on sam tez cos zobaczyl.
func _in_front(player: Player, height: float) -> Vector3:
	return player.global_position + Vector3.UP * height - Basis(Vector3.UP, player.yaw).z * 0.7


func _kick(peer: int, amount: float) -> void:
	if peer == Net.local_id():
		life.world.local_player().kick_camera(amount)


## Do zrzutow: wszystkie drobinki obok siebie, wciaz od nowa.
func show_all() -> void:
	while is_inside_tree():
		var player := life.world.local_player()
		if player != null:
			var facing := Basis(Vector3.UP, player.yaw)
			_fly(EmptiesModel.make(&"can", 1), player.global_position + facing * Vector3(-0.4, 0.05, -2.2), player)
			for kind: int in Effects.Kind.values():
				var at := Vector3((kind % 5 - 2) * 0.75, 1.1 if kind < 5 else 1.9, -2.6)
				Effects.burst(kind as Effects.Kind, self, player.global_position + facing * at)
		await get_tree().create_timer(0.1, false).timeout
