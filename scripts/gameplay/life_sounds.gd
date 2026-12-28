class_name LifeSounds
extends LifeModule
## Dzwieki tego, co gracze i postacie robia we wsi. Nie zmienia zasad: podsluchuje wiadomosci
## i porownuje stan graczy z poprzednia klatka, wiec dziala tak samo u gospodarza i u gosci.

const QuestData := preload("res://scripts/quests/quest_data.gd")
## Wnetrze sklepu widziane z gory.
const SHOP := Rect2(-20.0, -16.6, 12.0, 9.2)
const SHOP_DOOR := Vector3(-18.25, 2.2, -7.4)
const BURP_DELAY := 1.5
## Od tylu promili zdarza sie czkawka.
const HICCUP_FROM := 1.4
## Burek szczeka seriami, a miedzy nimi lapie oddech. Inaczej przy jego plocie nie da sie wytrzymac.
const BARKS := Vector2i(2, 4)
const BARK_PAUSE := Vector2(2.5, 5.5)

## Gracz -> to, co bylo widac w jego stanie klatke temu.
var _before := {}
var _inside := {}
var _hiccup_in := {}
var _snore_in := {}
var _carts := {}
var _chasing := Officer.State.PATROL
var _rival_cans := 0
var _dog_in := 3.0
var _barks_left := BARKS.y
var _beat := 0


func _ready() -> void:
	set_process(DisplayServer.get_name() != "headless")


# --- Wiadomosci -------------------------------------------------------------------------

func apply(message: Dictionary) -> void:
	match String(message.a):
		"sip":
			_consumed(int(message.o), StringName(message.p))
		"bin":
			if float(message.t) > 0.0:
				_at(GameSound.Kind.BAG, life.bin_position(int(message.i)))
		"q_chop":
			_at(GameSound.Kind.CHOP, QuestData.WOOD_BLOCK + Vector3.UP * 0.5, 0.0 if message.h else -8.0)
		"q_hen":
			_at(GameSound.Kind.SQUAWK if int(message.h) != 0 else GameSound.Kind.CLUCK, message.p)
		"q_paid":
			if int(message.o) == Net.local_id():
				Music.jingle("reward")
		"scratched":
			if message.p == &"":
				_at_player(GameSound.Kind.PAGE, int(message.o))
			else:
				_at_player(GameSound.Kind.POP, int(message.o))
				_at_player(GameSound.Kind.REGISTER if message.p == &"flask" else GameSound.Kind.COINS, int(message.o))
		"inspector":
			if message.s:
				_at(GameSound.Kind.WHISTLE, life.inspector.npc_body().global_position + Vector3.UP * 1.6, 0.0, 1.25)
		"night":
			_at_player(GameSound.Kind.PAGE, Net.local_id())
		"brew_bang":
			_at(GameSound.Kind.CHOP, life.den.point_of(&"still") + Vector3.UP, 6.0, 0.4)
		"gesture":
			_gestured(int(message.o), StringName(message.g))
		"clink":
			for peer: int in [int(message.o), int(message.w)]:
				_at_player(GameSound.Kind.CLINK, peer, -3.0)
		"kick":
			_at_player(GameSound.Kind.WHOOSH, int(message.o))
		"kick_can":
			_at(GameSound.Kind.CAN_DROP, life.spot_nodes[int(message.i)].global_position, 4.0)
		"kick_hen":
			_at(GameSound.Kind.SQUAWK, message.p)
		"fall":
			_at_player(GameSound.Kind.TUMBLE, int(message.o))
			if int(message.i) >= 0:
				_at_player(GameSound.Kind.CAN_DROP, int(message.o))
		"bitten":
			_at_player(GameSound.Kind.BARK, Net.local_id())
		"dog":
			if message.m == "eat":
				_at_dog(GameSound.Kind.EAT)
			elif message.m == "bark":
				_at_dog(GameSound.Kind.BARK)
				_dog_in = GuardDog.BARK_SECONDS


