class_name Player
extends CharacterBody3D
## Postac gracza. Lokalny gracz sam liczy swoj ruch i wysyla stan innym.
## Pozostali gracze to "kukielki": plynnie dojezdzaja do ostatniego odebranego stanu.

const Catalog := preload("res://scripts/gameplay/catalog.gd")
const SPEED := 4.5
const GROUND_ACCEL := 70.0
const AIR_ACCEL := 18.0
const JUMP_VELOCITY := 6.2
const GRAVITY := 16.0
const EYE_HEIGHT := 1.5
const SPRINT_MULTIPLIER := 1.45
const STAMINA_MAX := 100.0
## Pelny pasek starcza na 4 s sprintu i odnawia sie w 5 s, po 1 s przerwy.
const STAMINA_DRAIN := 25.0
const STAMINA_REGEN := 20.0
const STAMINA_REGEN_DELAY := 1.0
## Po calkowitym wyczerpaniu sprint wraca dopiero od tego poziomu.
const STAMINA_UNLOCK := 20.0
const SPRINT_FOV_BONUS := 10.0
## Kucanie: nizsza kapsula i oczy. Przejscie kamery trwa ulamek sekundy.
const CROUCH_EYE_HEIGHT := 0.95
const CROUCH_SPEED_SCALE := 0.5
const CROUCH_SECONDS := 0.18
## Kapsula sprawdzajaca, czy nad glowa kucajacego jest miejsce, zeby wstac.
const STAND_CHECK_RADIUS := 0.36
const STAND_CHECK_HEIGHT := 0.9
const STAND_CHECK_CENTER := 1.36
const PITCH_LIMIT := deg_to_rad(89.0)
## Czulosc myszy przy ustawieniu 1.0, w radianach na piksel.
const MOUSE_SCALE := 0.0022
## Prawa galka pada: obrot w radianach na sekunde przy pelnym wychyleniu (razy czulosc z ustawien).
const PAD_LOOK_SPEED := 2.6
const PAD_DEADZONE := 0.15
## Tyle razy na sekunde wysylamy stan. Wiecej nie poprawia plynnosci, bo inni wygladzaja ruch.
const SEND_RATE := 30.0
## Kukielka jest pokazywana z takim opoznieniem, zeby zawsze miec dwa stany do interpolacji.
const INTERP_DELAY := 0.1
const MAX_SNAPSHOTS := 32
## Jak dlugo przewidujemy ruch, gdy pakiety sie spozniaja.
const MAX_EXTRAPOLATION := 0.15
## O tyle na sekunde luzujemy oszacowanie roznicy zegarow (gdy pakiety zaczna isc wolniej).
const OFFSET_RELAX := 0.002
## Odebrany skok dalej niz o tyle metrow to teleport, a nie ruch.
const SNAP_DISTANCE := 4.0
## Gracz, ktory wypadl ze swiata, wraca na miejsce startu.
const FALL_LIMIT := -20.0
## Po alkoholu: najwieksze zboczenie z drogi i przechyl kamery (radiany).
const DRUNK_DRIFT := 0.6
const DRUNK_ROLL := 0.16
const LANDING_MIN_SPEED := 3.0
const LANDING_FULL_SPEED := 14.0
const SHAKE_LANDING := 0.42
const SHAKE_HIT := 0.6
const HIT_KNOCKBACK_MAX := 7.0
## Przedmioty: zasieg rak, sila rzutu i miejsce przedmiotu w dloni.
const REACH := 2.6
const AIM_ASSIST := 0.22
const THROW_SPEED := 14.0
const THROW_LIFT := 1.5
## Przed kamera, w prawym dolnym rogu ekranu.
const HOLD_OFFSET := Vector3(0.34, -0.3, -0.72)
## Wywrotka: tyle sekund bez sterowania, z czego tyle lezy bezwladnie, a reszte sie zbiera.
const FALL_SECONDS := 2.0
const LIMP_SECONDS := 1.25
const STAND_UP_SPEED := 2.4
## Lezacy sunie jeszcze kawalek po ziemi.
const SLIDE_DECEL := 11.0
## Kto stracil przytomnosc, najpierw osuwa sie jak lalka, a potem lezy zwyczajnie.
const COLLAPSE_SECONDS := 1.8
const KICK_SECONDS := 0.6
const LYING_EYE := 0.3
## Siad i taniec koncza sie, gdy gracz ruszy, ale chwile po wyborze moze jeszcze hamowac.
const GESTURE_GRACE := 0.45
const GESTURE_STOP_SPEED := 0.8
const SIT_SPEED := 1.6
const SEAT_DROP := 0.55
## Kroki: dlugosc kroku rosnie z predkoscia, ladowanie slychac po dluzszym locie.
const STRIDE_BASE := 1.5
const STRIDE_PER_SPEED := 0.12
const LAND_MIN_AIR := 0.3
## Wlasne kroki ciszej niz cudze, kucanie jeszcze ciszej.
const OWN_STEP_DB := -4.0
const CROUCH_STEP_DB := -8.0
## Cialo z tej grupy brzmi pod nogami jak drewno, reszta jak trawa.
const WOOD_GROUP := "wood"

## Zule z assets/models/characters, po jednym na slot gracza.
const CHARACTERS: Array[String] = ["zul_dres", "zul_waciak", "zul_sweter", "zul_marynarka"]

## Otwarta pauza albo ustawienia: gracz nie steruje postacia, a klikniecie nie chowa kursora.
static var menu_open := false
## Testy: sterowanie dziala bez przejmowania myszy (takze bez okna).
static var test_control := false

var peer_id := 1
var is_local := false
var slot := 0
var display_name := ""
var items: Items
## Miejsce startu, na ktore gracz wraca, gdy wypadnie ze swiata.
var spawn_point := Vector3.ZERO
## Podpowiedzi klawiszy dla HUD-u: pary [klawisz, opis], np. ["E", "Podnieś skrzynkę"].
var hints: Array = []
## Przedmiot, na ktory gracz patrzy (w zasiegu rak).
var focus: Item

