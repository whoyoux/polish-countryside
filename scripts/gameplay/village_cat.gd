class_name VillageCat
extends LifeModule
## Puszek, kot, ktory chodzi swoja droga: plot, skrzynki pod sklepem, plot. Droga zalezy tylko od zegara,
## wiec wszyscy widza go w tym samym miejscu. Mozna go poglaskac, a pierwszy raz kazdego dnia pomaga to na kaca.
## Wiadomosci: prosba "cat" i "cat" do wszystkich (kto glaszcze).

const MODEL := "res://assets/models/characters/cat.glb"
const SCALE := 0.72
const RELIEF := 12.0
const PURR_SECONDS := 4.5
const WALK := 0.95
const RUN := 3.4
const JUMP_SECONDS := 0.55
## Przy tych predkosciach lapy sie nie slizgaja (rig.pace() w skrypcie modelu).
const WALK_PACE := 0.52 * SCALE
const RUN_PACE := 3.57 * SCALE

## Kolejne kroki petli: ["rest", animacja, sekundy, obrot], ["walk"|"run"|"jump", dokad].
const ROUTE: Array[Array] = [
	["rest", "Idle", 26.0, 3.5], ["walk", Vector3(-17.4, 0.96, 5.0)], ["rest", "Wash", 14.0, 2.9], ["rest", "Idle", 12.0, 2.6],
	["jump", Vector3(-17.2, 0, 3.4)], ["rest", "Idle", 5.0, 2.9], ["run", Vector3(-10.6, 0, -4.6)], ["walk", Vector3(-10.6, 0, -6.6)], ["jump", Vector3(-11.25, 0.62, -7.75)],
	["rest", "Lie_Idle", 46.0, 0.5], ["rest", "Wash", 9.0, 0.3], ["jump", Vector3(-10.4, 0, -6.4)], ["rest", "Idle", 6.0, 0.6],
	["run", Vector3(-12.2, 0, 3.6)], ["jump", Vector3(-12.3, 0.96, 5.0)],
]
const START := Vector3(-12.3, 0.96, 5.0)

var _model: Node3D
var _player: AnimationPlayer
var _steps: Array[Dictionary] = []
var _loop := 0.0
var _purr_left := 0.0
var _purr: AudioStreamPlayer3D
var _meow_in := 20.0
## Kto dzis juz glaskal. Tylko u gospodarza.
var _petted := {}
var _day := 0


func _ready() -> void:
	var at := START
	for step: Array in ROUTE:
		var seconds: float = step[2] if step[0] == "rest" else JUMP_SECONDS if step[0] == "jump" else at.distance_to(step[1]) / (WALK if step[0] == "walk" else RUN)
		_steps.append({ "from": at, "to": at if step[0] == "rest" else step[1], "start": _loop, "seconds": seconds, "step": step })
		_loop += seconds
		if step[0] != "rest":
			at = step[1]
	_model = (load(MODEL) as PackedScene).instantiate()
	_model.scale = Vector3.ONE * SCALE
	add_child(_model)
	_player = _model.get_node("AnimationPlayer")
	for animation: String in _player.get_animation_list():
		_player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	if DisplayServer.get_name() != "headless":
		_purr = GameSound.make_loop("purr_loop", 1.4, 9.0)
		add_child(_purr)


## [animacja, miejsce, obrot, predkosc animacji] o tej sekundzie dnia.
func where(time: float) -> Array:
	var now := fposmod(time, _loop)
	for step in _steps:
		if now >= step.start + step.seconds:
			continue
		var part: float = (now - step.start) / step.seconds
		var what: Array = step.step
		if what[0] == "rest":
			return [what[1], step.to, what[3], 1.0]
		var way: Vector3 = step.to - step.from
		var at: Vector3 = (step.from as Vector3).lerp(step.to, part)
		var turn := atan2(way.x, way.z)
		if what[0] == "jump":
			return ["Running_A", at + Vector3.UP * sin(part * PI) * 0.45, turn, 0.6]
		return ["Walking_A", at, turn, WALK / WALK_PACE] if what[0] == "walk" else ["Running_A", at, turn, RUN / RUN_PACE]
	return ["Idle", START, 0.0, 1.0]


func is_resting() -> bool:
	return where(life.day_cycle.time)[0] in ["Idle", "Wash", "Lie_Idle"]


func _process(delta: float) -> void:
	var now := where(life.day_cycle.time)
	var animation: String = now[0]
	_purr_left -= delta
	if _purr_left > 0.0 and is_resting():
		animation = "Purr"
	if _player.current_animation != animation:
		_player.play(animation, 0.25)
	_player.speed_scale = now[3]
	_model.global_position = _model.global_position.lerp(now[1], 1.0 - exp(-14.0 * delta)) if _model.global_position.distance_to(now[1]) < 4.0 else now[1]
	_model.rotation.y = lerp_angle(_model.rotation.y, now[2], 1.0 - exp(-9.0 * delta))
	if _purr == null:
		return
	_purr.global_position = _model.global_position
	_purr.volume_db = move_toward(_purr.volume_db, -8.0 if _purr_left > 0.0 else (-26.0 if animation == "Lie_Idle" else -60.0), delta * 60.0)
	_meow_in -= delta
	if _meow_in <= 0.0:
		_meow_in = randf_range(24.0, 60.0)
		if animation == "Idle":
			GameSound.play(GameSound.Kind.MEOW, self, _model.global_position + Vector3.UP * 0.5)


# --- Glaskanie ------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	if _purr_left > 0.0 or not is_resting():
		return []
	return [{ "type": "cat", "point": _model.global_position + Vector3.UP * 0.35, "reach": Life.REACH, "size": 0.42 }]


func hint_for(_target: Dictionary) -> String:
	return tr("Pogłaszcz Puszka")


func use_target(_target: Dictionary) -> void:
	life.request({ "a": "cat" })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "cat":
		return false
	if not zul.can_act() or not is_resting() or player.global_position.distance_to(where(life.day_cycle.time)[1]) > Life.HOST_REACH:
		return true
	if _day != life.day:
		_day = life.day
		_petted.clear()
	if not _petted.has(peer):
		_petted[peer] = true
		if zul.hangover > 0.0:
			zul.hangover = maxf(zul.hangover - RELIEF, 0.0)
			life.send_zul(peer)
			life.tell(peer, { "a": "note", "t": "Puszek mruczy. Głowa boli jakby mniej." })
	life.broadcast({ "a": "cat", "o": peer })
	return true


func apply(message: Dictionary) -> void:
	if String(message.a) != "cat":
		return
	_purr_left = PURR_SECONDS
	GameSound.play(GameSound.Kind.MEOW, self, _model.global_position + Vector3.UP * 0.5, -4.0, 1.15)
	Effects.burst(Effects.Kind.HEARTS, self, _model.global_position + Vector3.UP * 0.75)
	if int(message.o) == Net.local_id() and life.world.local_player().hands != null:
		life.world.local_player().hands.grab()
