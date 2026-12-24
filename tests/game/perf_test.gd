extends "res://tests/game/test_base.gd"
## Pomiar szybkosci, a nie test: check.sh go nie uruchamia. W jednym uruchomieniu gry staje w kilku miejscach
## i na zmiane wlacza i wylacza kolejne rzeczy, bo miedzy uruchomieniami wyniki za bardzo sie roznia.
## Uzycie: godot --path . --audio-driver Dummy --resolution 1920x1080 -- --no-steam --test=perf --hour=21 [--perf=clouds,shadows]

const PLACES := {
	"start": [Vector3(0, 0.05, 2), 60.0], "ulica": [Vector3(-50, 0.05, 0), -90.0], "sklep": [Vector3(-6, 0.05, 4), 25.0], "kosciol": [Vector3(3, 0.05, -28), 0.0], "pole": [Vector3(-40, 0.05, 25), -45.0],
}
const FRAMES := 60
const ROUNDS := 5


func _ready() -> void:
	label = "pomiar"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main.menu.host_ip(int(main.args.get("port", "26700")))
	await until(func(): return Net.can_start(), 5.0)
	Net.start_game()
	await until(func(): return main.world != null and main.world.local_player() != null, 5.0)
	var life: Life = main.world.life
	life.day_cycle.time = Train.seconds_at(float(main.args.get("hour", "12.5")))
	await wait(3.0)
	var parts := _parts(life)
	var chosen: PackedStringArray = String(main.args.get("perf", ",".join(parts.keys()))).split(",")
	for place: String in PLACES:
		var player: Player = main.world.local_player()
		player.global_position = PLACES[place][0]
		player.yaw = deg_to_rad(PLACES[place][1])
		player.pitch = 0.0
		await wait(0.8)
		var all := await _measure()
		print("%-8s %5.2f ms (%3.0f kl/s), rysowan %d, trojkatow %dk, wezlow %d" % [place, all, 1000.0 / all, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, get_tree().get_node_count()])
		for part in chosen:
			var with := 0.0
			var without := 0.0
			var calls := 0
			for i in ROUNDS:
				with += await _measure()
				calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				_switch(parts[part], false)
				without += await _measure()
				calls -= RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				_switch(parts[part], true)
			print("   %-10s kosztuje %+5.2f ms, rysowan %+d" % [part, (with - without) / ROUNDS, calls / ROUNDS])
	get_tree().quit()


func _parts(life: Life) -> Dictionary:
	var village: Node = life.village
	return {
		"tlo": [life.wildlife, life.cat, life.bus, village.get_node("Clouds")] + village.find_children("*", "Laundry", true, false),
		"cienie": [village.daylight.sun],
		"swiatla": get_tree().get_nodes_in_group("evening_light"),
		"ludzie": [life.residents, life.officer, life.rival],
		"hud": [main.hud, main.life_hud, main.quest_hud, main.status_hud],
		"drunk": [main.drunk_view],
	}


func _switch(nodes: Array, on: bool) -> void:
	for node: Node in nodes:
		if node is DirectionalLight3D:
			(node as DirectionalLight3D).shadow_enabled = on
			continue
		node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if node is Node3D or node is CanvasItem or node is CanvasLayer:
			node.set("visible", on)
		else:
			for child: Node in node.get_children():
				if child is Node3D:
					(child as Node3D).visible = on


## Srodkowy czas klatki w milisekundach.
func _measure() -> float:
	for i in 6:
		await get_tree().process_frame
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	return times[FRAMES / 2]
