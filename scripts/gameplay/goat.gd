class_name Goat
extends LifeModule
## Koza ekipy. Kupuje sie ja od Zdziska spod stodoly, potem mieszka przy melinie i daje sie prowadzic na sznurku.
## Pozytek: Mietek nie podchodzi do nikogo, przy kim ona stoi, na lace soltysa kosi sama (srednio), a na kampanii
## zjada tabliczki. Szkoda: zjada puszki lezace w poblizu, w nocy zaglada do schowka i czasem bodzie tego, kto ja prowadzi.
## Chodzi u gospodarza (Walker), polozenie idzie razem z innymi postaciami.
## Wiadomosci: prosby "goat_buy" i "goat_lead", stan "goat" (czy nasza "x", kto prowadzi "o") i "goat_did" (co robi "m").

const Data := preload("res://scripts/npc/npc_data.gd")
const B := preload("res://scripts/village/builder.gd")
const MODEL := "res://assets/models/characters/goat.glb"

const PRICE := 3500
## Tu stoi, dopoki nikt jej nie kupi.
const FOR_SALE := Vector3(-8.4, 0, 26.6)
const FOR_SALE_YAW := 3.9
## Miejsce obok meliny, wzgledem jej srodka.
const HOME := Vector3(4.6, 0, 1.6)
## Przy tych predkosciach nogi sie nie slizgaja, jak u Burka.
const WALK_PACE := 1.9
const RUN_PACE := 4.05
const RUN_FROM := 3.4

const WALK_SPEED := 1.6
const LEAD_SPEED := 6.4
const ROPE := 2.3
## Dalej sznurek sie zrywa, na przyklad gdy ktos odjechal PKS-em.
const ROPE_BREAKS := 22.0
const GRAZE := 13.0
const EAT_SECONDS := 1.6
const HUNGRY_LED := 4.0
const HUNGRY_FREE := 22.0
const LED_BITE := 2.6
## Puszczona gdzies daleko po tylu sekundach wraca do domu.
const AWAY_SECONDS := 60.0
const GUARD_DISTANCE := 7.0
const MEADOW_RANGE := 15.0
const MOW_SECONDS := 2.2
const MOW_QUALITY := 0.62
const NIGHT_BITE_CHANCE := 0.35
const NIGHT_BITE := 4
const BUTT_SECONDS := 40.0
const BUTT_CHANCE := 0.12
const BUTT_PUSH := 3.2

## Testy nie lubia, gdy koza bodzie sama z siebie.
static var random_butts := true

var owned := false
var leader := 0

var _walker: Walker
## Kto ja ostatnio prowadzil: na niego idzie zaplata za koszenie.
var _owner := 0
var _anchor := Vector3.INF
var _away := 0.0
var _hungry_in := HUNGRY_FREE
var _busy := 0.0
var _spot := -1
var _patch := -1
var _butt_in := BUTT_SECONDS

var _model: Node3D
var _player: AnimationPlayer
var _rope: MeshInstance3D
var _goal := FOR_SALE
var _goal_yaw := FOR_SALE_YAW
var _speed := 0.0
var _act := ""
var _act_left := 0.0
var _bleat_in := 15.0


func _ready() -> void:
	_model = (load(MODEL) as PackedScene).instantiate()
	_model.position = FOR_SALE
	_model.rotation.y = FOR_SALE_YAW
	add_child(_model)
	_player = _model.get_node("AnimationPlayer")
	for animation: String in _player.get_animation_list():
		_player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	_rope = MeshInstance3D.new()
	var rope := CylinderMesh.new()
	rope.top_radius = 0.012
	rope.bottom_radius = 0.012
	rope.height = 1.0
	rope.radial_segments = 5
	rope.rings = 0
	_rope.mesh = rope
	_rope.material_override = B.material(Color("b99b62"))
	_rope.visible = false
	add_child(_rope)


func place() -> Vector3:
	return _walker.position if _walker != null else _model.global_position


func home() -> Vector3:
	return life.den.basis_of() * HOME + (life.in_village("den")[0] as Node3D).global_position


## Czy w tym miejscu koza odstrasza Mietka.
func guards(point: Vector3) -> bool:
	return owned and place().distance_to(point) < GUARD_DISTANCE


# --- Lokalny gracz -------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	return [{ "type": "goat_lead" if owned else "goat_buy", "point": _model.global_position + Vector3.UP * 0.8, "reach": Life.TALK_REACH, "size": 0.6 }]


func hint_for(_target: Dictionary) -> String:
	if not owned:
		return tr("Kup kozę od Zdziśka (%s)") % Catalog.format_money(PRICE)
	return tr("Puść kozę") if leader == Net.local_id() else tr("Weź kozę na sznurek")


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type) })