var yaw := 0.0
var pitch := 0.0
var stamina := STAMINA_MAX
var exhausted := false
var sprinting := false
var crouching := false
var crouch_amount := 0.0
## Ustawia Life: tempo chodu, bujanie po alkoholu (0-1) i lezenie bez przytomnosci.
var speed_scale := 1.0
## Ponizej 1 buty slizgaja sie na mokrym: trudniej ruszyc, skrecic i stanac.
var grip := 1.0
var sway := 0.0
var lying := false
## Niesie cos, co nie jest przedmiotem (Item), na przyklad kure. Ustawia Quests.
var carrying := false
## Pcha wozek przed soba. Ustawia Cart.
var pushing := false
## Siedzi w autobusie. Ustawia BusTrip.
var in_bus := false
## Siedzi na traktorze: nie bierze rzeczy z ziemi, a oczy ma nizej. Ustawia Tractor.
var seated := false
## Do kiedy trwa wywrotka (GameClock). Zaczyna ja Slapstick.
var fallen_until := 0.0
## Trwajacy gest (Gestures) albo &"". Kazdy sam zauwaza, ze sie skonczyl.
var gesture := &""
## Otwarte kolko gestow zabiera ruch prawej galki pada.
var look_locked := false
## Zalozone ciuchy (Wear). Ustawia je Wardrobe przez dress().
var worn: Array[StringName] = []
## Ile razy gracz oberwal lecacym przedmiotem (testy).
var hits_taken := 0

var _body_shown := true
var _crouch_toggled := false
var _speaking := false
var _since_sprint := 0.0
var _send_timer := 0.0
var _stand_check: PhysicsShapeQueryParameters3D
var _shake := CameraShake.new()
var _fall_speed := 0.0

var _snapshots: Array[Dictionary] = []
var _clock_offset := 0.0
var _remote_speed := 0.0
var _remote_on_floor := true
var _has_state := false

var _animation: AnimationPlayer
var _current_animation := ""
## Do tego czasu gra jednorazowa animacja (np. trafienie) zamiast chodu.
var _animation_lock := 0.0
## Rece przed soba, gdy postac cos niesie (widac to u innych graczy).
var _carry_pose: CarryPose
var _sip_pose: SipPose
var _ragdoll: RagdollPose
var _gestures: GesturePose
var _gesture_since := 0.0
var _gesture_seconds := 0.0
var _beat := Callable()
## Jak nisko siedzi kamera, 0-1.
var _seated := 0.0
var _limp_until := 0.0
var _was_lying := false
## W ktora strone byl obrocony, gdy upadl. Lezacy moze sie rozgladac, ale cialo zostaje.
var _fall_yaw := 0.0
## Jak bardzo kamera lezy na ziemi razem z glowa (0-1) i jej przechyl.
var _camera_down := 0.0
var _camera_tilt := Vector2.ZERO
var _aim_shape: SphereShape3D
## Tylko u lokalnego gracza.
var hands: ViewHands
var _step_distance := 0.0
var _last_feet := Vector3.INF
var _air_time := 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var model_root: Node3D = $Model
@onready var name_label: Label3D = $NameLabel
@onready var standing_shape: CollisionShape3D = $Standing
@onready var crouched_shape: CollisionShape3D = $Crouched


## Wolane przed dodaniem do drzewa.
func setup(id: int, info: Dictionary, local: bool, spawn: Vector3) -> void:
	peer_id = id
	is_local = local
	slot = int(info.get("slot", 0))
	display_name = String(info.get("name", tr("Gracz")))
	name = "Player%d" % id
	spawn_point = spawn
	position = spawn


func _ready() -> void:
	_spawn_model()
	camera.current = is_local
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.text = display_name
	name_label.visible = not is_local
	if is_local:
		# Kamera zyje poza cialem: pozycje bierze z interpolacji, obrot co klatke z myszy.
		camera.top_level = true
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# Bez tego pierwsze klatki interpoluja od punktu (0, 0, 0) do miejsca startu.
		reset_physics_interpolation()
		if DisplayServer.get_name() != "headless":
			hands = ViewHands.new()
			hands.player = self
			camera.add_child(hands)
		if not test_control:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		# Kukielka rusza sie w _process, wiec interpolacja fizyki by jej tylko przeszkadzala.
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# Kukielka sama w nic nie wchodzi, tylko podaza za odebranym stanem. Jej ksztalt zostaje,
		# zeby lecacy przedmiot mogl w nia trafic.
		collision_mask = 0
		Net.player_state.connect(_on_player_state)
		# Glos dobiega z postaci, a nad glowa widac, kto mowi.
		Voice.attach(peer_id, self)
		Voice.speaking_changed.connect(_on_speaking_changed)


func _exit_tree() -> void:
	if not is_local:
		Voice.detach(peer_id)


## Tabliczka nad glowa jest zielona, gdy gracz mowi.
func _on_speaking_changed(id: int, speaking: bool) -> void:
	if id == peer_id:
		_speaking = speaking
		name_label.modulate = Color("8fe07a") if _speaking else Color.WHITE


func _spawn_model() -> void:
	var model := CharacterModel.make(CHARACTERS[slot % CHARACTERS.size()])
	model_root.add_child(model)
	model.scale = Vector3.ONE * CharacterModel.SCALE
	# Modele patrza w +Z, a przod gracza to -Z.
	model.rotation.y = PI
	_carry_pose = CarryPose.attach(model)
	_sip_pose = SipPose.attach(model)
	_gestures = GesturePose.attach(model)
	_gestures.style = slot
	# Ostatnia, bo lezacemu nie zostaje nic z innych poz.
	_ragdoll = RagdollPose.attach(model, self)
	_animation = model.get_node("AnimationPlayer") as AnimationPlayer
	if is_local:
		show_body(false)
	_play("Idle")


