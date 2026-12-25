class_name Slapstick
extends LifeModule
## Wyglupy: kopniak i wywrotka. Kopnac mozna gracza, przedmiot, kure i puszki na ziemi, a pijany w sprincie
## czasem sam sie przewraca. O trafieniu i o tym, kto lezy, decyduje gospodarz, a kazdy pokazuje to samo,
## bo dostaje te same liczby (RagdollPose).
## Wiadomosci: prosba "kick" (obrot "y", pochylenie "x"), a do wszystkich "kick" (kto kopie), "kicked" (kto oberwal
## i nie upadl), "hurl" (kogo potracil PKS), "fall" (kto lezy i co mu wypadlo) i "kick_can" (puszka leci na inne miejsce).

const Village := preload("res://scripts/village/village.gd")

const REACH := 2.0
## Kopie przed siebie: cel musi byc w tym stozku (cosinus polowy kata).
const CONE := 0.5
## Tyle po wcisnieciu klawisza noga dolatuje do celu.
const CONTACT_SECONDS := 0.2
const COOLDOWN := 0.9
const PUSH := 12.0
const MAX_CANS := 3
## Kopnieta puszka szuka wolnego miejsca w takiej odleglosci.
const CAN_NEAR := 2.0
const CAN_FAR := 14.0
const CAN_SECONDS := 0.9

## Od tylu promili nogi placza sie w sprincie i ile razy na sekunde grozi to upadkiem na poczatku i na koncu skali.
const TRIP_FROM := 1.5
const TRIP_FULL := 3.8
const TRIP_CHANCE := Vector2(0.06, 0.6)
## Kopniety trzezwy zwykle tylko sie zatacza.
const KICK_FALL := Vector2(0.25, 0.95)
## Pijany, ktory kopnie powietrze, sam laduje na ziemi.
const MISS_FALL := 0.5
## Po wstaniu przez chwile nie da sie znow kogos przewrocic, zeby nikt nie lezal bez konca.
const SAFE_SECONDS := 2.5

const TRIP_NOTES: Array[String] = [
	"Chodnik wstał i cię uderzył.",
	"Lewa noga nie uprzedziła prawej.",
	"Grawitacja: jeden, ty: zero.",
	"Potykasz się o własny cień.",
]

## Testy innych rzeczy nie moga sie przypadkiem przewracac.
static var random_trips := true

var _kicks: Array[Dictionary] = []
var _next_kick := {}
var _down_until := {}
var _my_next_kick := 0.0
var _ball_made := false


static func trip_chance(promile: float) -> float:
	if promile < TRIP_FROM:
		return 0.0
	return lerpf(TRIP_CHANCE.x, TRIP_CHANCE.y, clampf((promile - TRIP_FROM) / (TRIP_FULL - TRIP_FROM), 0.0, 1.0))


## Lezacy nie bierze udzialu w niczym innym, a to pytanie zadaje sobie cala reszta gry.
func is_busy(peer: int) -> bool:
	var player := life.world.player_of(peer)
	return is_down(peer) or (player != null and player.is_fallen())


## U gospodarza: czy gracz wlasnie lezy po wywrotce.
func is_down(peer: int) -> bool:
	return GameClock.now() < float(_down_until.get(peer, 0.0))


# --- Lokalny gracz -------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	var player := life.world.local_player()
	var zul := life.local_zul()
	if player == null or zul == null or not player.has_control() or not Input.is_action_just_pressed("kick"):
		return
	if GameClock.now() < _my_next_kick or not zul.can_act() or life.is_busy(player.peer_id):
		return
	_my_next_kick = GameClock.now() + COOLDOWN
	player.kick()
	life.request({ "a": "kick", "y": player.yaw, "x": player.pitch })


# --- Gospodarz ------------------------------------------------------------------------

