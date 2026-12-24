extends SceneTree
## godot --headless --path . --script res://tests/npc/test_npc.gd

const Npc := preload("res://scripts/npc/npc.gd")
const Data := preload("res://scripts/npc/npc_data.gd")
const Village := preload("res://scripts/village/village.gd")
const FRAME := 1.0 / 60.0

var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var placed: Array = Village.PEOPLE.map(func(data: Array) -> StringName: return data[0])
	for id: StringName in Data.PEOPLE:
		var expected := 0 if Data.PEOPLE[id].has("roaming") else 1
		_check(placed.count(id) == expected, "%s stands in the village once" % id)
		var npc := Npc.create(id)
		root.add_child(npc)
		_check(npc.display_name != "" and npc.has_topic("greet"), "%s has a name and a greeting" % id)
		for topic: String in Data.PEOPLE[id]["lines"]:
			var lines: Array = Data.PEOPLE[id]["lines"][topic]
			_check(not lines.is_empty(), "%s: %s has lines" % [id, topic])
			for line: String in lines:
				_check(line != "" and npc.say(topic) == line, "%s: %s goes in order" % [id, topic])
			_check(npc.say(topic) == lines[0], "%s: %s starts over" % [id, topic])
		_check(npc.say("nope") == "", "unknown topic is silent")
		_check_body(npc)
		npc.free()
	_check_moves()
	_check_talk()
	print("npc: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## Postać z plikiem modelu jest modelem, a reszta zostaje bryłami. Kolizja jest w obu razach taka sama.
func _check_body(npc: Npc) -> void:
	var id := npc.npc_id
	var has_model := ResourceLoader.exists("res://assets/models/characters/%s.glb" % Data.PEOPLE[id]["look"].get("model", id))
	_check((npc._animation != null) == has_model, "%s uses the model if there is one" % id)
	var top := 0.0
	for node: Node in npc.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		top = maxf(top, (mesh.global_transform * mesh.get_aabb()).end.y)
	var tag := npc.find_children("*", "Label3D", true, false)[0] as Label3D
	_check(tag.text == npc.display_name and tag.global_position.y > top + 0.1, "%s has a name above the head (%.2f, head %.2f)" % [id, tag.global_position.y, top])
	var bodies := npc.find_children("*", "StaticBody3D", true, false)
	_check(bodies.size() == (0 if Data.PEOPLE[id].has("roaming") else 1), "%s has the right number of colliders" % id)
	if bodies.is_empty():
		return
	var shape := (bodies[0].get_child(0) as CollisionShape3D).shape
	if id == &"dog":
		_check((shape as BoxShape3D).size.is_equal_approx(Vector3(0.35, 0.9, 1.1)), "the dog keeps its collider")
	else:
		var capsule := shape as CapsuleShape3D
		_check(is_equal_approx(capsule.radius, 0.3) and is_equal_approx(capsule.height, 1.8), "%s keeps the collider" % id)


func _spawn(id: StringName) -> Npc:
	var npc := Npc.create(id)
	root.add_child(npc)
	return npc


## Położenia przychodzą co 0,1 s jak od gospodarza, a animacja mimo to się nie przełącza w kółko.
func _check_moves() -> void:
	# Wczytane dopiero tutaj, bo przy starcie programu nie ma jeszcze autoloadów, z których korzystają.
	load("res://scripts/world/world.gd")
	var rival: GDScript = load("res://scripts/gameplay/rival.gd")
	var scrap: GDScript = load("res://scripts/gameplay/scrap.gd")
	var cases := [[rival.TIRED_SPEED, "Walking_A"], [rival.WALK_SPEED, "Walking_A"], [scrap.OWNER_SPEED, "Running_A"], [rival.FLEE_SPEED, "Running_A"], [0.0, "Idle"]]
	var npc := _spawn(&"magda")
	_check_speeds(npc, cases)
	npc.lying = true
	npc._process(FRAME)
	_check(npc._animation.current_animation == "Lie_Idle", "a beaten person lies down")
	npc.free()
	_check_dog()


func _check_dog() -> void:
	var guard: GDScript = load("res://scripts/gameplay/guard_dog.gd")
	var dog := _spawn(&"dog")
	_check_speeds(dog, [[guard.RETURN_SPEED, "Walking_A"], [guard.SPEED, "Running_A"], [0.0, "Idle"]])
	dog.act(&"Bark", 0.5)
	dog._process(FRAME)
	_check(dog._animation.current_animation == "Bark" and not dog.is_idle(), "the dog barks")
	dog.idle = &"Lie_Idle"
	_wait(dog)
	_check(dog._animation.current_animation == "Lie_Idle" and dog.is_idle(), "after barking the dog goes to sleep")
	dog.free()


func _check_speeds(npc: Npc, cases: Array) -> void:
	var at := Vector3.ZERO
	for case: Array in cases:
		var seen := {}
		for frame in 180:
			if frame % 6 == 0:
				at.z += float(case[0]) * 0.1
				npc.move_to(at, 0.0)
			npc._process(FRAME)
			if frame >= 60:
				seen[String(npc._animation.current_animation)] = true
		_check(seen.keys() == [case[1]], "%s at %.1f m/s: the animation is %s, got %s" % [npc.npc_id, case[0], case[1], seen.keys()])


func _check_talk() -> void:
	var npc := _spawn(&"magda")
	npc.rotation_degrees.y = 160.0
	var player := Node3D.new()
	root.add_child(player)
	for at: Vector3 in [Vector3(2, 0, 0), Vector3(-1, 0, -2), Vector3(-2, 0, 1)]:
		player.position = at
		npc.talk_to(player)
		_wait(npc)
		_check(npc._body.global_basis.z.normalized().dot(at.normalized()) > 0.99, "looks at the player standing at %s" % at)
	player.position = Vector3(20, 0, 0)
	_wait(npc)
	_check(absf(npc._body.rotation.y) < 0.02, "looks forward again when the player goes away")
	player.position = Vector3(2, 0, 0)
	npc.talk_to(player)
	player.free()
	_wait(npc)
	_check(absf(npc._body.rotation.y) < 0.02, "looks forward again when the player leaves the game")
	npc.free()


func _wait(npc: Npc) -> void:
	for frame in 90:
		npc._process(FRAME)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