# --- Gospodarz -----------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"goat_buy":
			if not owned and zul.can_act() and player.global_position.distance_to(place()) <= Life.HOST_REACH:
				_buy(peer, zul)
		"goat_lead":
			if leader == peer:
				_let_go()
			elif owned and _can_lead(peer) and player.global_position.distance_to(place()) <= Life.HOST_REACH:
				_owner = peer
				_drop_plans()
				_hungry_in = HUNGRY_LED
				_send(true, peer)
		_:
			return false
	return true


func _buy(peer: int, zul: ZulState) -> void:
	if life.residents.is_enemy(zul, &"zdzisiek"):
		_zdzisiek(peer, "Tobie? Kozy szkoda.")
	elif zul.money < PRICE:
		_zdzisiek(peer, "Za darmo to jest muczenie. Koza kosztuje.")
	else:
		zul.add_money(-PRICE)
		_owner = peer
		_send(true, peer)
		_zdzisiek(peer, "Bierz, bierz. Je wszystko. Mówię poważnie: wszystko. Zwrotów nie przyjmuję.")
		for other: int in life.zuls:
			life.tell(other, { "a": "note", "t": "Ekipa ma kozę! Będzie mieszkać przy melinie, a chodzić na sznurku." })


func _zdzisiek(peer: int, text: String) -> void:
	life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"zdzisiek"]["name"], "t": text })