func handle(peer: int, _player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "kick":
		return false
	# Zapas, bo prosby z sieci nie przychodza rowno.
	if zul.can_act() and not life.is_busy(peer) and GameClock.now() >= float(_next_kick.get(peer, 0.0)) - 0.2:
		_next_kick[peer] = GameClock.now() + COOLDOWN
		_kicks.append({ "o": peer, "y": float(message.get("y", 0.0)), "x": clampf(float(message.get("x", 0.0)), -1.5, 1.5), "t": GameClock.now() + CONTACT_SECONDS })
		life.broadcast({ "a": "kick", "o": peer })
	return true


func host_tick(delta: float) -> void:
	if not _ball_made:
		_ball_made = true
		life.world.items.host_spawn("ball", Transform3D(Basis.IDENTITY, Village.BALL))
	while not _kicks.is_empty() and GameClock.now() >= float(_kicks[0].t):
		_land(_kicks.pop_front())
	for player: Player in life.world.players():
		_maybe_trip(player, delta)


func _maybe_trip(player: Player, delta: float) -> void:
	var zul := life.zul_of(player.peer_id)
	if not random_trips or zul == null or player.ground_speed() < Player.SPEED * maxf(zul.speed_multiplier(), 0.4) * 1.15:
		return
	if randf() < trip_chance(zul.promile) * delta:
		trip(player.peer_id)


## Gracz przewraca sie sam. Falsz, gdy akurat nie moze.
func trip(peer: int) -> bool:
	var player := life.world.player_of(peer)
	if player == null or not _can_fall(peer):
		return false
	var forward := -Basis(Vector3.UP, player.yaw).z
	_knock_down(peer, forward * maxf(player.ground_speed(), 2.5), false)
	life.tell(peer, { "a": "note", "t": TRIP_NOTES.pick_random() })
	return true


## Nie przewroci sie ten, kto juz lezy, siedzi w izbie, jedzie w wozku albo przy czyms stoi (kosci, pojedynek, mandat).
func _can_fall(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and zul.can_act() and not life.haul.rides.has(peer) and not life.is_busy(peer) \
		and GameClock.now() >= float(_down_until.get(peer, -INF)) + SAFE_SECONDS


func _knock_down(peer: int, push: Vector3, kicked: bool, loses := true) -> void:
	var player := life.world.player_of(peer)
	var at := player.global_position
	_down_until[peer] = GameClock.now() + Player.FALL_SECONDS
	var message := { "a": "fall", "o": peer, "d": push, "y": player.yaw, "n": randi(), "k": kicked, "i": -1 }
	# Gubi najwyzej jedna puszke. Lezy potem niedaleko, wiec mozna po nia wrocic.
	for kind: StringName in life.zul_of(peer).remove_empties(1 if loses else 0):
		message.i = _free_spot(at, push.normalized(), 0.0, -1.0)
		message.e = kind
	var rider := life.haul.rider_of(peer)
	if rider != 0:
		life.haul.tip_out(rider)
	if life.quests.hen_holder == peer:
		life.quests.lose_hen()
	life.zul_of(peer).note_deed("ditch")
	life.send_zul(peer)
	life.broadcast(message)


## Potracenie: leci daleko, ale nic nie gubi. Falsz, gdy tego gracza nic nie rusza.
func run_over(peer: int, push: Vector3, note := "Potrącił cię PKS. Kierowca mówi, że ma rozkład.") -> bool:
	if not _can_fall(peer):
		return false
	throw(peer, push)
	life.tell(peer, { "a": "note", "t": note })
	return true


## Leci jak worek kartofli, na przyklad z PKS-u za jazde bez biletu.
func throw(peer: int, push: Vector3) -> void:
	_knock_down(peer, push * 0.5, true, false)
	life.broadcast({ "a": "hurl", "o": peer, "d": push })


func _land(kick: Dictionary) -> void:
	var kicker := life.world.player_of(int(kick.o))
	if kicker == null or is_down(int(kick.o)):
		return
	var from := kicker.global_position
	var way := -Basis(Vector3.UP, float(kick.y)).z
	var hit := false
	for player: Player in life.world.players():
		if player != kicker and _reaches(kicker, way, player.global_position):
			if _kick_player(player, way):
				life.zul_of(kicker.peer_id).note_deed("kicks")
				hit = true
	for item in life.world.items.loose_near(from, REACH + 0.4):
		if _reaches(kicker, way, item.global_position):
			life.world.items.host_push(item, (way * 11.0 + Vector3.UP * (3.2 + 8.0 * maxf(sin(float(kick.x)), 0.0))) * clampf(0.6 / item.mass, 0.4, 1.15))
			life.kickabout.touched(item, kicker.peer_id)
			hit = true
	if _reaches(kicker, way, life.quests.hen.spot) and life.quests.kick_hen(way):
		hit = true
	hit = _kick_cans(kicker, way) or hit
	if hit:
		return
	var zul := life.zul_of(kicker.peer_id)
	if random_trips and zul != null and randf() < zul.sway() * MISS_FALL and _can_fall(kicker.peer_id):
		_knock_down(kicker.peer_id, way * 2.0, true)
		life.tell(kicker.peer_id, { "a": "note", "t": "Kopiesz powietrze. Powietrze oddaje." })


func _reaches(kicker: Player, way: Vector3, point: Vector3) -> bool:
	var to := point - kicker.global_position
	if absf(to.y) > 1.3:
		return false
	to.y = 0.0
	# Tuz przy nodze kierunek juz nic nie znaczy.
	if to.length() > REACH or (to.length() > 0.5 and to.normalized().dot(way) < CONE):
		return false
	var ray := PhysicsRayQueryParameters3D.create(kicker.global_position + Vector3.UP * 0.6, Vector3(point.x, kicker.global_position.y + 0.6, point.z), Item.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _kick_player(player: Player, way: Vector3) -> bool:
	var peer := player.peer_id
	var zul := life.zul_of(peer)
	# W izbie, w wozku i przy stole nikt nikogo nie kopie. Lezacego tylko troche przesunie.
	if zul == null or zul.is_jailed() or life.haul.rides.has(peer) or (life.is_busy(peer) and not is_down(peer)):
		return false
	var push := way * PUSH
	if _can_fall(peer) and randf() < lerpf(KICK_FALL.x, KICK_FALL.y, zul.sway()):
		_knock_down(peer, push * 0.4, true)
	life.broadcast({ "a": "kicked", "o": peer, "d": push })
	return true


func _kick_cans(kicker: Player, way: Vector3) -> bool:
	var close: Array[int] = []
	for i in life.spots.size():
		if life.spots[i] != &"" and _reaches(kicker, way, life.spot_nodes[i].global_position):
			close.append(i)
	for i in close.slice(0, MAX_CANS):
		var goal := _free_spot(life.spot_nodes[i].global_position, way, CAN_NEAR, 0.6)
		life.broadcast({ "a": "kick_can", "i": i, "j": goal if goal >= 0 else i })
	return not close.is_empty()


## Wolne miejsce na puszke mniej wiecej w te strone, najlepiej niezbyt daleko. -1, gdy nie ma.
func _free_spot(from: Vector3, way: Vector3, near: float, aim: float) -> int:
	var best := -1
	var best_score := -INF
	for i in life.spots.size():
		var node := life.spot_nodes[i]
		var to := node.global_position - from
		var distance := to.length()
		if life.spots[i] != &"" or node.has_meta("event") or distance < near or distance > CAN_FAR or to.normalized().dot(way) < aim:
			continue
		var score := to.normalized().dot(way) - distance / CAN_FAR
		if score <= best_score:
			continue
		# Przez sciane nie przeleci.
		var ray := PhysicsRayQueryParameters3D.create(from + Vector3.UP, node.global_position + Vector3.UP, Item.LAYER_WORLD)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			best = i
			best_score = score
	return best


# --- U wszystkich -----------------------------------------------------------------------

func apply(message: Dictionary) -> void:
	match String(message.a):
		"kick":
			if int(message.o) != Net.local_id() and life.world.player_of(int(message.o)) != null:
				life.world.player_of(int(message.o)).kick()
		"kicked":
			if life.world.player_of(int(message.o)) != null:
				life.world.player_of(int(message.o)).take_hit(message.d)
		"hurl":
			if life.world.player_of(int(message.o)) != null:
				life.world.player_of(int(message.o)).hurl(message.d)
		"fall":
			var player := life.world.player_of(int(message.o))
			if player != null:
				player.fall(message.d, float(message.y), int(message.n), bool(message.k))
			if int(message.i) >= 0:
				life.set_spot(int(message.i), message.e)
				var from := (player.global_position if player != null else life.spot_nodes[int(message.i)].global_position) + Vector3.UP * 0.9
				_fly(int(message.i), from)
		"kick_can":
			var from := life.spot_nodes[int(message.i)].global_position
			life.move_spot(int(message.i), int(message.j))
			_fly(int(message.j), from)


## Puszka leci lukiem na swoje miejsce, dwa razy sie odbija i turla. Zebrac mozna ja od razu.
func _fly(index: int, from: Vector3) -> void:
	var model := life.model_at(index)
	if model == null:
		return
	var goal := life.spot_nodes[index].global_position
	var turn := model.rotation
	var height := clampf(from.distance_to(goal) * 0.22, 0.7, 2.2)
	var tween := model.create_tween()
	tween.tween_method(func(t: float) -> void:
		var hop := 0.0
		if t < 0.6:
			hop = sin(t / 0.6 * PI) * height
		elif t < 0.85:
			hop = sin((t - 0.6) / 0.25 * PI) * height * 0.25
		model.global_position = from.lerp(goal, t) + Vector3.UP * hop
		model.rotation = turn + Vector3(11.0, 2.0, 7.0) * (1.0 - t) * (1.0 - t), 0.0, 1.0, CAN_SECONDS)
