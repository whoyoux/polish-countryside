class_name Wardrobe
extends LifeModule
## Kto co ma na sobie i skad sie biora ciuchy: ze smietnikow, z lodowki na dzikim wysypisku (raz dziennie),
## za wygrany wyscig i z paczki z lumpeksu, ktora zamawia sie przy lustrze w melinie. Co kto ma w szafie,
## wie tylko jego komputer (Wear), a gospodarz pilnuje, kiedy cos sie nalezy.
## Wiadomosci: prosby "wear" (zalozone "w"), "wear_fridge" i "wear_parcel", stan "worn" (gracz "o", "w")
## i "wear_found" do jednego gracza.

const B := preload("res://scripts/village/builder.gd")

## Lodowka stoi na wysypisku (places_west.gd).
const FRIDGE := Vector3(-109.0, 1.0, 47.0)
## Lustro wzgledem srodka meliny.
const MIRROR := Vector3(-2.5, 0, 1.15)
const PARCEL_PRICE := 1200
const BIN_CHANCE := 0.07
const RESEND_SECONDS := 1.0

signal mirror_opened

## Gracz -> co ma na sobie, u wszystkich.
var worn := {}

var _send_in := 0.0
## Kto juz dzis zagladal do lodowki. Tylko u gospodarza.
var _looked := {}
var _mirror: Node3D


func _ready() -> void:
	var den := life.in_village("den")[0] as Node3D
	_mirror = Node3D.new()
	add_child(_mirror)
	_mirror.global_transform = den.global_transform * Transform3D(Basis(Vector3.UP, PI / 2.0), MIRROR)
	B.box(_mirror, Vector3(0.8, 1.75, 0.06), Vector3(0, 0.05, 0), Color("7a5a3a"), false)
	B.box(_mirror, Vector3(0.66, 1.58, 0.02), Vector3(0, 0.13, 0.035), Color("bcd3da"), false)
	for i in 2:
		B.box(_mirror, Vector3(0.05, 0.5, 0.005), Vector3(-0.12 + i * 0.12, 0.9 - i * 0.2, 0.048), Color("dfecef"), false)


func _process(delta: float) -> void:
	_send_in -= delta
	if _send_in > 0.0:
		return
	_send_in = RESEND_SECONDS
	# Prosba wraca, az gospodarz ja potwierdzi: na poczatku gry swiat gospodarza moze jeszcze nie stac.
	if life.world.local_player() != null and worn.get(Net.local_id(), []) != Wear.worn():
		life.request({ "a": "wear", "w": Wear.worn() })
	for peer: int in worn:
		_dress(peer)


## Postac mogla powstac dopiero po wiadomosci, wiec ubieramy ja, gdy tylko jest.
func _dress(peer: int) -> void:
	var player := life.world.player_of(peer)
	if player != null and player.worn != worn[peer]:
		player.dress(worn[peer])


func send_now() -> void:
	_send_in = 0.0


# --- Lustro i lodowka --------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	return [
		{ "type": "mirror", "point": _mirror.global_position + Vector3.UP * 1.1, "reach": Life.REACH, "size": 0.5 },
		{ "type": "fridge", "point": FRIDGE, "reach": Life.TALK_REACH, "size": 0.7 },
	]


func hint_for(target: Dictionary) -> String:
	return tr("Przebierz się") if target.type == "mirror" else tr("Zajrzyj do lodówki")


func use_target(target: Dictionary) -> void:
	if target.type == "mirror":
		mirror_opened.emit()
	else:
		life.request({ "a": "wear_fridge" })


# --- Gospodarz ---------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"wear":
			var wanted: Variant = message.get("w", [])
			life.broadcast({ "a": "worn", "o": peer, "w": Wear.clean(wanted if wanted is Array else []) })
		"wear_fridge":
			if not zul.can_act() or player.global_position.distance_to(FRIDGE) > Life.HOST_REACH:
				return true
			if _looked.has(peer):
				life.tell(peer, { "a": "note", "t": "Światełko się nie pali, w środku nic nowego. Zajrzyj jutro." })
				return true
			_looked[peer] = true
			give(peer)
		"wear_parcel":
			if not zul.can_act() or player.global_position.distance_to(_mirror.global_position) > Life.HOST_REACH:
				return true
			if zul.money < PARCEL_PRICE:
				life.tell(peer, { "a": "note", "t": "Lumpeks też chce pieniędzy. Nie masz tyle." })
				return true
			zul.add_money(-PARCEL_PRICE)
			give(peer)
		_:
			return false
	return true


## Gracz cos znalazl. Co dokladnie, losuje jego komputer, bo tylko on wie, czego jeszcze nie ma.
func give(peer: int) -> void:
	life.tell(peer, { "a": "wear_found" })


## Po przeszukaniu smietnika.
func maybe_from_bin(peer: int) -> void:
	if randf() < BIN_CHANCE:
		give(peer)


# --- U wszystkich ------------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for peer: int in worn:
		if life.zuls.has(peer):
			messages.append({ "a": "worn", "o": peer, "w": worn[peer] })
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"worn":
			worn[int(message.o)] = Wear.clean(message.w)
			_dress(int(message.o))
		"wear_found":
			var id := Wear.random_new()
			if id == &"":
				life.subtitle.emit("", "Znowu to samo. Masz już całą szafę tej wsi.")
				return
			Wear.add(id)
			Wear.toggle(id)
			send_now()
			life.subtitle.emit("", tr("Nowy ciuch: %s! Od razu na sobie, zmienisz przy lustrze w melinie.") % tr(Wear.ITEMS[id]["name"]))
			UiSound.play(UiSound.Cue.CONFIRM)
		"night":
			_looked.clear()
