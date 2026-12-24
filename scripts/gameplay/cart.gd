class_name Cart
extends LifeModule
## Wozek jak ze sklepu, do kupienia w skupie zlomu. Miesci sie w nim duzo wiecej puszek i zlomu
## (pojemnosci sa w ZulState). Tutaj jest zakup (prosba "cart") i wozek, ktory gracz pcha przed soba.
## Wozek mozna stracic: kradnie go inny gracz albo Mietek (Theft), a dzielnicowy konfiskuje (Officer).

const B := preload("res://scripts/village/builder.gd")

const PRICE := 4500
const AHEAD := 0.95
## Siadajac, gracz odpycha wozek o tyle metrow, zeby raczka nie wisiala mu przed oczami.
const SIT_PUSH := 0.9
const HANDLE := Color("b3282d")

var _shop: Node3D
## Gracz -> jego wozek.
var _carts := {}
## Gracz -> o ile odepchnal wozek, siadajac.
var _pushed := {}


func _ready() -> void:
	# Po graczu, zeby wozek nie zostawal o klatke w tyle.
	process_priority = 10
	_shop = life.in_village("cart_shop")[0]
	var sample := make_model()
	add_child(sample)
	# Przodem z cena do tego, kto nadchodzi od drogi.
	sample.global_transform = _shop.global_transform.rotated_local(Vector3.UP, PI)
	var tag := Node3D.new()
	sample.add_child(tag)
	B.box(tag, Vector3(0.5, 0.28, 0.02), Vector3(0, 0.55, -0.5), Color("ece7da"), false)
	B.sign_text(tag, "45 ZŁ", Vector3(0, 0.69, -0.52), 0.18, HANDLE)
	(tag.get_child(tag.get_child_count() - 1) as Node3D).rotation.y = PI


# --- Zakup ------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	if life.local_zul().cart:
		return []
	return [{ "type": "cart", "point": _shop.global_position + Vector3.UP * 0.6, "reach": Life.TALK_REACH, "size": 0.7 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Kup wózek (%s)") % Catalog.format_money(PRICE)


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "cart" })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "cart":
		return false
	if zul.cart or not zul.can_act() or not life.near(player, _shop):
		return true
	if zul.money < PRICE:
		life.tell(peer, { "a": "note", "t": "Za mało grosza na wózek. Podwózka też płatna." })
		return true
	zul.cart = true
	zul.add_money(-PRICE)
	life.tell(peer, { "a": "note", "t": "Masz wózek! Kółko trochę ściąga, zupełnie jak ty." })
	return true


# --- Wozek przed graczem ------------------------------------------------------------

func _process(delta: float) -> void:
	_update_rival()
	for peer: int in _carts.keys():
		if peer == Theft.MIETEK:
			continue
		if life.world.player_of(peer) == null or not _pushes(peer):
			(_carts[peer] as Node).queue_free()
			_carts.erase(peer)
			_pushed.erase(peer)
	for player: Player in life.world.players():
		var pushes := _pushes(player.peer_id)
		player.pushing = pushes or life.barrow.holder == player.peer_id
		if not pushes:
			continue
		if not _carts.has(player.peer_id):
			_carts[player.peer_id] = make_model()
			add_child(_carts[player.peer_id])
		var cart: Node3D = _carts[player.peer_id]
		var zul := life.zul_of(player.peer_id)
		# Przewrocony, siedzacy i tanczacy puszcza raczke.
		var pushed: float = _pushed.get(player.peer_id, 0.0)
		_pushed[player.peer_id] = move_toward(pushed, SIT_PUSH if player.gesture == &"sit" else 0.0, delta * 2.2)
		if not zul.is_down() and not player.lets_go():
			var turn := Basis(Vector3.UP, player.yaw)
			cart.global_transform = Transform3D(turn, player.get_global_transform_interpolated().origin + turn * Vector3(0, 0, -AHEAD - pushed))
		elif player.gesture == &"sit":
			# Toczy sie prosto, nawet gdy siedzacy rozglada sie na boki.
			cart.global_position -= cart.global_basis.z.normalized() * (_pushed[player.peer_id] - pushed)
		(cart.get_node("Cans") as Node3D).visible = zul.empties_count() > ZulState.BAG_CAPACITY / 2.0
		(cart.get_node("Scrap") as Node3D).visible = zul.scrap_weight() > 0


## Mietek z ukradzionym wozkiem. Pobity lezy, a wozek stoi obok.
func _update_rival() -> void:
	var rival := life.rival
	if not rival.cart:
		if _carts.has(Theft.MIETEK):
			(_carts[Theft.MIETEK] as Node).queue_free()
			_carts.erase(Theft.MIETEK)
		return
	if not _carts.has(Theft.MIETEK):
		_carts[Theft.MIETEK] = make_model()
		add_child(_carts[Theft.MIETEK])
	var cart: Node3D = _carts[Theft.MIETEK]
	var body := rival.npc_body()
	if not body.lying:
		# Postacie maja przod w +Z, a wozek w -Z.
		var turn := Basis(Vector3.UP, body.rotation.y + PI)
		cart.global_transform = Transform3D(turn, body.global_position + turn * Vector3(0, 0, -AHEAD))
	(cart.get_node("Cans") as Node3D).visible = rival.cans > 0


## Gdzie stoi wozek tego gracza.
func place_of(peer: int) -> Vector3:
	if _carts.has(peer):
		return (_carts[peer] as Node3D).global_position
	return life.world.player_of(peer).global_position


## Do celi wozka nie wpuszczaja, w PKS-ie jedzie w luku, a kto niesie duzy zlom albo jedzie Ursusem, ma zajete rece.
func _pushes(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and zul.cart and not zul.is_jailed() and not life.night_shift.is_carrying(peer) and not life.tractor.is_riding(peer) and not life.trip.is_away(peer)


## Raczka jest z tylu (+Z), od strony gracza.
static func make_model() -> Node3D:
	var root := (load("res://assets/models/props/cart.glb") as PackedScene).instantiate() as Node3D
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for part: String in ["Cans", "Scrap"]:
		(root.get_node(part) as Node3D).visible = false
	return root
