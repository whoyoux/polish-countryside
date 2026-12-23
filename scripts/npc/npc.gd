extends Node3D
## Postać ze wsi: wygląd z prostych brył, kolizja i kwestie z npc_data.gd.
## Przodem jest +Z. Należy do grupy "npc".

const Data := preload("res://scripts/npc/npc_data.gd")
const B := preload("res://scripts/village/builder.gd")

const SKIN := Color("d9a98a")

var npc_id: StringName
var display_name: String
## Lezy pobity.
var lying := false

var _next_line := {}
var _body: Node3D
var _time := 0.0
## Dokad postac plynnie dojezdza, gdy chodzi (move_to).
var _goal := Vector3.INF
var _goal_yaw := 0.0


static func create(id: StringName) -> Node3D:
	var npc: Node3D = load("res://scripts/npc/npc.gd").new()
	npc.npc_id = id
	npc.display_name = Data.PEOPLE[id]["name"]
	npc.name = String(id).to_pascal_case()
	npc.add_to_group("npc")
	return npc


func _ready() -> void:
	_time = position.x
	_body = B.group(self, "Body", Vector3.ZERO)
	var look: Dictionary = Data.PEOPLE[npc_id]["look"]
	if look.has("dog"):
		_build_dog(look)
	else:
		_build_person(look)
	_build_name_tag(1.25 if look.has("dog") else 2.2)


func _process(delta: float) -> void:
	_time += delta
	var speed := _follow_goal(delta)
	_body.scale.y = 1.0 + sin(_time * 2.2) * 0.012
	# W ruchu kolysze sie i podskakuje, bo nogi sa sztywne.
	var walking := clampf(speed / 3.0, 0.0, 1.0)
	_body.position.y = absf(sin(_time * 9.0)) * 0.07 * walking + (0.2 if lying else 0.0)
	_body.rotation.z = lerpf(sin(_time * 0.9) * 0.015, sin(_time * 9.0) * 0.07, walking)
	_body.rotation.x = -PI / 2.0 if lying else 0.0


## Nowe polozenie od gospodarza. Dalszy skok to przeniesienie, a nie chod.
func move_to(pos: Vector3, yaw: float) -> void:
	if _goal == Vector3.INF:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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

	# Goniacy nie ma kolizji, zeby nie zablokowal gracza w kacie.
	if npc_id == &"owner":
		return
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.8
	B.collider(self, shape, Vector3(0, 0.9, 0))


func _build_dog(look: Dictionary) -> void:
	var fur: Color = look["top"]
	B.box(_body, Vector3(0.3, 0.32, 0.75), Vector3(0, 0.32, 0), fur, false)
	for x: float in [-0.1, 0.1]:
		for z: float in [-0.28, 0.28]:
			B.box(_body, Vector3(0.09, 0.34, 0.09), Vector3(x, 0, z), fur, false)
		B.box(_body, Vector3(0.07, 0.14, 0.05), Vector3(x, 0.9, 0.42), Color("5b3d20"), false)
		B.box(_body, Vector3(0.04, 0.04, 0.02), Vector3(x * 0.7, 0.77, 0.61), Color("1f1b18"), false)
	B.box(_body, Vector3(0.26, 0.28, 0.28), Vector3(0, 0.62, 0.46), fur, false)
	B.box(_body, Vector3(0.14, 0.12, 0.2), Vector3(0, 0.64, 0.68), Color("5b3d20"), false)
	B.box(_body, Vector3(0.07, 0.3, 0.07), Vector3(0, 0.6, -0.4), fur, false)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.35, 0.9, 1.1)
	B.collider(self, shape, Vector3(0, 0.45, 0.1))


func _build_name_tag(height: float) -> void:
	var tag := Label3D.new()
	tag.text = display_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 48
	tag.pixel_size = 0.0035
	tag.outline_size = 12
	tag.position.y = height
	tag.visibility_range_end = 12.0
	add_child(tag)
