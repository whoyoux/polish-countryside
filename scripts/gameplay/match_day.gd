class_name MatchDay
extends LifeModule
## Mecz LZS co drugi dzien po poludniu. Kibice siedza na trybunie, a po ostatnim gwizdku zostawiaja puszki.
## Wynik zalezy tylko od numeru dnia, wiec kazda kopia gry pokazuje ten sam i niczego nie trzeba wysylac.

const B := preload("res://scripts/village/builder.gd")
const East := preload("res://scripts/village/places_east.gd")

const FROM_HOUR := 14.0
const TO_HOUR := 15.5
const PLAYERS := 6

var on := false

var _people: Array[Npc] = []
var _ball: Node3D
var _score: Label3D
var _time := 0.0


func _ready() -> void:
	var board: Node3D = life.in_village("score_board")[0]
	_score = B.sign_text(self, "", Vector3.ZERO, 0.42, Color("ffd84a"))
	_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_score.global_transform = board.global_transform


func is_match_time() -> bool:
	return life.day % 2 == 0 and life.day_cycle.hour() >= FROM_HOUR and life.day_cycle.hour() < TO_HOUR


## Gole Orla i gosci o tej godzinie.
func score_at(hour: float) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = life.day * 7919
	var goals: Array[int] = [0, 0]
	for i in 7:
		# Orzel broni slabiej, niz strzela.
		var team := 0 if rng.randf() < 0.4 else 1
		if rng.randf_range(FROM_HOUR, TO_HOUR) < hour:
			goals[team] += 1
	return goals


func _process(delta: float) -> void:
	_time += delta
	if is_match_time() != on:
		_set_running(is_match_time())
	if life.kickabout.is_on():
		_score.text = life.kickabout.score_text()
	elif life.day % 2 == 1 or life.day_cycle.hour() < FROM_HOUR:
		_score.text = tr("NASTĘPNY MECZ: DZIEŃ %d, 14:00") % (life.day + life.day % 2)
	else:
		var goals := score_at(life.day_cycle.hour())
		_score.text = tr("ORZEŁ %d : %d GOŚCIE") % goals
	if on:
		_play()


func _set_running(running: bool) -> void:
	if running == on:
		return
	on = running
	for npc in _people:
		npc.queue_free()
	_people.clear()
	if _ball != null:
		_ball.queue_free()
		_ball = null
	if not on:
		if life.is_authority() and life.day_cycle.hour() >= TO_HOUR:
			life.fill_event("match")
		return
	life.subtitle.emit("", "Na boisku LZS gra Orzeł. Po meczu trybuna będzie pełna puszek.")
	_ball = B.group(self, "Ball", Vector3.ZERO)
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.material_override = B.material(Color("f2efe6"))
	_ball.add_child(ball)
	for i in PLAYERS:
		var npc := Npc.create(&"footballer" if i % 2 == 0 else &"footballer_guest")
		add_child(npc)
		npc.position = _place_of(i, _time)
		_people.append(npc)
	for node: Node3D in life.in_village("fan_spot"):
		var fan := Npc.create(&"fan")
		add_child(fan)
		fan.global_position = node.global_position
		# Przodem do boiska, czyli na polnoc.
		fan.rotation.y = PI
		_people.append(fan)


## Pilka krazy po boisku, a pilkarze biegaja za nia, kazdy troche obok.
func _ball_at(time: float) -> Vector3:
	var center := East.PITCH.get_center()
	return Vector3(center.x + sin(time * 0.42) * 11.0, 0.16 + absf(sin(time * 2.3)) * 0.8, center.y + sin(time * 0.67) * 6.5)


func _place_of(i: int, time: float) -> Vector3:
	var at := _ball_at(time - 0.5 - i * 0.12)
	return Vector3(at.x, 0, at.z) + Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * (1.2 + i * 0.6)


func _play() -> void:
	_ball.position = _ball_at(_time)
	for i in PLAYERS:
		var at := _place_of(i, _time)
		var to := _ball.position - at
		_people[i].move_to(at, atan2(to.x, to.z))