func dress(ids: Array[StringName]) -> void:
	worn = ids
	Wear.dress(model_root.get_child(0), ids)
	if is_local:
		show_body(_body_shown)


## Wlasnego ciala nie widac, ale jego cien tak. Intro pokazuje cialo na chwile.
func show_body(shown: bool) -> void:
	_body_shown = shown
	for mesh: Node in model_root.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shown else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


# --- Lokalny gracz ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or menu_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := (event as InputEventMouseMotion).relative * MOUSE_SCALE
		_look(Vector2(motion.x, motion.y))
	elif (event is InputEventMouseButton or event is InputEventJoypadButton) and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if not test_control:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif _has_control() and event.is_action_pressed("crouch") and Settings.value("toggle_crouch"):
		_crouch_toggled = not _crouch_toggled


## Obrot widoku o tyle radianow (w prawo i w dol), z czuloscia i osia Y z ustawien.
func _look(turn: Vector2) -> void:
	turn *= float(Settings.value("sensitivity"))
	yaw -= turn.x
	pitch -= turn.y * (-1.0 if Settings.value("invert_y") else 1.0)
	pitch = clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT)


## Rozgladanie prawa galka pada (wolane co klatke u lokalnego gracza).
func _pad_look(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty() or not _has_control() or look_locked:
		return
	var stick := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
	var strength := stick.length()
	if strength < PAD_DEADZONE:
		return
	# Krzywa kwadratowa: maly ruch galki celuje precyzyjnie, pelny obraca szybko.
	var curved := stick / strength * pow((minf(strength, 1.0) - PAD_DEADZONE) / (1.0 - PAD_DEADZONE), 2.0)
	_look(curved * PAD_LOOK_SPEED * delta)


## Dla Life: czy klawisze steruja teraz postacia.
func has_control() -> bool:
	return _has_control()


func _has_control() -> bool:
	return not menu_open and (test_control or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func _wants_crouch() -> bool:
	if Settings.value("toggle_crouch"):
		return _crouch_toggled
	_crouch_toggled = false
	return _has_control() and Input.is_action_pressed("crouch")


func _physics_process(delta: float) -> void:
	if not is_local:
		return
	_local_move(delta)
	_send_timer -= delta
	if _send_timer <= 0.0:
		_send_timer = 1.0 / SEND_RATE
		Net.send_state({ "t": Time.get_ticks_msec() / 1000.0, "p": position, "y": yaw, "x": pitch, "c": crouch_amount,
			"s": Vector2(velocity.x, velocity.z).length(), "f": is_on_floor() })
	_update_interaction()


func _local_move(delta: float) -> void:
	var control := _has_control()
	var fallen := is_fallen()
	control = control and not fallen
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if control else Vector2.ZERO
	_update_crouch(delta)
	var on_floor := is_on_floor()
	if on_floor:
		velocity.y = maxf(velocity.y, 0.0)
		if control and Input.is_action_just_pressed("jump") and not crouching and not lying:
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y -= GRAVITY * delta
		_fall_speed = maxf(_fall_speed, -velocity.y)

	_update_sprint(delta, move, control)
	var top_speed := SPEED * SPRINT_MULTIPLIER if sprinting else SPEED
	if crouching:
		top_speed *= CROUCH_SPEED_SCALE
	top_speed *= speed_scale
	var wish := Vector3(move.x, 0.0, move.y).limit_length(1.0).rotated(Vector3.UP, yaw + _drift()) * top_speed
	# Rozpedzanie wzdluz calego kierunku ruchu, a nie osobno w X i Z, zeby po skosie szlo tak samo.
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wish, (SLIDE_DECEL if fallen else GROUND_ACCEL * grip if on_floor else AIR_ACCEL) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	move_and_slide()

	if is_on_floor() and not on_floor:
		_on_landed()
	if position.y < FALL_LIMIT:
		teleport(spawn_point)


## Pijany schodzi z prostej raz w lewo, raz w prawo.
func _drift() -> float:
	return sin(Time.get_ticks_msec() / 1000.0 * 1.3) * DRUNK_DRIFT * sway


## Przenosi lokalnego gracza bez przejazdu kamery przez pol mapy.
func teleport(to: Vector3) -> void:
	position = to
	velocity = Vector3.ZERO
	fallen_until = 0.0
	_fall_speed = 0.0
	reset_physics_interpolation()


## Kucnac mozna od razu, ale wstac tylko wtedy, gdy nad glowa jest miejsce.
func _update_crouch(delta: float) -> void:
	if _wants_crouch():
		crouching = true
	elif crouching and _can_stand():
		crouching = false
	crouch_amount = move_toward(crouch_amount, 1.0 if crouching else 0.0, delta / CROUCH_SECONDS)
	_set_crouched_shape(crouching)


func _set_crouched_shape(crouched: bool) -> void:
	if standing_shape.disabled != crouched:
		standing_shape.disabled = crouched
		crouched_shape.disabled = not crouched


func _can_stand() -> bool:
	if _stand_check == null:
		var shape := CapsuleShape3D.new()
		shape.radius = STAND_CHECK_RADIUS
		shape.height = STAND_CHECK_HEIGHT
		_stand_check = PhysicsShapeQueryParameters3D.new()
		_stand_check.shape = shape
		_stand_check.collision_mask = Item.LAYER_WORLD
		_stand_check.exclude = [get_rid()]
	_stand_check.transform = Transform3D(Basis.IDENTITY, position + Vector3.UP * STAND_CHECK_CENTER)
	return get_world_3d().direct_space_state.intersect_shape(_stand_check, 1).is_empty()


func _update_sprint(delta: float, move: Vector2, control: bool) -> void:
	if exhausted and stamina >= STAMINA_UNLOCK:
		exhausted = false
	# Sprint dziala tylko przy biegu do przodu.
	var wants_sprint := control and Input.is_action_pressed("sprint") and move.y < -0.1 and not crouching
	sprinting = wants_sprint and not exhausted and stamina > 0.0
	# Odnawianie rusza dopiero po puszczeniu klawisza i krotkiej przerwie.
	_since_sprint = 0.0 if wants_sprint else _since_sprint + delta
	if sprinting:
		stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
		exhausted = stamina <= 0.0
	elif _since_sprint >= STAMINA_REGEN_DELAY:
		stamina = minf(STAMINA_MAX, stamina + STAMINA_REGEN * delta)


func _on_landed() -> void:
	var strength := inverse_lerp(LANDING_MIN_SPEED, LANDING_FULL_SPEED, _fall_speed)
	if strength > 0.0:
		_shake.add(SHAKE_LANDING * clampf(strength, 0.0, 1.0))
	_fall_speed = 0.0


# --- Przedmioty ---------------------------------------------------------------

func _eye() -> Vector3:
	return global_position + Vector3.UP * head.position.y


func _aim() -> Vector3:
	return -Basis.from_euler(Vector3(pitch, yaw, 0.0)).z


## E podnosi to, na co patrzymy, albo odklada trzymany przedmiot. LPM go uzywa, PPM rzuca.
func _update_interaction() -> void:
	focus = null
	hints = []
	if items == null or not _has_control() or is_fallen() or seated or in_bus:
		_show_place(null)
		return
	var held := items.held_by(peer_id)
	if held != null:
		_update_holding(held)
		return
	_show_place(null)
	focus = _find_item()
	if focus != null:
		hints = [[Keybinds.label_of("interact"), tr("Podnieś %s") % focus.describe()]]
		if Input.is_action_just_pressed("interact"):
			items.request_pick(focus)


func _update_holding(held: Item) -> void:
	if Input.is_action_just_pressed("alt_use"):
		_show_place(null)
		_throw(held)
		return
	var place: Variant = _place_spot(held)
	# Podglad tylko na blatach: na podlodze widac i tak, gdzie przedmiot stanie, a stale widmo
	# pod nogami przeszkadzalo.
	var on_table: bool = place != null and (place as Transform3D).origin.y - global_position.y >= 0.2
	_show_place(place if on_table else null)
	hints = [
		[Keybinds.label_of("interact"), tr("Upuść") if place == null else (tr("Postaw") if on_table else tr("Postaw na ziemi"))],
		[Keybinds.label_of("alt_use"), tr("Rzuć")],
	]
	if not held.use_hint().is_empty():
		hints.push_front([Keybinds.label_of("use"), tr(held.use_hint())])
	if Input.is_action_just_pressed("interact"):
		_show_place(null)
		if place != null:
			items.release(held, place as Transform3D, Vector3.ZERO, Vector3.ZERO, true)
		else:
			items.release(held, _hand_transform(held), velocity, Vector3.ZERO)
	elif Input.is_action_just_pressed("use"):
		held.use(self)


## Promien z oczu. Gdy minie przedmiot o wlos, lapie go jeszcze pomoc w celowaniu: przedmiot
## najblizej linii celownika, ktory widac z oczu.
func _find_item() -> Item:
	var space := get_world_3d().direct_space_state
	var origin := _eye()
	var direction := _aim()
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + direction * REACH, Item.LAYER_WORLD | Item.LAYER_ITEMS, [get_rid()])
	var hit := space.intersect_ray(ray)
	if not hit.is_empty() and hit.collider is Item:
		return hit.collider as Item
	if _aim_shape == null:
		_aim_shape = SphereShape3D.new()
		_aim_shape.radius = REACH
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _aim_shape
	query.collision_mask = Item.LAYER_ITEMS
	query.transform = Transform3D(Basis.IDENTITY, origin)
	var best: Item = null
	var best_miss := INF
	for found: Dictionary in space.intersect_shape(query, 32):
		var item := found.collider as Item
		if item == null or item.is_held():
			continue
		var center := item.aim_center()
		var along := (center - origin).dot(direction)
		if along < 0.2 or along > REACH:
			continue
		# Tolerancja rosnie troche z odlegloscia.
		var miss := (origin + direction * along).distance_to(center)
		if miss > AIM_ASSIST + item.aim_bonus() + along * 0.06 or miss >= best_miss:
			continue
		var sight := PhysicsRayQueryParameters3D.create(origin, center, Item.LAYER_WORLD, [get_rid()])
		if space.intersect_ray(sight).is_empty():
			best_miss = miss
			best = item
	return best


## Gdzie stanie odkladany przedmiot. E ma prawie zawsze stawiac, a nie upuszczac:
## 1. powierzchnia pod celownikiem (blat, podloga); celownik na scianie albo boku stolu cofa sie
##    od niej i szuka powierzchni pod spodem, celownik w powietrzu opada az do podlogi,
## 2. w ciasnym miejscu najblizsze wolne miejsce na tej samej powierzchni (do 0,6 m dalej),
## 3. gdy tam nic sie nie zmiesci: podloga tuz przed graczem.
## null tylko wtedy, gdy naprawde nie ma gdzie.
const PLACE_RINGS: Array[float] = [0.0, 0.12, 0.22, 0.32, 0.44, 0.6]
## Roznica wysokosci, przy ktorej punkt to jeszcze ta sama powierzchnia.
const PLACE_LEVEL := 0.07


func _place_spot(held: Item) -> Variant:
	var exclude: Array[RID] = [get_rid(), held.get_rid()]
	var base := _place_surface(exclude)
	if base != Vector3.INF:
		var spot: Variant = _free_spot_near(held, base, exclude)
		if spot != null:
			return spot
	# Ostatecznie podloga przed graczem (tez gdy na blacie jest za ciasno).
	var forward := -Basis(Vector3.UP, yaw).z
	var floor_hit := _ray_down(global_position + forward * 0.7 + Vector3.UP * 1.0, 2.0, exclude)
	if floor_hit != Vector3.INF:
		return _free_spot_near(held, floor_hit, exclude)
	return null


## Punkt na poziomej powierzchni, na ktora patrzy gracz (albo INF).
func _place_surface(exclude: Array[RID]) -> Vector3:
	var space := get_world_3d().direct_space_state
	var origin := _eye()
	var aim := _aim()
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + aim * REACH, Item.LAYER_WORLD | Item.LAYER_ITEMS, exclude)
	var hit := space.intersect_ray(ray)
	var above: Vector3
	if hit.is_empty():
		above = origin + aim * REACH
	elif hit.collider is Item:
		above = hit.position
	elif (hit.normal as Vector3).y > 0.65:
		return hit.position
	else:
		# Sciana albo bok mebla: troche od niej w strone gracza i w dol.
		var normal := hit.normal as Vector3
		above = (hit.position as Vector3) + Vector3(normal.x, 0, normal.z).normalized() * 0.25
	# Nie dalej niz zasieg reki w poziomie i nie wyzej niz glowa.
	var flat := Vector2(above.x - origin.x, above.z - origin.z).limit_length(REACH)
	above = Vector3(origin.x + flat.x, minf(above.y, origin.y) + 0.05, origin.z + flat.y)
	return _ray_down(above, 3.0, exclude)


