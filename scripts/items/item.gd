class_name Item
extends RigidBody3D
## Przedmiot do noszenia, odkladania i rzucania. Fizyke liczy tylko jeden gracz, "wlasciciel":
## ten, kto ostatni go trzymal albo rzucil, a na starcie gospodarz. Wlasciciel wysyla stany,
## pozostali pokazuja je z malym opoznieniem, tak jak kukielki graczy.
## Kto trzyma przedmiot, rozstrzyga gospodarz, wiec dwoch graczy nie zlapie tego samego.
##
## Nowy przedmiot: osobny plik z klasa, ktora dziedziczy po Item (wzor: crate.gd), i wpis w Items.make().

const LAYER_WORLD := 1
const LAYER_PLAYERS := 2
const LAYER_ITEMS := 4
const SEND_RATE := 30.0
const INTERP_DELAY := 0.1
const MAX_SNAPSHOTS := 16
const OFFSET_RELAX := 0.002
## Ponizej tej predkosci (m/s) uderzenie w gracza nic nie robi.
const HIT_SPEED := 5.0
## Rzucajacy nie oberwie wlasnym przedmiotem zaraz po rzucie.
const THROWER_GRACE := 0.3
## Przedmiot, ktory wypadl ze swiata, wraca na swoje miejsce startowe.
const FALL_LIMIT := -20.0
## Uderzenia wolniejsze niz tyle (m/s) sa ciche, a od KNOCK_SPEED glosne.
const BUMP_SPEED := 1.2
const KNOCK_SPEED := 5.0
const BUMP_GAP := 0.08
## Mniejszej zmiany polozenia (metry) i obrotu (radiany) nie wysylamy: przedmiot oparty o gracza
## moze nie zasypiac, choc stoi w miejscu.
const STILL_DISTANCE := 0.002
const STILL_ANGLE := 0.01

var item_id := 0
## Nazwa typu z Items.make(), po ktorej inni gracze tworza ten sam przedmiot.
var type := ""
## Gracz, ktory trzyma przedmiot, albo 0.
var holder := 0
## Gracz, ktory liczy fizyke, gdy nikt nie trzyma.
var owner_peer := 1
var display_name := "przedmiot"
## Odleglosc od srodka przedmiotu do jego spodu, do odkladania na blat.
var bottom := 0.0
var spawn_transform := Transform3D.IDENTITY
## Ustawia rejestr (Items), zeby przedmiot mogl wysylac stany i zglaszac trafienia.
var items: Items

var _send_timer := 0.0
var _snapshots: Array[Array] = []
var _clock_offset := 0.0
var _has_offset := false
var _last_speed := 0.0
var _thrower := 0
var _released_at := 0.0
var _hit_recently := {}
var _last_bump := 0.0
var _sent_position := Vector3.INF
var _sent_rotation := Quaternion.IDENTITY
## Ostatni wyslany stan poszedl juz pewnym kanalem.
var _rest_sent := false


func _init() -> void:
	mass = 0.6
	# Opor toczenia: bez niego okragly przedmiot turla sie po ziemi bez konca, nigdy nie
	# zasypia i caly czas wysyla swoj stan przez siec.
	angular_damp = 2.0
	linear_damp = 0.3
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = true
	var material := PhysicsMaterial.new()
	material.bounce = 0.25
	material.friction = 0.8
	physics_material_override = material
	# Najpierw ruszaja sie gracze i kamera, potem przedmiot w ich rekach.
	process_priority = 10


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sleeping_state_changed.connect(_on_sleeping_changed)
	_apply_mode()


static func now() -> float:
	return GameClock.now()


func is_held() -> bool:
	return holder != 0


## Ten komputer liczy fizyke przedmiotu.
func simulating() -> bool:
	return holder == 0 and owner_peer == Net.local_id()


# --- Do nadpisania w konkretnych przedmiotach ----------------------------------

## Nazwa w podpowiedzi, w bierniku ("Podnieś skrzynkę").
func describe() -> String:
	return tr(display_name)


## Punkt, w ktory celuje pomoc w celowaniu: srodek ksztaltu kolizji.
func aim_center() -> Vector3:
	for child in get_children():
		if child is CollisionShape3D:
			return (child as CollisionShape3D).global_position
	return global_position + Vector3.UP * bottom


## Dodatkowa tolerancja celowania dla malych przedmiotow (metry).
func aim_bonus() -> float:
	return 0.0


## Podpowiedz dla LPM w rekach, np. "Otwórz". Pusta, gdy nie warto jej pokazywac.
func use_hint() -> String:
	return ""


## Uzycie (LPM) w rekach. Kazdy przedmiot robi cos swojego.
func use(_player: Player) -> void:
	pass


## Jak przedmiot stoi odlozony na blat: obrot i przesuniecie srodka nad powierzchnie.
func rest_pose() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3.UP * bottom)


## Ulozenie przedmiotu w dloni (wzgledem punktu trzymania). `local` to widok z oczu trzymajacego.
func held_pose(local: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -0.9) if local else Basis.IDENTITY, Vector3.ZERO)


# --- Zmiany wlasciciela -------------------------------------------------------

func set_held(peer: int) -> void:
	if is_inside_tree():
		GameSound.play(GameSound.Kind.ITEM_PICK, self, global_position)
	holder = peer
	owner_peer = peer
	_reset_snapshots()
	_apply_mode()


