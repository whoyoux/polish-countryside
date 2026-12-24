class_name ViewHands
extends Node3D
## Rece lokalnego gracza w kadrze: reklamowka, picie, jedzenie, siekiera i pchanie wozka.
## Caly zestaw jest zmniejszony i stoi tuz przed kamera, blizej niz sciana, do ktorej da sie podejsc.

const B := preload("res://scripts/village/builder.gd")
const EmptiesModel := preload("res://scripts/gameplay/empties_model.gd")

const RIG_SCALE := 0.3
## Wysokosc osi chwytu w modelu arm i uchwytow w hand_bag.
const GRIP := 0.1
const BAG_HANDLE := 0.7
const BAG_MOUTH := 0.36
const EASE := 11.0
const SIP_SECONDS := 1.4
const GRAB_SECONDS := 0.38
const SWING_SECONDS := 0.8
const KICK_SECONDS := 0.5
## Kolor rekawa dla kazdej postaci z Player.CHARACTERS.
const SLEEVES: Array[Color] = [Color("2fa39a"), Color("94683c"), Color("d9372f"), Color("ddd3b8")]
## Buty i nogawki tych samych postaci.
const LEGS: Array[Color] = [Color("2fa39a"), Color("4b4b52"), Color("3b4a5c"), Color("4f6d8a")]
const SHOES: Array[Color] = [Color("ece7da"), Color("4a3423"), Color("7a5a3a"), Color("4a3423")]
## Gdzie w reklamowce stoja kolejne puszki: x, z i pochylenie.
const CAN_PLACES: Array[Vector3] = [
	Vector3(-0.07, 0.03, 10), Vector3(0.08, -0.02, -12), Vector3(0.0, -0.05, 4), Vector3(0.03, 0.06, -6),
	Vector3(-0.12, -0.05, 20), Vector3(0.13, 0.05, -22), Vector3(-0.03, 0.0, 2),
]

## Pozy: [polozenie, obrot w stopniach] chwytu, w metrach przed kamera, zanim zestaw sie zmniejszy.
const LEFT_AWAY := [Vector3(-0.5, -1.25, -0.75), Vector3(-20, 0, 0)]
const RIGHT_AWAY := [Vector3(0.55, -1.35, -0.75), Vector3(-20, 0, 0)]
const RIGHT_BAG := [Vector3(0.86, -0.46, -1.12), Vector3(38, 12, 62)]
const LEFT_SIP := [Vector3(-0.12, -0.36, -0.72), Vector3(24, -30, 10)]
const LEFT_BITE := [Vector3(-0.1, -0.36, -0.7), Vector3(24, -30, 40)]
const LEFT_REACH := [Vector3(-0.14, -0.4, -1.1), Vector3(26, -28, -30)]
## Dlon na raczce wozka, wzgledem gracza: lewa, a prawa to jej lustro.
const PUSH_TURN := Vector3(-14, 0, -90)
## Raczka jest blizej oka niz reklamowka, wiec dlonie bylyby za duze.
const HANDLE_SCALE := 0.6
const LEFT_CARRY := [Vector3(0.02, -0.66, -1.0), Vector3(12, -12, -60)]
const RIGHT_CARRY := [Vector3(0.95, -0.62, -1.0), Vector3(12, 12, 60)]
const RIGHT_AXE := [Vector3(0.3, -0.46, -0.85), Vector3(-10, 0, 8)]

var player: Player

var _rig: Node3D
var _left: Node3D
var _right: Node3D
var _bag: Node3D
var _cans: Node3D
var _axe: Node3D
var _prop: Node3D
var _drinks := false
var _sip_time := INF
var _grab_time := INF
var _swing_time := INF
var _leg: Node3D
var _kick_time := INF
var _bag_key := ""
var _walk := 0.0
var _lag := Vector2.ZERO
var _last_look := Vector2.ZERO
var _dip := 0.0
## Jak mocno rece trzymaja juz raczke wozka, 0-1.
var _held := 0.0


func _ready() -> void:
	_rig = Node3D.new()
	_rig.scale = Vector3.ONE * RIG_SCALE
	add_child(_rig)
	_left = _make_arm(false)
	_right = _make_arm(true)
	_bag = Node3D.new()
	_rig.add_child(_bag)
	B.model(_bag, "props/hand_bag", Vector3.DOWN * BAG_HANDLE)
	_cans = B.group(_bag, "Cans", Vector3.DOWN * (BAG_HANDLE - BAG_MOUTH))
	_axe = B.group(_right, "Axe", Vector3.ZERO)
	B.model(_axe, "props/axe", Vector3.DOWN * 0.16, 180.0)
	_axe.visible = false
	_leg = B.group(_rig, "Foot", Vector3.ZERO)
	var leg := B.model(_leg, "props/leg", Vector3.ZERO, 180.0)
	_leg.visible = false
	_dress(_rig)
	B.tint(leg, "Leg", LEGS[player.slot % LEGS.size()])
	B.tint(leg, "Shoe", SHOES[player.slot % SHOES.size()])
	_place(_left, LEFT_AWAY, 1.0)
	_place(_right, RIGHT_AWAY, 1.0)