func _ray_down(from: Vector3, depth: float, exclude: Array[RID]) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * depth, Item.LAYER_WORLD, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.65:
		return Vector3.INF
	return hit.position


## Najblizsze wolne miejsce na tej samej powierzchni co `base` (albo null).
func _free_spot_near(held: Item, base: Vector3, exclude: Array[RID]) -> Variant:
	var space := get_world_3d().direct_space_state
	var shape_node := held.find_children("*", "CollisionShape3D", false, false)
	var rest := held.rest_pose()
	var basis := Basis(Vector3.UP, yaw) * rest.basis
	# Najpierw w strone gracza (blat przed nim), potem dookola.
	var toward := Vector2(global_position.x - base.x, global_position.z - base.z).angle()
	for radius in PLACE_RINGS:
		var steps := 1 if radius == 0.0 else 10
		for k in steps:
			var angle := toward + TAU * float((k + 1) / 2) / steps * (1.0 if k % 2 == 1 else -1.0)
			var candidate := base + Vector3(cos(angle), 0, sin(angle)) * radius
			var probe := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP * 0.3, candidate + Vector3.DOWN * 0.3, Item.LAYER_WORLD, exclude)
			var under := space.intersect_ray(probe)
			if under.is_empty() or absf((under.position as Vector3).y - base.y) > PLACE_LEVEL:
				continue
			var xf := Transform3D(basis, (under.position as Vector3) + rest.origin + Vector3.UP * 0.02)
			if shape_node.is_empty() or _spot_free(xf, shape_node[0] as CollisionShape3D, held):
				return xf
	return null