## Puszczenie: `peer` od teraz liczy fizyke, zaczynajac od podanego stanu.
## `placed` to odstawienie na blat (slychac stuk od razu), a nie rzut czy upuszczenie.
func set_released(peer: int, xf: Transform3D, linear: Vector3, angular: Vector3, placed := false) -> void:
	holder = 0
	owner_peer = peer
	_thrower = peer
	_released_at = now()
	_hit_recently.clear()
	_reset_snapshots()
	# To, co wyslalismy przed podniesieniem, juz nie obowiazuje.
	_sent_position = Vector3.INF
	_rest_sent = false
	global_transform = xf
	_apply_mode()
	if placed and is_inside_tree():
		play_bump(BUMP_SPEED + 1.5)
	if simulating():
		linear_velocity = linear
		angular_velocity = angular
		sleeping = false
	reset_physics_interpolation()


func _reset_snapshots() -> void:
	_snapshots.clear()
	_has_offset = false


## Trzymany przedmiot nie zderza sie z niczym, liczony lokalnie spada i odbija sie,
## a cudzy przesuwamy recznie za odebranymi stanami.
func _apply_mode() -> void:
	if is_held():
		freeze = true
		collision_layer = 0
		collision_mask = 0
	elif simulating():
		freeze = false
		collision_layer = LAYER_ITEMS
		collision_mask = LAYER_WORLD | LAYER_PLAYERS | LAYER_ITEMS
	else:
		freeze = true
		collision_layer = LAYER_ITEMS
		collision_mask = 0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON if simulating() else Node.PHYSICS_INTERPOLATION_MODE_OFF


# --- Fizyka u wlasciciela -----------------------------------------------------

func _physics_process(delta: float) -> void:
	if not simulating():
		return
	_last_speed = linear_velocity.length()
	if global_position.y < FALL_LIMIT:
		set_released(owner_peer, spawn_transform, Vector3.ZERO, Vector3.ZERO)
		_send_state(true)
		return
	if sleeping:
		return
	_send_timer -= delta
	if _send_timer <= 0.0:
		_send_timer = 1.0 / SEND_RATE
		if not _is_still():
			_send_state(false)
		elif not _rest_sent:
			_send_state(true)


func _is_still() -> bool:
	return global_position.distance_to(_sent_position) < STILL_DISTANCE \
		and global_basis.get_rotation_quaternion().angle_to(_sent_rotation) < STILL_ANGLE


func _send_state(reliable: bool) -> void:
	_sent_position = global_position
	_sent_rotation = global_basis.get_rotation_quaternion()
	_rest_sent = reliable
	if items != null:
		items.send_state(self, { "t": now(), "p": global_position, "q": global_basis.get_rotation_quaternion() }, reliable)


## Gdy przedmiot sie zatrzyma, ostatni stan idzie pewnym kanalem, zeby wszyscy widzieli go w tym samym miejscu.
func _on_sleeping_changed() -> void:
	if sleeping and simulating():
		_send_state(true)


func _on_body_entered(body: Node) -> void:
	if not simulating():
		return
	if _last_speed >= BUMP_SPEED and now() - _last_bump > BUMP_GAP:
		_last_bump = now()
		if items != null:
			items.report_bump(self, _last_speed)
	if not body is Player or _last_speed < HIT_SPEED:
		return
	var victim := body as Player
	if victim.peer_id == _thrower and now() - _released_at < THROWER_GRACE:
		return
	# Jedno trafienie w tego samego gracza na pol sekundy, nawet jesli przedmiot sie po nim turla.
	if now() - float(_hit_recently.get(victim.peer_id, -10.0)) < 0.5:
		return
	_hit_recently[victim.peer_id] = now()
	var push := linear_velocity.normalized() * _last_speed if linear_velocity.length() > 0.1 else Vector3.ZERO
	if items != null:
		items.report_hit(victim.peer_id, push)


## Stuk o stol, podloge albo sciane. Glosnosc zalezy od predkosci.
func play_bump(speed: float) -> void:
	var strength := clampf(inverse_lerp(BUMP_SPEED, KNOCK_SPEED, speed), 0.0, 1.0)
	var kind := GameSound.Kind.ITEM_KNOCK if speed >= KNOCK_SPEED else GameSound.Kind.ITEM_BUMP
	GameSound.play(kind, self, global_position, lerpf(-14.0, 0.0, strength))


# --- Pokazywanie cudzego stanu --------------------------------------------------

func receive_state(sender: int, state: Dictionary) -> void:
	if sender != owner_peer or is_held() or simulating():
		return
	var sent := float(state.get("t", 0.0))
	var offset := now() - sent
	_clock_offset = offset if not _has_offset else minf(_clock_offset, offset)
	_has_offset = true
	if _snapshots.is_empty() or sent > float(_snapshots.back()[0]):
		_snapshots.append([sent, state.get("p", global_position) as Vector3, state.get("q", Quaternion.IDENTITY) as Quaternion])
		while _snapshots.size() > MAX_SNAPSHOTS:
			_snapshots.pop_front()


func _process(delta: float) -> void:
	if is_held():
		_follow_holder()
	elif not simulating():
		_show_snapshots(delta)


func _follow_holder() -> void:
	var player := items.player_of(holder) if items != null else null
	if player != null:
		global_transform = player.hold_transform() * held_pose(player.is_local)


func _show_snapshots(delta: float) -> void:
	if _snapshots.is_empty():
		return
	_clock_offset += delta * OFFSET_RELAX
	var render := now() - _clock_offset - INTERP_DELAY
	while _snapshots.size() > 2 and float(_snapshots[1][0]) <= render:
		_snapshots.pop_front()
	var a: Array = _snapshots[0]
	if _snapshots.size() == 1 or render <= float(a[0]):
		global_transform = Transform3D(Basis(a[2] as Quaternion), a[1])
		return
	var b: Array = _snapshots[1]
	var weight := clampf((render - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
	var rotation_now := (a[2] as Quaternion).slerp(b[2] as Quaternion, weight)
	global_transform = Transform3D(Basis(rotation_now), (a[1] as Vector3).lerp(b[1], weight))
