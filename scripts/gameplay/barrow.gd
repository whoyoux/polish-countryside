class_name Barrow
extends LifeModule
## Taczka na kumpla. Czasem ktos zostawia ja na zlomowisku i mozna ja zwinac. Jest jedna na cala wies: kto trzyma
## uchwyty, ten moze zaladowac nieprzytomnego (Haul) i zawiezc go do meliny, zanim zabierze go dzielnicowy.
## Porzucona poza melina potrafi w nocy zniknac, a zlapanemu z nia dzielnicowy ja zabiera.
## Wiadomosci: prosby "barrow_take" i "barrow_put", stan "barrow" (czy jest "x", kradziona "k", kto trzyma "o", miejsce "p" i "y").

const B := preload("res://scripts/village/builder.gd")

## Jak czesto rano stoi na zlomowisku, gdy ekipa nie ma swojej.
const CHANCE := 0.3
## Jak czesto porzucona znika przez noc.
const LOST_CHANCE := 0.5
const SQUEAK_CHANCE := 0.4
const YARD := Vector3(8.6, 0, 30.9)
const YARD_YAW := 2.3
const AHEAD := 1.05
const REACH := 2.8
const EMPTY_PACE := 0.92
const LOADED_PACE := 0.72

static var random_mornings := true

var exists := false
var stolen := false
var holder := 0
var at := YARD
var yaw := YARD_YAW

var _model: Node3D


func _ready() -> void:
	# Po graczu, jak wozek.
	process_priority = 10
	_model = B.model(self, "props/barrow", Vector3.ZERO)
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	exists = life.is_authority() and random_mornings and randf() < CHANCE
	_show()


func place_of(_peer: int) -> Vector3:
	return _model.global_position


func pace(peer: int) -> float:
	if holder != peer or peer == 0:
		return 1.0
	return LOADED_PACE if life.haul.rider_of(peer) != 0 else EMPTY_PACE


## Dla dzielnicowego: ten gracz pcha kradziona taczke.
func is_hot(peer: int) -> bool:
	return holder == peer and peer != 0 and stolen


# --- Lokalny gracz -------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var me := Net.local_id()
	if not exists:
		return []
	if holder == 0:
		return [{ "type": "barrow_take", "point": at + Vector3.UP * 0.5, "reach": REACH, "size": 0.7 }]
	if holder == me and life.haul.rider_of(me) == 0:
		return [{ "type": "barrow_put", "point": _model.global_position + Vector3.UP * 0.5, "reach": REACH, "size": 0.7 }]
	return []


func hint_for(target: Dictionary) -> String:
	if target.type == "barrow_put":
		return tr("Postaw taczkę")
	return tr("Weź taczkę") if stolen else tr("Zwiń taczkę")


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type) })


# --- Gospodarz -----------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"barrow_take":
			_take(peer, player, zul)
		"barrow_put":
			if holder == peer:
				_put_down(player)
		_:
			return false
	return true


func _take(peer: int, player: Player, zul: ZulState) -> void:
	if not exists or holder != 0 or not _can_push(peer, zul) or player.global_position.distance_to(at) > Life.HOST_REACH:
		return
	if zul.cart:
		life.tell(peer, { "a": "note", "t": "Pchasz już wózek. Taczka wymaga dwóch rąk, a trzeciej nie masz." })
		return
	var fresh := not stolen
	_send(true, true, peer, at, yaw)
	if not fresh:
		return
	life.residents.saw_crime(peer)
	zul.note_deed("stolen")
	if randf() < SQUEAK_CHANCE:
		life.officer.check_out(YARD)
		life.tell(peer, { "a": "note", "t": "Kółko pisnęło na pół wsi. Dzielnicowy idzie sprawdzić, znikaj!" })
	else:
		life.tell(peer, { "a": "note", "t": "Masz taczkę. Zmieści się w niej jeden kumpel, na siedząco półtora." })


func _can_push(peer: int, zul: ZulState) -> bool:
	return zul != null and zul.can_act() and not life.slapstick.is_down(peer) and not life.night_shift.is_carrying(peer) \
		and not life.tractor.is_riding(peer) and not life.trip.is_away(peer)


func _put_down(player: Player) -> void:
	var turn := player.yaw if player != null else yaw
	var place := _ahead(player) if player != null else at
	place.y = player.global_position.y if player != null else at.y
	_send(true, stolen, 0, place, turn)


func host_tick(_delta: float) -> void:
	if holder == 0:
		return
	var player := life.world.player_of(holder)
	if player == null or not _can_push(holder, life.zul_of(holder)) or life.zul_of(holder).cart:
		_put_down(player)


## Dzielnicowy odstawia ja na zlomowisko, wiec przepada.
func confiscate() -> void:
	_send(false, false, 0, YARD, YARD_YAW)


## Wola to DayCycle po nocy.
func after_night() -> void:
	if exists and stolen:
		var place := life.world.player_of(holder).global_position if holder != 0 and life.world.player_of(holder) != null else at
		var lost := random_mornings and not life.den.is_inside(place) and randf() < LOST_CHANCE
		_send(not lost, not lost, 0, YARD if lost else Vector3(place.x, 0.0, place.z), yaw)
		if lost:
			life.broadcast({ "a": "note", "t": "Taczka zniknęła przez noc. Na przyszłość zostawiajcie ją w melinie." })
	else:
		_send(random_mornings and randf() < CHANCE, false, 0, YARD, YARD_YAW)


func _send(is_here: bool, hot: bool, who: int, place: Vector3, turn: float) -> void:
	life.broadcast({ "a": "barrow", "x": is_here, "k": hot, "o": who, "p": place, "y": turn })


func saved() -> Dictionary:
	return { "a": "barrow", "x": exists, "k": stolen, "o": 0, "p": Vector3(_model.position.x, 0.0, _model.position.z), "y": yaw }


# --- U wszystkich --------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [{ "a": "barrow", "x": exists, "k": stolen, "o": holder, "p": at, "y": yaw }]


func apply(message: Dictionary) -> void:
	if String(message.a) != "barrow":
		return
	exists = bool(message.x)
	stolen = bool(message.k)
	holder = int(message.o)
	at = message.p
	yaw = float(message.y)
	_show()


func _show() -> void:
	_model.visible = exists
	if holder == 0:
		_model.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)


func _ahead(player: Player) -> Vector3:
	return player.get_global_transform_interpolated().origin + Basis(Vector3.UP, player.yaw) * Vector3(0, 0, -AHEAD)


## Uchwyty sa podniesione, wiec nogi taczki wisza nad ziemia.
func _process(_delta: float) -> void:
	var player := life.world.player_of(holder) if holder != 0 else null
	if player != null and not player.lets_go():
		_model.global_transform = Transform3D(Basis(Vector3.UP, player.yaw) * Basis(Vector3.RIGHT, -0.14), _ahead(player) + Vector3.UP * 0.05)