## Czy przedmiot zmiesci sie tam, nie wchodzac w nic, takze w gracza, ktory go odklada. Przedmiot
## wcisniety w gracza nigdy by sie nie uspokoil.
func _spot_free(xf: Transform3D, shape_node: CollisionShape3D, held: Item) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape_node.shape
	query.transform = xf * shape_node.transform
	query.collision_mask = Item.LAYER_ITEMS | Item.LAYER_WORLD | Item.LAYER_PLAYERS
	query.exclude = [held.get_rid()]
	query.margin = -0.01
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Podglad odkladania (tylko u siebie): polprzezroczysta kopia trzymanego przedmiotu tam, gdzie
## stanie. Widac od razu, gdzie wyladuje, zanim nacisniesz E.
var _place_ghost: Node3D
var _ghost_of: Item
static var _ghost_material: StandardMaterial3D


func _show_place(place: Variant) -> void:
	var held := items.held_by(peer_id) if items != null else null
	if place == null or held == null:
		if _place_ghost != null:
			_place_ghost.visible = false
		return
	if _ghost_of != held or _place_ghost == null:
		_rebuild_place_ghost(held)
	_place_ghost.visible = true
	_place_ghost.global_transform = place as Transform3D


## Kopia wygladu przedmiotu (same siatki, bez fizyki), w jednolitym jasnym, polprzezroczystym kolorze.
func _rebuild_place_ghost(held: Item) -> void:
	if _place_ghost != null:
		_place_ghost.queue_free()
	_ghost_of = held
	if _ghost_material == null:
		_ghost_material = StandardMaterial3D.new()
		_ghost_material.albedo_color = Color(1.0, 0.95, 0.8, 0.35)
		_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_place_ghost = Node3D.new()
	_place_ghost.top_level = true
	_place_ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_place_ghost)
	for source: Node in held.find_children("*", "MeshInstance3D", true, false):
		var mesh := source as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mesh.mesh
		copy.transform = held.global_transform.affine_inverse() * mesh.global_transform
		copy.material_override = _ghost_material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_place_ghost.add_child(copy)


func _throw(held: Item) -> void:
	var spin := Vector3(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0), randf_range(-6.0, 6.0))
	var push := _aim() * THROW_SPEED + Vector3.UP * THROW_LIFT + velocity * 0.5
	items.release(held, _hand_transform(held), push, spin)


