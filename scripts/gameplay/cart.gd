class_name Cart
extends LifeModule
## Wozek jak ze sklepu, do kupienia w skupie zlomu. Miesci sie w nim duzo wiecej puszek i zlomu
## (pojemnosci sa w ZulState). Tutaj jest zakup (prosba "cart") i wozek, ktory gracz pcha przed soba.
## Wozek mozna stracic: kradnie go inny gracz albo Mietek (Theft), a dzielnicowy konfiskuje (Officer).

const B := preload("res://scripts/village/builder.gd")

const PRICE := 4500
const AHEAD := 0.95
const STEEL := Color("aeb6bb")
const HANDLE := Color("b3282d")

var _shop: Node3D
## Gracz -> jego wozek.
var _carts := {}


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

func _process(_delta: float) -> void:
	_update_rival()
	for peer: int in _carts.keys():
		if peer == Theft.MIETEK:
			continue
		if life.world.player_of(peer) == null or not _pushes(peer):
			(_carts[peer] as Node).queue_free()
			_carts.erase(peer)
	for player: Player in life.world.players():
		player.pushing = _pushes(player.peer_id)
		if not player.pushing:
			continue
		if not _carts.has(player.peer_id):
			_carts[player.peer_id] = make_model()
			add_child(_carts[player.peer_id])
		var cart: Node3D = _carts[player.peer_id]
		var zul := life.zul_of(player.peer_id)
		if not zul.is_down():
			var turn := Basis(Vector3.UP, player.yaw)
			cart.global_transform = Transform3D(turn, player.get_global_transform_interpolated().origin + turn * Vector3(0, 0, -AHEAD))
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


## Do celi wozka nie wpuszczaja.
func _pushes(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and zul.cart and not zul.is_jailed()


## Raczka jest z tylu (+Z), od strony gracza.
static func make_model() -> Node3D:
	var root := Node3D.new()
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	B.box(root, Vector3(0.56, 0.04, 0.8), Vector3(0, 0.42, 0), STEEL, false)
	B.box(root, Vector3(0.5, 0.03, 0.75), Vector3(0, 0.18, 0), STEEL, false)
	# Kosz z pretow.
	for x: float in [-0.29, 0.29]:
		for y: float in [0.55, 0.7, 0.86]:
			B.box(root, Vector3(0.02, 0.02, 0.84), Vector3(x, y, 0), STEEL, false)
		for i in 7:
			B.box(root, Vector3(0.015, 0.45, 0.015), Vector3(x, 0.42, -0.4 + i * 0.133), STEEL, false)
		for z: float in [-0.32, 0.32]:
			B.box(root, Vector3(0.03, 0.34, 0.03), Vector3(x * 0.85, 0.1, z), STEEL, false)
			B.box(root, Vector3(0.05, 0.12, 0.12), Vector3(x * 0.85, 0, z), Color("26262a"), false)
		B.box(root, Vector3(0.03, 0.03, 0.22), Vector3(x, 0.95, 0.5), STEEL, false)
	for z: float in [-0.41, 0.41]:
		for y: float in [0.55, 0.7, 0.86]:
			B.box(root, Vector3(0.58, 0.02, 0.02), Vector3(0, y, z), STEEL, false)
		for i in 5:
			B.box(root, Vector3(0.015, 0.45, 0.015), Vector3(-0.22 + i * 0.11, 0.42, z), STEEL, false)
	B.box(root, Vector3(0.64, 0.05, 0.05), Vector3(0, 0.95, 0.6), HANDLE, false)
	var cans := B.group(root, "Cans", Vector3(0, 0.46, 0))
	var colors: Array[Color] = [Color("d9762b"), Color("3d6b3a"), Color("a3262a"), Color("d8b23c"), Color("2f6f8f")]
	for i in 15:
		B.cylinder(cans, 0.055, 0.15, Vector3(-0.2 + (i % 3) * 0.2, (i % 2) * 0.12, -0.32 + floorf(i / 3.0) * 0.15), colors[i % 5], false)
	cans.visible = false
	var scrap := B.group(root, "Scrap", Vector3(0, 0.6, 0), 20.0)
	B.box(scrap, Vector3(0.12, 0.1, 1.0), Vector3(0.1, 0.12, 0), Color("8a4b2c"), false)
	B.box(scrap, Vector3(0.3, 0.24, 0.24), Vector3(-0.1, 0.05, -0.15), Color("23262b"), false)
	B.cylinder(scrap, 0.17, 0.2, Vector3(-0.08, 0.05, 0.2), Color("8d959a"), false)
	scrap.visible = false
	return root