func _gestured(peer: int, gesture: StringName) -> void:
	match gesture:
		&"wave":
			_at_player(GameSound.Kind.HEY, peer)
		&"point":
			_at_player(GameSound.Kind.WHOOSH, peer, -4.0, 1.5)
		&"sit":
			await get_tree().create_timer(0.45, false).timeout
			_at_player(GameSound.Kind.LAND, peer, -2.0, 0.8)
		&"toast":
			_at_player(GameSound.Kind.CAN_PICK, peer)


func _consumed(peer: int, product: StringName) -> void:
	if float(Catalog.PRODUCTS[product]["promile"]) <= 0.0:
		_at_player(GameSound.Kind.EAT, peer)
		return
	_at_player(GameSound.Kind.CAN_OPEN, peer)
	await get_tree().create_timer(0.35, false).timeout
	_at_player(GameSound.Kind.GULP, peer)
	await get_tree().create_timer(BURP_DELAY, false).timeout
	var zul := life.zul_of(peer)
	if zul != null:
		# Im wiecej w czubie, tym czesciej dluzej.
		_at_player(GameSound.Kind.BURP_BIG if randf() < zul.promile / 3.0 else GameSound.Kind.BURP_SMALL, peer)


# --- Co klatke -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if zul != null:
			_compare(player, zul)
			_grumble(player, zul, delta)
			_roll_cart(player)
	for peer: int in _carts.keys():
		if life.world.player_of(peer) == null:
			_carts.erase(peer)
	_clap()
	_watch_officer()
	_watch_rival()
	_watch_dog(delta)


## Co sie zmienilo u gracza od poprzedniej klatki.
func _compare(player: Player, zul: ZulState) -> void:
	var peer := player.peer_id
	var now := {
		"empties": zul.empties_count(), "glass": int(zul.empties.get(&"glass_bottle", 0)), "scrap": zul.scrap_weight(), "money": zul.money,
		"products": zul.products.values().reduce(func(a: int, b: int) -> int: return a + b, 0) + zul.flask_halves,
		"down": zul.is_passed_out(), "jailed": zul.is_jailed(), "warnings": zul.warnings,
	}
	var before: Dictionary = _before.get(peer, now)
	_before[peer] = now
	if now.empties > before.empties:
		_at_player(GameSound.Kind.GLASS_PICK if now.glass > before.glass else GameSound.Kind.CAN_PICK, peer)
	if now.scrap > before.scrap:
		_at_player(GameSound.Kind.CAN_DROP, peer, 0.0, 0.6)
	if now.empties < before.empties and now.money > before.money:
		_at_player(GameSound.Kind.CAN_CRUSH, peer)
		_at_player(GameSound.Kind.REGISTER, peer)
	elif now.products > before.products and now.money < before.money:
		_at_player(GameSound.Kind.REGISTER, peer, -4.0)
	elif now.money > before.money:
		_at_player(GameSound.Kind.COINS, peer)
	if now.down and not before.down:
		_at_player(GameSound.Kind.TUMBLE, peer)
	if now.jailed and not before.jailed:
		_at_player(GameSound.Kind.CELL_DOOR, peer)
	elif now.warnings > before.warnings:
		_at_player(GameSound.Kind.STAMP, peer)
	var inside := SHOP.has_point(Vector2(player.global_position.x, player.global_position.z))
	if inside != _inside.get(peer, inside):
		_at(GameSound.Kind.SHOP_BELL, SHOP_DOOR, -4.0)
	_inside[peer] = inside


## Czkawka pijanego i chrapanie tego, komu urwal sie film.
func _grumble(player: Player, zul: ZulState, delta: float) -> void:
	var peer := player.peer_id
	if zul.is_passed_out():
		_snore_in[peer] = float(_snore_in.get(peer, 1.2)) - delta
		if _snore_in[peer] <= 0.0:
			_snore_in[peer] = 3.2
			_at_player(GameSound.Kind.SNORE, peer)
		return
	_snore_in.erase(peer)
	if zul.promile < HICCUP_FROM or not zul.can_act():
		return
	_hiccup_in[peer] = float(_hiccup_in.get(peer, randf_range(6.0, 14.0))) - delta * (zul.promile - 0.6)
	if _hiccup_in[peer] <= 0.0:
		_hiccup_in[peer] = randf_range(9.0, 28.0)
		_at_player(GameSound.Kind.HICCUP, peer)