## Miejsce przedmiotu w dloni, ale nie za sciana, gdy gracz stoi tuz przy niej.
func _hand_transform(held: Item) -> Transform3D:
	var hand := hold_transform() * held.held_pose(is_local)
	var origin := _eye()
	var ray := PhysicsRayQueryParameters3D.create(origin, hand.origin, Item.LAYER_WORLD, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		hand.origin = (hit.position as Vector3).move_toward(origin, 0.2)
	return hand


## Gdzie jest przedmiot trzymany przez tego gracza. Lokalnie przed kamera, u kukielki miedzy dlonmi.
func hold_transform() -> Transform3D:
	if is_local:
		return camera.global_transform * Transform3D(Basis.IDENTITY, HOLD_OFFSET)
	var facing := Basis(Vector3.UP, yaw)
	return Transform3D(facing, global_position + facing * CarryPose.HANDS)


## Trafienie lecacym przedmiotem: wszyscy widza, ze postac oberwala, a trafiony leci kawalek do tylu.
func take_hit(push: Vector3) -> void:
	hits_taken += 1
	_play_once("Hit_A", 0.45)
	GameSound.play(GameSound.Kind.HIT, self, global_position + Vector3.UP * 1.3)
	if not is_local:
		return
	var flat := Vector3(push.x, 0.0, push.z)
	velocity += flat.normalized() * minf(flat.length() * 0.6, HIT_KNOCKBACK_MAX) + Vector3.UP * 2.5
	_shake.add(SHAKE_HIT)


## Potracenie przez autobus: leci wysoko i daleko.
func hurl(push: Vector3) -> void:
	GameSound.play(GameSound.Kind.HIT, self, global_position + Vector3.UP * 1.3, 4.0, 0.8)
	if is_local:
		velocity = push
		_shake.add(1.0)


## Gdzie jest teraz glowa, takze u lezacego.
func head_place() -> Vector3:
	return _ragdoll.head_position() if _ragdoll != null and _ragdoll.is_limp() else global_position + Vector3.UP * 0.4


func is_fallen() -> bool:
	return GameClock.now() < fallen_until


## Wywrotka, u wszystkich taka sama: `push` to pchniecie, `turn` obrot ciala, a `chance` ziarno losowania.
## `kicked` znaczy, ze ktos pomogl. Wtedy nogi leca pierwsze.
func fall(push: Vector3, turn: float, chance: int, kicked: bool) -> void:
	fallen_until = GameClock.now() + FALL_SECONDS
	_animation_lock = 0.0
	_go_limp(push, turn, chance, kicked, LIMP_SECONDS)
	if not is_local:
		return
	_shake.add(SHAKE_HIT)
	var held := items.held_by(peer_id) if items != null else null
	if held != null:
		_show_place(null)
		items.release(held, _hand_transform(held), velocity + Vector3.UP * 3.0, Vector3(4.0, 2.0, 3.0))


func _go_limp(push: Vector3, turn: float, chance: int, kicked: bool, seconds: float) -> void:
	_fall_yaw = turn
	_limp_until = GameClock.now() + seconds
	if _ragdoll != null:
		_ragdoll.start(push, kicked, chance)


## Koniec bezwladu: przewrocony wstaje, a nieprzytomny lezy dalej.
func _update_ragdoll() -> void:
	if lying and not _was_lying and not is_fallen():
		_go_limp(Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -0.8), yaw, slot, false, COLLAPSE_SECONDS)
	_was_lying = lying
	if _ragdoll == null or not _ragdoll.is_limp() or GameClock.now() < _limp_until:
		return
	_ragdoll.stop()
	if not lying:
		_play_once("Lie_StandUp", _animation.get_animation("Lie_StandUp").length / STAND_UP_SPEED, STAND_UP_SPEED)


## Zamach noga. Trafienie rozstrzyga gospodarz (Slapstick).
func kick() -> void:
	_play_once("Unarmed_Melee_Attack_Kick", KICK_SECONDS, 1.5)
	if hands != null:
		hands.kick()


## Gest z kolka. `seconds` 0 trwa, dopoki gracz sie nie ruszy, a `product` to rzecz podniesiona w toascie.
func start_gesture(id: StringName, seconds: float, product: StringName, beat: Callable) -> void:
	if _gestures == null or is_fallen() or lying:
		return
	stop_gesture()
	gesture = id
	_gesture_since = GameClock.now()
	_gesture_seconds = seconds
	_beat = beat
	_gestures.beat = beat
	if id == &"sit":
		_play_once("Sit_Floor_Down", 1.0 / SIT_SPEED, SIT_SPEED)
	else:
		_gestures.start(id, _shadow_only(SipPose.make_prop(product)) if product != &"" else null)
	if hands != null:
		hands.gesture(id, product)


func stop_gesture() -> void:
	if gesture == &"":
		return
	if gesture == &"sit" and not is_fallen() and not lying:
		_animation_lock = 0.0
		if ground_speed() < 0.5:
			_play_once("Sit_Floor_StandUp", 1.13 / STAND_UP_SPEED, STAND_UP_SPEED)
	gesture = &""
	_gestures.stop()
	if hands != null:
		hands.gesture(&"", &"")


## Puszki stukaja sie w tym miejscu.
func clink(point: Vector3) -> void:
	_gestures.clink(point)
	if hands != null:
		hands.clink()


## Rece i nogi sa zajete, wiec wozek i skrzynka musza poczekac.
func lets_go() -> bool:
	return is_fallen() or gesture in [&"sit", &"dance", &"guitar"]


## Uderzenie radia, a gdy go nie znamy, zwykly zegar.
func dance_beat() -> float:
	return _beat.call() if _beat.is_valid() else GameClock.now() * 2.0


func _update_gesture() -> void:
	if gesture == &"":
		return
	var passed := GameClock.now() - _gesture_since
	_gestures.pitch = pitch
	var over := _gesture_seconds > 0.0 and passed > _gesture_seconds
	if _gesture_seconds <= 0.0 and passed > GESTURE_GRACE:
		var on_floor := is_on_floor() if is_local else _remote_on_floor
		over = not on_floor or ground_speed() > GESTURE_STOP_SPEED or crouch_amount > 0.5
	if over or lying or is_fallen():
		stop_gesture()