func _make_arm(right: bool) -> Node3D:
	var holder := B.group(_rig, "Right" if right else "Left", Vector3.ZERO)
	var arm := B.model(holder, "props/arm", Vector3.DOWN * GRIP)
	# Model patrzy w +Z i jest wtedy lewa reka, prawa to jej lustro.
	arm.basis = Basis(Vector3.UP, PI).scaled(Vector3(-1.0 if right else 1.0, 1.0, 1.0))
	B.tint(arm, "Sleeve", SLEEVES[player.slot % SLEEVES.size()])
	return holder


## Wlasne cialo rzuca cien, a rece sa w jego srodku, wiec cieni na nich nie rysujemy.
func _dress(root: Node3D) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface).duplicate() as BaseMaterial3D
			material.disable_receive_shadows = true
			mesh.set_surface_override_material(surface, material)
		mesh.material_override = null


# --- Co robia rece ----------------------------------------------------------------

func sip(product: StringName, drinks: bool) -> void:
	_drop_prop()
	_prop = SipPose.make_prop(product)
	if _prop == null:
		return
	_drinks = drinks
	_sip_time = 0.0
	_left.add_child(_prop)
	_prop.position = Vector3.DOWN * 0.13
	_dress(_prop)


func grab() -> void:
	_grab_time = 0.0


func swing() -> void:
	_swing_time = 0.0


func kick() -> void:
	_kick_time = 0.0


## Tyle puszek wystaje z reklamowki, ile mniej wiecej w niej jest.
func fill(empties: Dictionary, capacity: int) -> void:
	var kinds: Array[StringName] = []
	for kind: StringName in empties:
		for i in int(empties[kind]):
			kinds.append(kind)
	var full := clampf(float(kinds.size()) / capacity, 0.0, 1.0)
	var shown := mini(ceili(full * CAN_PLACES.size()), kinds.size())
	var key := "%d %s" % [kinds.size(), empties]
	if key == _bag_key:
		return
	_bag_key = key
	for old in _cans.get_children():
		_cans.remove_child(old)
		old.queue_free()
	for i in shown:
		var place := CAN_PLACES[i]
		# Bierzemy rowno z calej listy, zeby bylo widac i puszki, i butelki.
		@warning_ignore("integer_division")
		var kind := kinds[i * kinds.size() / shown]
		var model := EmptiesModel.standing(kind, i)
		_cans.add_child(model)
		model.position = Vector3(place.x, lerpf(-0.16, -0.05, full), place.y)
		model.rotation_degrees = Vector3(place.z * 0.6, i * 50.0, place.z)
	_dress(_cans)
	_bag.scale = Vector3(lerpf(0.72, 1.12, full), 1.0, lerpf(0.55, 1.15, full))


## Do zrzutow: ruch zatrzymany w tej sekundzie.
func preview(what: String, seconds: float) -> void:
	match what:
		"sip", "eat":
			if _prop == null:
				sip(&"harnol" if what == "sip" else &"roll", what == "sip")
			_sip_time = seconds
		"swing":
			_swing_time = seconds
		"grab":
			_grab_time = seconds
		"kick":
			_kick_time = seconds


func _drop_prop() -> void:
	_sip_time = INF
	if _prop != null:
		_prop.queue_free()
		_prop = null


# --- Co klatke ----------------------------------------------------------------------

func _process(delta: float) -> void:
	var item := player.items != null and player.items.held_by(player.peer_id) != null
	var both := player.pushing or item or player.carrying
	visible = not player.lying and not player.is_fallen() and player.camera.current
	_kick_pose(delta)
	var left: Array = LEFT_AWAY
	var right: Array = RIGHT_BAG
	var ease := 1.0 - exp(-EASE * delta)
	if player.pushing:
		left = _on_handle(-1.0)
		right = _on_handle(1.0)
	elif both:
		left = LEFT_CARRY
		right = RIGHT_CARRY
	_bag.visible = not both and _swing_time == INF
	_axe.visible = _swing_time != INF
	if _sip_time != INF:
		left = _sip_pose(delta)
	elif _grab_time != INF:
		_grab_time += delta
		left = LEFT_REACH if _grab_time < GRAB_SECONDS * 0.55 else LEFT_AWAY
		ease = 1.0 - exp(-EASE * 2.0 * delta)
		if _grab_time >= GRAB_SECONDS:
			_grab_time = INF
	if _swing_time != INF:
		right = _swing_pose(delta)
		ease = 1.0
	_place(_left, left, 1.0 - exp(-EASE * delta) if _swing_time != INF else ease)
	_place(_right, right, ease)
	# Na raczce rece musza siedziec dokladnie, a nie doganiac kamere.
	_held = move_toward(_held, 1.0 if player.pushing and _sip_time == INF else 0.0, delta * 5.0)
	if player.pushing:
		_place(_left, left, _held if _sip_time == INF else 0.0)
		_place(_right, right, _held)
	_left.scale = Vector3.ONE * lerpf(1.0, HANDLE_SCALE, _held)
	_right.scale = _left.scale
	# Reklamowka wisi pionowo, chocby reka sie przechylala.
	_bag.position = _right.position
	_bag.rotation = Vector3(_lag.y * 1.6 - player.pitch * 0.35, 0.5 + _lag.x, _lag.x * 2.0)
	_sway(delta)


