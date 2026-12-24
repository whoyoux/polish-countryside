extends Node3D
## Postać ze wsi: wygląd, kolizja i kwestie z npc_data.gd. Przodem jest +Z. Należy do grupy "npc".
## Wyglądem jest model assets/models/characters/<id>.glb, a dopóki go nie ma, proste bryły.

const Data := preload("res://scripts/npc/npc_data.gd")
const B := preload("res://scripts/village/builder.gd")

const SKIN := Color("d9a98a")
## Od tej prędkości (m/s) postać biegnie, a nie idzie.
const RUN_FROM := 4.0
## Przy tych prędkościach stopy z animacji nie ślizgają się po ziemi: [chód, bieg]. Pies liczy je z rig.pace().
const PACES := {&"dog": [1.9, 4.05]}
const PERSON_PACES: Array = [1.3, 3.4]
## Rozmówca, który odejdzie dalej, kończy rozmowę.
const LISTEN_DISTANCE := 4.5
const WAVE_SECONDS := 2.4

var npc_id: StringName
var display_name: String
## Lezy pobity.
var lying := false
## Animacja, gdy postać stoi, na przykład drzemka psa.
var idle := &"Idle"

var _next_line := {}
var _body: Node3D
## Odtwarzacz modelu albo null, gdy postać jest z brył.
var _animation: AnimationPlayer
## Jednorazowa animacja (act) i ile sekund jeszcze trwa.
var _act := &""
var _act_left := 0.0
var _time := 0.0
var _speed := 0.0
## Na kogo postać teraz patrzy.
var _listener: Node3D
## Dokad postac plynnie dojezdza, gdy chodzi (move_to).
var _goal := Vector3.INF
## Machanie i taniec, nakładane na zwykłe animacje. Null, gdy postać jest z brył albo to zwierzę.
var _gestures: GesturePose
var _wave_left := 0.0
## Od 1 do 0 po kazdej sylabie: postac lekko podskakuje, gdy mowi.
var _syllable := 0.0
var _dance_with: Node3D
var _goal_yaw := 0.0


static func create(id: StringName) -> Node3D:
	var npc: Node3D = load("res://scripts/npc/npc.gd").new()
	npc.npc_id = id
	npc.display_name = Data.PEOPLE[id]["name"]
	npc.name = String(id).to_pascal_case()
	npc.add_to_group("npc")
	return npc


func _ready() -> void:
	# Rusza się w _process, a nie w krokach fizyki.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_time = position.x
	_body = B.group(self, "Body", Vector3.ZERO)
	var look: Dictionary = Data.PEOPLE[npc_id]["look"]
	var is_dog := look.has("dog")
	if CharacterModel.exists(look.get("model", npc_id)):
		_add_model()
	else:
		_build_person(look)
	_build_collider(is_dog)
	_build_name_tag(1.35 if is_dog else 2.0 if _animation != null else 2.2)


func _process(delta: float) -> void:
	_time += delta
	# Nowe położenia przychodzą co 0,1 s, więc surowa prędkość skacze i myliłaby chód z biegiem.
	_speed = lerpf(_speed, _follow_goal(delta), 1.0 - exp(-8.0 * delta))
	_face_listener(delta)
	_act_left -= delta
	_gesture(delta)
	if _syllable > 0.0:
		_syllable = maxf(_syllable - delta * 9.0, 0.0)
		_body.scale = Vector3(1.0 - 0.012 * _syllable, 1.0 + 0.03 * _syllable, 1.0 - 0.012 * _syllable)
	if _animation != null:
		_animate()
	else:
		_sway()


## Postać odwraca się do rozmówcy i patrzy na niego, dopóki ten nie odejdzie albo ona sama nie ruszy.
func talk_to(who: Node3D) -> void:
	_listener = who


## Przez tyle sekund postać robi coś innego niż zwykle. W ruchu tego nie widać, bo nogi muszą iść.
func act(animation: StringName, seconds: float) -> void:
	_act = animation
	_act_left = seconds


## Odmachuje przez chwilę, także w marszu.
func wave() -> void:
	_wave_left = WAVE_SECONDS


## Jedna sylaba bełkotu (Babble). Mocniejsza przy krzyku.
func bob(strength := 1.0) -> void:
	_syllable = strength


## Tańczy z tym graczem, w rytm radia, dopóki nie dostanie null.
func dance_with(who: Node3D, beat := Callable(), style := 0) -> void:
	_dance_with = who
	if _gestures != null and who != null:
		_gestures.beat = beat
		_gestures.style = style