## Predkosc po ziemi, u wlasnej postaci i u kukielki. W powietrzu zero.
func ground_speed() -> float:
	if is_local:
		return Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	return _remote_speed if _remote_on_floor else 0.0


func kick_camera(amount: float) -> void:
	_shake.add(amount)


# --- Kukielka ---------------------------------------------------------------

## Stan odebrany od wlasciciela kukielki, z jego czasem nadania.
func _on_player_state(id: int, state: Dictionary) -> void:
	if id != peer_id:
		return
	var sent := float(state.get("t", 0.0))
	# Roznica zegarow nadawcy i naszego plus czas w drodze. Bierzemy najmniejsza widziana,
	# bo to pakiet, ktory doszedl najszybciej. Powolne luzowanie chroni przed rozjazdem zegarow.
	var offset := Time.get_ticks_msec() / 1000.0 - sent
	_clock_offset = offset if not _has_state else minf(_clock_offset, offset)
	var entry := {
		"t": sent,
		"p": state.get("p", position) as Vector3,
		"y": float(state.get("y", 0.0)),
	}
	if not _has_state or (entry.p as Vector3).distance_to(_newest_position()) > SNAP_DISTANCE:
		position = entry.p
		yaw = entry.y
		_snapshots.clear()
	if _snapshots.is_empty() or sent > float(_snapshots.back().t):
		_snapshots.append(entry)
		while _snapshots.size() > MAX_SNAPSHOTS:
			_snapshots.pop_front()
	_has_state = true
	pitch = float(state.get("x", 0.0))
	crouch_amount = float(state.get("c", 0.0))
	_remote_speed = float(state.get("s", 0.0))
	_remote_on_floor = bool(state.get("f", true))
	# Kucajaca kukielka ma nizszy ksztalt, zeby przedmiot nad nia przelecial.
	_set_crouched_shape(crouch_amount > 0.5)


func _newest_position() -> Vector3:
	return _snapshots.back().p if not _snapshots.is_empty() else position


## Kukielka pokazuje stan sprzed INTERP_DELAY, interpolujac miedzy dwoma odebranymi.
## Dzieki temu nierowno przychodzace pakiety nie daja szarpania.
func _remote_move(delta: float) -> void:
	if _snapshots.is_empty():
		return
	_clock_offset += delta * OFFSET_RELAX
	var render := Time.get_ticks_msec() / 1000.0 - _clock_offset - INTERP_DELAY
	while _snapshots.size() > 2 and float(_snapshots[1].t) <= render:
		_snapshots.pop_front()
	var a: Dictionary = _snapshots[0]
	if _snapshots.size() == 1 or render <= float(a.t):
		position = a.p
		yaw = a.y
		return
	var b: Dictionary = _snapshots[1]
	var span := maxf(float(b.t) - float(a.t), 0.001)
	# Za ostatnim stanem przewidujemy jeszcze chwile ruch, potem stoimy.
	var weight := minf((render - float(a.t)) / span, 1.0 + MAX_EXTRAPOLATION / span)
	position = (a.p as Vector3).lerp(b.p, weight)
	yaw = lerp_angle(a.y, b.y, clampf(weight, 0.0, 1.0))


# --- Wspolne ----------------------------------------------------------------

func _process(delta: float) -> void:
	if is_local:
		_pad_look(delta)
	else:
		_remote_move(delta)
	_update_ragdoll()
	_update_gesture()
	_turn_body(delta)
	head.position.y = lerpf(EYE_HEIGHT, CROUCH_EYE_HEIGHT, crouch_amount)
	head.rotation = Vector3(pitch, yaw, 0.0)
	if is_local:
		_update_camera(delta)
	_update_animation()
	if _carry_pose != null:
		# Jednorazowe animacje maja wlasny ruch rak, wiec na ich czas poza puszcza.
		var busy := Time.get_ticks_msec() / 1000.0 < _animation_lock
		_carry_pose.pushing = pushing
		_carry_pose.holding = not busy and not lets_go() and (carrying or pushing or (items != null and items.held_by(peer_id) != null))
	_update_steps(delta)


## Przewrocony lezy tak, jak upadl, a wstajac odwraca sie tam, gdzie patrzy.
func _turn_body(delta: float) -> void:
	if is_fallen():
		model_root.rotation.y = _fall_yaw
	elif GameClock.now() < fallen_until + 0.4:
		model_root.rotation.y = lerp_angle(model_root.rotation.y, yaw, 1.0 - exp(-14.0 * delta))
	else:
		model_root.rotation.y = yaw


## Kroki i ladowanie, u wlasnej postaci i u kukielek. Liczymy przebyta droge po ziemi.
func _update_steps(delta: float) -> void:
	var on_floor := is_on_floor() if is_local else _remote_on_floor
	var feet := global_position
	if _last_feet == Vector3.INF:
		_last_feet = feet
	var moved := Vector2(feet.x - _last_feet.x, feet.z - _last_feet.z).length()
	_last_feet = feet
	if moved > SNAP_DISTANCE or seated or in_bus:
		return
	var gain := (OWN_STEP_DB if is_local else 0.0) + (CROUCH_STEP_DB if crouch_amount > 0.5 else 0.0)
	if not on_floor:
		_air_time += delta
		# Po wyladowaniu pierwszy krok pada szybciej.
		_step_distance = 0.0
		return
	if _air_time > LAND_MIN_AIR:
		GameSound.play(GameSound.Kind.LAND, self, feet, gain)
	_air_time = 0.0
	var speed := Vector2(velocity.x, velocity.z).length() if is_local else _remote_speed
	_step_distance += moved
	if _step_distance >= STRIDE_BASE + speed * STRIDE_PER_SPEED:
		_step_distance = 0.0
		GameSound.play(GameSound.Kind.STEP_WOOD if _on_wood(feet) else GameSound.Kind.STEP_GRASS, self, feet, gain)