## Raczka wozka stoi w swiecie, wiec przeliczamy ja do kamery. Skala zestawu tego nie psuje,
## bo zmniejsza go wzgledem oka.
func _on_handle(side: float) -> Array:
	var body := Transform3D(Basis(Vector3.UP, player.yaw), player.camera.global_position + Vector3.DOWN * player.head.position.y)
	var place := player.camera.global_transform.affine_inverse() * body
	var turn := PUSH_TURN * Vector3(1.0, -side, -side) * PI / 180.0
	return [place * (CarryPose.HANDLE * Vector3(side, 1.0, 1.0)), (place.basis * Basis.from_euler(turn)).get_euler() * 180.0 / PI]


func _sip_pose(delta: float) -> Array:
	_sip_time += delta
	if _sip_time >= SIP_SECONDS:
		_drop_prop()
		return LEFT_AWAY
	if _sip_time > SIP_SECONDS - 0.3:
		return LEFT_AWAY
	if _drinks:
		var tilt := smoothstep(0.25, 0.75, _sip_time) * 62.0
		return [LEFT_SIP[0] + Vector3(0.0, 0.1, 0.05) * tilt / 62.0, LEFT_SIP[1] + Vector3(tilt, 0, 0)]
	# Trzy kesy.
	return [LEFT_BITE[0] + Vector3(0, 0.05, 0.12) * maxf(sin(_sip_time * 15.0), 0.0), LEFT_BITE[1]]


## Zamach nad glowe i uderzenie.
func _swing_pose(delta: float) -> Array:
	_swing_time += delta
	if _swing_time >= SWING_SECONDS:
		_swing_time = INF
		return RIGHT_AWAY
	var up := smoothstep(0.0, 0.32, _swing_time)
	var down := smoothstep(0.32, 0.46, _swing_time)
	var gone := smoothstep(0.62, SWING_SECONDS, _swing_time)
	# Reka obraca sie mniej niz siekiera, bo reszte robi nadgarstek.
	var turn := lerpf(lerpf(20.0, 45.0, up), 12.0, down)
	_axe.rotation_degrees.x = lerpf(lerpf(-20.0, 15.0, up), -95.0, down)
	return [RIGHT_AXE[0] + Vector3(0.0, 0.35 * up - 0.4 * down - 0.9 * gone, -0.2 * down), Vector3(turn, 0.0, 8.0)]


## Noga wylatuje z dolu, but mignie przed oczami i wraca.
func _kick_pose(delta: float) -> void:
	_leg.visible = _kick_time < KICK_SECONDS
	if not _leg.visible:
		return
	_kick_time += delta
	var out := smoothstep(0.0, 0.18, _kick_time) * (1.0 - smoothstep(0.26, KICK_SECONDS, _kick_time))
	_leg.position = Vector3(0.2, -1.6, -0.9).lerp(Vector3(0.05, -0.42, -1.75), out)
	_leg.rotation_degrees = Vector3(lerpf(60.0, 108.0, out), lerpf(0.0, 6.0, out), 4.0)


func _place(hand: Node3D, pose: Array, weight: float) -> void:
	hand.position = hand.position.lerp(pose[0], weight)
	var turn: Vector3 = pose[1]
	hand.quaternion = hand.quaternion.slerp(Quaternion.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), deg_to_rad(turn.z))), weight)


## Rece ida w rytm krokow i spozniaja sie za wzrokiem.
func _sway(delta: float) -> void:
	var look := Vector2(player.yaw, player.pitch)
	var turned := Vector2(angle_difference(look.x, _last_look.x), _last_look.y - look.y)
	_last_look = look
	_lag = (_lag + turned * 0.35).limit_length(0.12)
	_lag = _lag.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	var speed := player.ground_speed()
	_walk += delta * speed * 1.9
	_dip = lerpf(_dip, clampf(-player.velocity.y * 0.02, -0.08, 0.08), 1.0 - exp(-10.0 * delta))
	var stride := clampf(speed / 4.5, 0.0, 1.4)
	var time := Time.get_ticks_msec() / 1000.0
	var bob := Vector3(cos(_walk) * 0.022, -absf(sin(_walk)) * 0.03, 0.0) * stride
	var drunk := Vector3(sin(time * 1.3), sin(time * 1.9) * 0.6, 0.0) * 0.05 * player.sway
	var breath := Vector3(0.0, sin(time * 1.6) * 0.006, 0.0)
	if player.pushing:
		bob = Vector3.ZERO
		drunk = Vector3.ZERO
		_lag = Vector2.ZERO
	_rig.position = (bob + drunk + breath + Vector3(-_lag.x, _lag.y + _dip, 0.0)) * RIG_SCALE