func _gesture(delta: float) -> void:
	_wave_left -= delta
	if _gestures == null:
		return
	var wanted := &""
	if _wave_left > 0.0:
		wanted = &"wave"
	elif is_instance_valid(_dance_with) and _speed < 0.3 and not lying:
		wanted = &"dance"
	if wanted == &"":
		_gestures.stop()
	elif not _gestures.is_shown(wanted):
		_gestures.start(wanted)


## Czy stoi i nic nie robi.
func is_idle() -> bool:
	return _speed < 0.3 and not is_acting() and not is_instance_valid(_listener)


func is_acting() -> bool:
	return _act_left > 0.0


func _face_listener(delta: float) -> void:
	var turn := 0.0
	if is_instance_valid(_dance_with) and _speed < 0.5:
		var partner := _dance_with.global_position - global_position
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(partner.x, partner.z) - global_rotation.y, 1.0 - exp(-8.0 * delta))
		return
	if is_instance_valid(_listener):
		var to := _listener.global_position - global_position
		if lying or _speed > 0.5 or to.length() > LISTEN_DISTANCE:
			_listener = null
		else:
			turn = atan2(to.x, to.z) - global_rotation.y
	# Obraca się sam wygląd. Kolizja i miejsce, z którego postać rusza dalej, zostają.
	_body.rotation.y = lerp_angle(_body.rotation.y, turn, 1.0 - exp(-8.0 * delta))


func _animate() -> void:
	var paces: Array = PACES.get(npc_id, PERSON_PACES)
	var wanted := &"Idle" if is_instance_valid(_listener) else idle
	var pace := 1.0
	if lying:
		wanted = &"Lie_Idle"
	elif _speed > RUN_FROM:
		wanted = &"Running_A"
		pace = clampf(_speed / float(paces[1]), 0.8, 1.8)
	elif _speed > 0.3:
		wanted = &"Walking_A"
		pace = clampf(_speed / float(paces[0]), 0.8, 2.0)
	elif is_acting():
		wanted = _act
	_animation.speed_scale = pace
	if _animation.current_animation != wanted and _animation.has_animation(wanted):
		# Kładzenie się i wstawanie trwa dłużej niż zmiana kroku.
		_animation.play(wanted, 0.45 if &"Lie_Idle" in [StringName(_animation.current_animation), wanted] and _speed < 0.3 else 0.2)


## Ruch postaci z brył.
func _sway() -> void:
	_body.scale.y = 1.0 + sin(_time * 2.2) * 0.012
	# W ruchu kolysze sie i podskakuje, bo nogi sa sztywne.
	var walking := clampf(_speed / 3.0, 0.0, 1.0)
	_body.position.y = absf(sin(_time * 9.0)) * 0.07 * walking + (0.2 if lying else 0.0)
	_body.rotation.z = lerpf(sin(_time * 0.9) * 0.015, sin(_time * 9.0) * 0.07, walking)
	_body.rotation.x = -PI / 2.0 if lying else 0.0


## Nowe polozenie od gospodarza. Dalszy skok to przeniesienie, a nie chod.
func move_to(pos: Vector3, yaw: float) -> void:
	if position.distance_to(pos) > 6.0:
		position = pos
	_goal = pos
	_goal_yaw = yaw


## Zwraca predkosc w metrach na sekunde.
func _follow_goal(delta: float) -> float:
	if _goal == Vector3.INF or delta <= 0.0:
		return 0.0
	var before := position
	var weight := 1.0 - exp(-10.0 * delta)
	position = position.lerp(_goal, weight)
	rotation.y = lerp_angle(rotation.y, _goal_yaw, weight)
	return position.distance_to(before) / delta


## Kolizje tej postaci, do pominiecia przy szukaniu drogi.
func body_rids() -> Array[RID]:
	var rids: Array[RID] = []
	for body: Node in find_children("*", "StaticBody3D", true, false):
		rids.append((body as StaticBody3D).get_rid())
	return rids


func has_topic(topic: String) -> bool:
	return Data.PEOPLE[npc_id]["lines"].has(topic)


## Kolejna kwestia na dany temat, w kółko.
func say(topic := "greet") -> String:
	var lines: Array = Data.PEOPLE[npc_id]["lines"].get(topic, [])
	if lines.is_empty():
		return ""
	var index: int = _next_line.get(topic, 0)
	_next_line[topic] = (index + 1) % lines.size()
	return lines[index]