func _can_lead(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and life.world.player_of(peer) != null and zul.can_act() and not life.slapstick.is_down(peer) \
		and not life.tractor.is_riding(peer) and not life.trip.is_away(peer)


func _let_go() -> void:
	_anchor = place()
	_away = AWAY_SECONDS
	_drop_plans()
	_hungry_in = HUNGRY_FREE / 2.0
	_send(true, 0)


func _drop_plans() -> void:
	_spot = -1
	_patch = -1
	if _walker != null:
		_walker.stop()


func host_tick(delta: float) -> void:
	if _walker == null:
		_walker = Walker.new(life.nav, home() if owned else FOR_SALE, FOR_SALE_YAW)
		_anchor = home()
	if not owned:
		return
	_hungry_in -= delta
	_busy -= delta
	if leader != 0:
		if not _can_lead(leader) or life.world.player_of(leader).global_position.distance_to(_walker.position) > ROPE_BREAKS:
			_let_go()
		else:
			_follow(delta)
	elif _busy <= 0.0 and not _mow(delta):
		_graze(delta)


func _follow(delta: float) -> void:
	var player := life.world.player_of(leader)
	var distance := player.global_position.distance_to(_walker.position)
	if distance > ROPE:
		_walker.go_to(player.global_position)
		_walker.step(delta, minf(1.4 + (distance - ROPE) * 3.0, LEAD_SPEED))
		return
	_walker.stop()
	if _busy > 0.0:
		return
	if life.election.goat_eats_sign(_walker.position):
		_did("eat")
		life.tell(leader, { "a": "note", "t": "Koza zjadła tabliczkę sołtysa. Politycznie jest niezależna." })
	elif _hungry_in <= 0.0:
		_hungry_in = HUNGRY_LED
		_eat_spot(_nearest_can(_walker.position, LED_BITE))
	_butt_in -= delta
	if _butt_in <= 0.0:
		_butt_in = BUTT_SECONDS
		if random_butts and randf() < BUTT_CHANCE:
			butt()


## Prowadzacy dostaje z rogow w tyl portek.
func butt() -> void:
	var player := life.world.player_of(leader)
	if player == null:
		return
	var way := player.global_position - _walker.position
	way.y = 0.0
	_walker.face(player.global_position)
	_did("bleat")
	life.slapstick.run_over(leader, way.normalized() * BUTT_PUSH + Vector3.UP * 1.5, "Koza cię pobodła. Bez powodu, z zasady.")


## Na lace z robota od soltysa kosi sama kepa po kepie. Prawda, gdy ma co robic.
func _mow(delta: float) -> bool:
	var odd := life.odd_jobs
	if odd.active != &"mow" or _walker.position.distance_to(OddJobs.MEADOW) > MEADOW_RANGE:
		return false
	_patch = odd.untouched_patch()
	if _patch < 0:
		return false
	_away = AWAY_SECONDS
	var to := odd.patch_place(_patch)
	if _walker.position.distance_to(to) > 1.3:
		_walker.go_to(to)
		_walker.step(delta, WALK_SPEED)
		if _walker.is_moving():
			return true
	_walker.stop()
	_busy = MOW_SECONDS
	_did("eat")
	odd.goat_mows(_owner, _patch, MOW_QUALITY)
	return true


## Kreci sie w poblizu i zjada puszki, a po chwili wraca do siebie.
func _graze(delta: float) -> void:
	_away -= delta
	if _away <= 0.0:
		_anchor = home()
	if _walker.is_moving():
		_walker.step(delta, WALK_SPEED)
		return
	if _spot >= 0:
		if _walker.position.distance_to(life.spot_nodes[_spot].global_position) < 2.0:
			_eat_spot(_spot)
		_spot = -1
	elif _walker.position.distance_to(_anchor) > GRAZE:
		_walker.go_to(_anchor)
	elif _hungry_in <= 0.0:
		_hungry_in = HUNGRY_FREE
		_spot = _nearest_can(_anchor, GRAZE)
		var angle := randf() * TAU
		_walker.go_to(life.spot_nodes[_spot].global_position if _spot >= 0 else _anchor + Vector3(cos(angle), 0, sin(angle)) * 2.5)


func _nearest_can(point: Vector3, reach: float) -> int:
	var best := -1
	for i in life.spots.size():
		var distance := life.spot_nodes[i].global_position.distance_to(point)
		if life.spots[i] != &"" and distance < reach:
			best = i
			reach = distance
	return best


func _eat_spot(index: int) -> void:
	if index < 0 or not life.take_spot(index):
		return
	_walker.face(life.spot_nodes[index].global_position)
	_busy = EAT_SECONDS
	_did("eat")
	if leader != 0:
		life.tell(leader, { "a": "note", "t": "Koza zjadła puszkę. Kaucji nie odda." })


## Wola to DayCycle po nocy.
func after_night() -> void:
	if not owned:
		return
	_drop_plans()
	_anchor = home()
	if _walker != null:
		_walker.position = home()
	_send(true, 0)
	if random_butts and randf() < NIGHT_BITE_CHANCE:
		raid_stash()


## Ile puszek ubylo ze schowka.
func raid_stash() -> int:
	var eaten := life.den.lose_cans(randi_range(1, NIGHT_BITE))
	if eaten > 0:
		for peer: int in life.zuls:
			life.tell(peer, { "a": "goat_ate", "n": eaten })
	return eaten


func _did(what: String) -> void:
	life.broadcast({ "a": "goat_did", "m": what })


func _send(ours: bool, who: int) -> void:
	life.broadcast({ "a": "goat", "x": ours, "o": who })


func saved() -> Dictionary:
	return { "a": "goat", "x": owned, "o": 0 }


func movers() -> Dictionary:
	return { "goat": [_walker.position, _walker.yaw] } if _walker != null else {}


# --- U wszystkich --------------------------------------------------------------------

func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "goat":
		_goal = pos
		_goal_yaw = yaw


func sync_messages() -> Array[Dictionary]:
	return [{ "a": "goat", "x": owned, "o": leader }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"goat":
			owned = bool(message.x)
			leader = int(message.o)
		"goat_did":
			_act = "Eat" if String(message.m) == "eat" else "Bleat"
			_act_left = EAT_SECONDS if _act == "Eat" else 0.8
			GameSound.play(GameSound.Kind.CAN_CRUSH if _act == "Eat" else GameSound.Kind.BLEAT, self, _model.global_position + Vector3.UP * 0.8)
		"goat_ate":
			life.subtitle.emit("", tr("W nocy koza dobrała się do schowka. Zjedzone puszki: %d") % int(message.n))


func _process(delta: float) -> void:
	var from := _model.global_position
	_model.global_position = from.lerp(_goal, 1.0 - exp(-10.0 * delta)) if from.distance_to(_goal) < 5.0 else _goal
	_model.rotation.y = lerp_angle(_model.rotation.y, _goal_yaw, 1.0 - exp(-9.0 * delta))
	var speed := minf(from.distance_to(_model.global_position) / maxf(delta, 0.001), LEAD_SPEED * 1.5)
	_speed = lerpf(_speed, speed, 1.0 - exp(-8.0 * delta))
	_act_left -= delta
	_bleat_in -= delta
	if _bleat_in <= 0.0:
		_bleat_in = randf_range(18.0, 45.0)
		_act = "Bleat"
		_act_left = 0.8
		GameSound.play(GameSound.Kind.BLEAT, self, _model.global_position + Vector3.UP * 0.8)
	var animation := "Idle"
	if _speed > 0.3:
		animation = "Running_A" if _speed > RUN_FROM else "Walking_A"
	elif _act_left > 0.0:
		animation = _act
	if _player.current_animation != animation:
		_player.play(animation, 0.2)
	_player.speed_scale = clampf(_speed / (RUN_PACE if animation == "Running_A" else WALK_PACE), 0.4, 2.0) if _speed > 0.3 else 1.0
	_show_rope()


func _show_rope() -> void:
	var player := life.world.player_of(leader) if leader != 0 else null
	_rope.visible = player != null
	if player == null:
		return
	var hand := player.get_global_transform_interpolated().origin + Basis(Vector3.UP, player.yaw) * Vector3(0.28, 0.9, -0.2)
	var neck := _model.global_transform * Vector3(0, 0.84, 0.36)
	var way := neck - hand
	if way.length() < 0.05:
		return
	_rope.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1)), hand + way / 2.0)
