extends SceneTree
## Swiatlo we wsi: o kazdej porze cos widac, a wieczorem pala sie latarnie.
## godot --headless --path . --script res://tests/village/test_daylight.gd

var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var village: Node3D = load("res://scenes/village/village.tscn").instantiate()
	root.add_child(village)
	await process_frame
	var day: Node = village.get_node("Daylight")
	var sun := village.get_node("Sun") as DirectionalLight3D
	var last := 0.0
	for step in 57:
		day.hour = 8.0 + step * 0.25
		day._show()
		var light: float = sun.light_energy + day.environment.ambient_light_energy
		_check(light > 0.6, "o %.2f da sie cos zobaczyc (%.2f)" % [day.hour, light])
		_check(step == 0 or absf(light - last) < 0.35, "o %.2f swiatlo nie skacze" % day.hour)
		last = light
	_check(day._lamps.size() >= 7, "latarnie wisza na slupach")
	_check(_lit(day, 12.0, 0.0) == 0, "w poludnie sa zgaszone")
	_check(_lit(day, 21.5, 0.0) == day._lamps.size(), "wieczorem swieca wszystkie")
	_check(_lit(day, 19.6, 0.9) > 0, "w ulewe zapalaja sie wczesniej")
	day.hour = 14.0
	day.gloom = 0.0
	day._show()
	var clear: Color = day.environment.fog_light_color
	day.gloom = 0.85
	day._show()
	_check(day.environment.fog_density > 0.009 and clear != day.environment.fog_light_color, "ulewa zaslania widok")
	print("daylight: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _lit(day: Node, hour: float, gloom: float) -> int:
	day.hour = hour
	day.gloom = gloom
	day._show()
	day._flicker()
	return day._lamps.filter(func(lamp: Dictionary) -> bool: return lamp.on > 0.0).size()


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failures += 1
		print("BLAD  %s" % what)