func _add_model() -> void:
	var model := CharacterModel.make(Data.PEOPLE[npc_id]["look"].get("model", npc_id))
	model.scale = Vector3.ONE * CharacterModel.SCALE
	_body.add_child(model)
	_animation = model.get_node("AnimationPlayer") as AnimationPlayer
	_gestures = GesturePose.attach(model)
	_animate()
	# Każdy zaczyna w innym miejscu, żeby cała wieś nie oddychała równo.
	_animation.seek(randf() * _animation.current_animation_length)


func _build_person(look: Dictionary) -> void:
	var top: Color = look["top"]
	var legs: Color = look["legs"]
	var hair: Color = look["hair"]
	if look.has("robe"):
		B.box(_body, Vector3(0.56, 0.95, 0.4), Vector3.ZERO, legs, false)
		B.box(_body, Vector3(0.14, 0.06, 0.02), Vector3(0, 1.4, 0.15), Color.WHITE, false)
	else:
		for x: float in [-0.12, 0.12]:
			B.box(_body, Vector3(0.18, 0.8, 0.22), Vector3(x, 0, 0), legs, false)
			B.box(_body, Vector3(0.19, 0.1, 0.32), Vector3(x, 0, 0.04), Color("2a2420"), false)
	B.box(_body, Vector3(0.5, 0.65, 0.28), Vector3(0, 0.8, 0), top, false)
	for x: float in [-0.32, 0.32]:
		B.box(_body, Vector3(0.14, 0.55, 0.18), Vector3(x, 0.88, 0), top, false)
		B.box(_body, Vector3(0.12, 0.12, 0.14), Vector3(x, 0.77, 0), SKIN, false)
	B.box(_body, Vector3(0.3, 0.32, 0.3), Vector3(0, 1.48, 0), SKIN, false)
	B.box(_body, Vector3(0.34, 0.1, 0.34), Vector3(0, 1.76, -0.01), hair, false)
	B.box(_body, Vector3(0.34, 0.26, 0.08), Vector3(0, 1.55, -0.15), hair, false)
	B.box(_body, Vector3(0.07, 0.08, 0.07), Vector3(0, 1.58, 0.17), Color("c9826a"), false)
	for x: float in [-0.08, 0.08]:
		B.box(_body, Vector3(0.05, 0.05, 0.02), Vector3(x, 1.66, 0.15), Color("1f1b18"), false)

	if look.has("hat"):
		B.box(_body, Vector3(0.36, 0.14, 0.36), Vector3(0, 1.8, 0), look["hat"], false)
		B.box(_body, Vector3(0.34, 0.03, 0.16), Vector3(0, 1.8, 0.24), look["hat"], false)
	if look.has("bun"):
		B.box(_body, Vector3(0.18, 0.16, 0.18), Vector3(0, 1.84, -0.08), hair, false)
	if look.has("scarf"):
		for x: float in [-0.17, 0.17]:
			B.box(_body, Vector3(0.05, 0.36, 0.3), Vector3(x, 1.44, 0), hair, false)
	if look.has("beard"):
		B.box(_body, Vector3(0.3, 0.16, 0.08), Vector3(0, 1.42, 0.15), hair, false)
	if look.has("mustache"):
		B.box(_body, Vector3(0.2, 0.05, 0.05), Vector3(0, 1.54, 0.17), hair, false)
	if look.has("apron"):
		B.box(_body, Vector3(0.4, 0.8, 0.02), Vector3(0, 0.5, 0.15), look["apron"], false)
	if look.has("bag"):
		B.box(_body, Vector3(0.12, 0.38, 0.3), Vector3(0.34, 0.38, 0.02), Color("d8dbe0"), false)


func _build_collider(is_dog: bool) -> void:
	# Goniacy nie ma kolizji, zeby nie zablokowal gracza w kacie.
	if Data.PEOPLE[npc_id].has("roaming"):
		return
	if is_dog:
		var box := BoxShape3D.new()
		box.size = Vector3(0.35, 0.9, 1.1)
		B.collider(self, box, Vector3(0, 0.45, 0.1))
		return
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	B.collider(self, capsule, Vector3(0, 0.9, 0))


func _build_name_tag(height: float) -> void:
	var tag := Label3D.new()
	tag.text = display_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font = preload("res://assets/fonts/name_tag.tres")
	tag.font_size = 48
	tag.pixel_size = 0.0035
	tag.outline_size = 12
	tag.position.y = height
	tag.visibility_range_end = 12.0
	add_child(tag)