## Kto tanczy, klaszcze co drugie uderzenie radia.
func _clap() -> void:
	var beat := floori(life.music.beat())
	if beat == _beat:
		return
	_beat = beat
	if beat % 2 == 0:
		return
	for player: Player in life.world.players():
		if player.gesture == &"dance":
			_at_player(GameSound.Kind.CLAP, player.peer_id)
	for id: StringName in life.gestures.crowd:
		_at(GameSound.Kind.CLAP, life.gestures.npc_of(id).global_position + Vector3.UP * 1.2, -4.0)


func _roll_cart(player: Player) -> void:
	var loop: AudioStreamPlayer3D = _carts.get(player.peer_id)
	if not player.pushing:
		if loop != null:
			loop.queue_free()
			_carts.erase(player.peer_id)
		return
	if loop == null:
		loop = GameSound.make_loop("cart_loop", 3.0, 22.0)
		player.add_child(loop)
		_carts[player.peer_id] = loop
	var speed: float = Vector2(player.global_position.x, player.global_position.z).distance_to(loop.get_meta("at", Vector2(player.global_position.x, player.global_position.z))) / maxf(get_process_delta_time(), 0.001)
	loop.set_meta("at", Vector2(player.global_position.x, player.global_position.z))
	loop.volume_db = move_toward(loop.volume_db, (-26.0 if life.zul_of(player.peer_id) != null and life.zul_of(player.peer_id).cart_gear.has(&"grease") else -12.0) if speed > 0.8 else -60.0, 2.5)
	loop.pitch_scale = clampf(lerpf(loop.pitch_scale, 0.7 + speed * 0.09, 0.1), 0.6, 1.5)


func _watch_officer() -> void:
	var state := life.officer.state
	if state != _chasing and state in [Officer.State.SHOUT, Officer.State.TICKET]:
		_at(GameSound.Kind.WHISTLE if state == Officer.State.SHOUT else GameSound.Kind.PAGE, life.officer.npc_body().global_position + Vector3.UP * 1.6)
	_chasing = state


func _watch_rival() -> void:
	var cans := life.rival.cans
	if cans > _rival_cans and _rival_cans > 0:
		_at(GameSound.Kind.CAN_PICK, life.rival.npc_body().global_position + Vector3.UP, -4.0)
	_rival_cans = cans


## Burek szczeka na tego, kto podejdzie blisko, chyba ze spi albo cos robi.
func _watch_dog(delta: float) -> void:
	_dog_in -= delta
	if _dog_in > 0.0:
		return
	_dog_in = randf_range(0.5, 1.1)
	if life.player_within(life.dog.npc_body().global_position, 9.0) and life.dog.state != GuardDog.State.FOLLOW and life.dog.bark():
		_at_dog(GameSound.Kind.BARK)
		_barks_left -= 1
		if _barks_left <= 0:
			_barks_left = randi_range(BARKS.x, BARKS.y)
			_dog_in = randf_range(BARK_PAUSE.x, BARK_PAUSE.y)
	else:
		_dog_in = 0.4


func _at_dog(kind: GameSound.Kind) -> void:
	_at(kind, life.dog.npc_body().global_position + Vector3.UP * 0.5)


# --- Odtwarzanie -----------------------------------------------------------------------------------

func _at_player(kind: GameSound.Kind, peer: int, gain := 0.0, pitch := 1.0) -> void:
	var player := life.world.player_of(peer)
	if player != null:
		# Wlasne odglosy gra kawalek przed oczami, bo w samym uchu brzmia plasko.
		_at(kind, player.global_position + Vector3.UP * 1.3 - Basis(Vector3.UP, player.yaw).z * 0.4, gain, pitch)


func _at(kind: GameSound.Kind, position_3d: Vector3, gain := 0.0, pitch := 1.0) -> void:
	GameSound.play(kind, self, position_3d, gain, pitch)
