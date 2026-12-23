extends SceneTree
## godot --headless --path . --script res://tests/npc/test_npc.gd

const Npc := preload("res://scripts/npc/npc.gd")
const Data := preload("res://scripts/npc/npc_data.gd")
const Village := preload("res://scripts/village/village.gd")

var _failures := 0


func _initialize() -> void:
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
	print("npc: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