func _on_wood(feet: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.2, feet + Vector3.DOWN * 0.3, Item.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and (hit.collider as Node).is_in_group(WOOD_GROUP)


## Kamera lokalnego gracza: pozycja z ciala interpolowanego miedzy krokami fizyki (ekran ma czesto
## 120 Hz, a fizyka 60 Hz), a obrot prosto z myszy w tej klatce, bez opoznienia.
func _update_camera(delta: float) -> void:
	var body := get_global_transform_interpolated()
	camera.global_position = body.origin + Vector3.UP * head.position.y
	var shake := _shake.update(delta) * float(Settings.value("camera_shake"))
	camera.global_basis = Basis.from_euler(Vector3(pitch, yaw, 0.0) + shake)
	# Suwak wstrzasow w ustawieniach wylacza tez bujanie.
	var time := Time.get_ticks_msec() / 1000.0
	var drunk := DRUNK_ROLL * sway * float(Settings.value("camera_shake"))
	camera.rotate_object_local(Vector3.BACK, sin(time * 1.1) * drunk)
	camera.rotate_object_local(Vector3.RIGHT, sin(time * 0.7) * drunk * 0.4)
	_follow_gesture(delta)
	_lie_down(delta, body.origin)
	var fov := float(Settings.value("fov")) + (SPRINT_FOV_BONUS if sprinting else 0.0)
	camera.fov = lerpf(camera.fov, fov, 1.0 - exp(-8.0 * delta))


## Siedzacy ma oczy nizej, a tanczacy podskakuje w rytm. Podskoki wylacza suwak wstrzasow.
func _follow_gesture(delta: float) -> void:
	_seated = move_toward(_seated, 1.0 if gesture == &"sit" or seated else 0.0, delta * 2.4)
	camera.global_position.y -= SEAT_DROP * smoothstep(0.0, 1.0, _seated)
	if gesture != &"dance":
		return
	var now := dance_beat()
	var weight := minf((GameClock.now() - _gesture_since) * 3.0, 1.0) * float(Settings.value("camera_shake"))
	camera.global_position.y += absf(sin(now * PI)) * 0.07 * weight
	camera.rotate_object_local(Vector3.BACK, sin(now * PI) * 0.035 * weight)


## Glowa lezy na ziemi, wiec oczy tez. Dalej da sie rozgladac. Przechyl wylacza suwak wstrzasow.
func _lie_down(delta: float, feet: Vector3) -> void:
	var limp := _ragdoll != null and _ragdoll.is_limp()
	_camera_down = move_toward(_camera_down, 1.0 if limp or lying else 0.0, delta * (7.0 if limp else 2.2))
	var up := Basis(Vector3.UP, yaw).inverse() * _ragdoll.head_up() if limp else Vector3.UP
	_camera_tilt = _camera_tilt.lerp(Vector2(up.z, -up.x), 1.0 - exp(-10.0 * delta))
	if _camera_down <= 0.0:
		return
	var weight := smoothstep(0.0, 1.0, _camera_down)
	var head_at := _ragdoll.head_position() if limp else feet + Vector3.UP * LYING_EYE
	camera.global_position.y = lerpf(camera.global_position.y, maxf(head_at.y, feet.y + LYING_EYE), weight)
	# Nie dalej niz promien ciala, bo za nim moze byc sciana.
	var aside := Vector3(head_at.x - feet.x, 0.0, head_at.z - feet.z).limit_length(0.25)
	camera.global_position += aside * weight
	var tilt := _camera_tilt * weight * float(Settings.value("camera_shake"))
	camera.rotate_object_local(Vector3.RIGHT, asin(clampf(tilt.x, -1.0, 1.0)) * 0.7)
	camera.rotate_object_local(Vector3.BACK, asin(clampf(tilt.y, -1.0, 1.0)) * 0.8)


func _update_animation() -> void:
	if Time.get_ticks_msec() / 1000.0 < _animation_lock:
		return
	var speed := Vector2(velocity.x, velocity.z).length() if is_local else _remote_speed
	var on_floor := is_on_floor() if is_local else _remote_on_floor
	var wanted := "Idle"
	if lying:
		wanted = "Lie_Idle"
	elif in_bus:
		wanted = "Sit_Chair_Idle"
	elif gesture == &"sit" or seated:
		wanted = "Sit_Floor_Idle"
	elif not on_floor:
		wanted = "Jump_Idle"
	elif speed > SPEED * 1.1:
		wanted = "Running_A"
	elif speed > 0.5:
		wanted = "Walking_A"
	_play(wanted)


## Jednorazowa animacja pracy, np. rabanie. Widza ja inni gracze.
func play_action(animation_name: String, seconds: float) -> void:
	_play_once(animation_name, seconds)


## Lyk albo kes. `product` to id z Catalog.PRODUCTS, jego model widac w dloni.
func sip(product: StringName) -> void:
	if _sip_pose == null:
		return
	_sip_pose.start(_shadow_only(SipPose.make_prop(product)))
	if hands != null:
		hands.sip(product, float(Catalog.PRODUCTS[product]["promile"]) > 0.0)


## Wlasna postac tylko rzuca cien, wiec to, co trzyma, tez.
func _shadow_only(prop: Node3D) -> Node3D:
	if prop != null and is_local:
		for mesh: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return prop


func _play_once(animation_name: String, seconds: float, speed := 1.0) -> void:
	if _animation == null or not _animation.has_animation(animation_name):
		return
	_animation_lock = Time.get_ticks_msec() / 1000.0 + seconds
	_current_animation = animation_name
	_animation.play(animation_name, 0.1, speed)
	_animation.seek(0.0, true)


func _play(animation_name: String) -> void:
	if _animation == null or animation_name == _current_animation or not _animation.has_animation(animation_name):
		return
	_current_animation = animation_name
	_animation.play(animation_name, 0.2)
