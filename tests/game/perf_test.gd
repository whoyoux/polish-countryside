extends "res://tests/game/test_base.gd"
## Pomiar szybkosci, a nie test: check.sh go nie uruchamia. W jednym uruchomieniu gry staje w kilku miejscach
## i na zmiane wlacza i wylacza kolejne rzeczy, bo miedzy uruchomieniami wyniki za bardzo sie roznia.
## Uzycie: godot --path . --audio-driver Dummy --resolution 1920x1080 -- --no-steam --test=perf --hour=21 [--perf=clouds,shadows]

const PLACES := {
	"start": [Vector3(0, 0.05, 2), 60.0], "ulica": [Vector3(-50, 0.05, 0), -90.0], "sklep": [Vector3(-6, 0.05, 4), 25.0], "kosciol": [Vector3(3, 0.05, -28), 0.0], "pole": [Vector3(-40, 0.05, 25), -45.0],
}
const FRAMES := 40
const ROUNDS := 3
const BURSTS := 20


var _fast := 0.0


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
	# --perf= bez niczego mierzy same miejsca.
	var chosen: PackedStringArray = String(main.args.get("perf", ",".join(parts.keys()))).split(",", false)
	print("%s, %s, okno %s, obraz 3D %.0f%%, grafika %s" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name(), get_window().size,
		get_window().scaling_3d_scale * 100.0, Settings.Graphics.keys()[Settings.graphics()]])
	_time_bursts()
	_time_scripts([life.sounds, life.music, life.ambience, life.babble, life.busking, life.effects])
	for place: String in PLACES:
		var player: Player = main.world.local_player()
		player.global_position = PLACES[place][0]
		player.yaw = deg_to_rad(PLACES[place][1])
		player.pitch = 0.0
		await wait(0.8)
		var all := await _measure()
		print("%-8s %5.2f ms (%3.0f kl/s), najszybsze klatki %5.2f ms, rysowan %d, trojkatow %dk, wezlow %d" % [place, all, 1000.0 / all, _fast, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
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


## Ile trwa samo zrobienie wybuchu drobinek.
func _time_bursts() -> void:
	var player: Player = main.world.local_player()
	for kind: int in Effects.Kind.values():
		Effects.burst(kind as Effects.Kind, player, player.global_position)
	var best := INF
	for i in 5:
		var start := Time.get_ticks_usec()
		for k in BURSTS:
			Effects.burst(Effects.Kind.DUST, player, player.global_position)
		best = minf(best, (Time.get_ticks_usec() - start) / float(BURSTS))
	print("wybuch drobinek %.0f us" % best)


## Ile trwa jedna klatka skryptu. Najszybsza z serii, wiec inne programy w tle nie psuja wyniku.
func _time_scripts(nodes: Array[Node]) -> void:
	for node in nodes:
		var best := INF
		for i in 20:
			var start := Time.get_ticks_usec()
			for k in 20:
				node._process(0.0)
			best = minf(best, (Time.get_ticks_usec() - start) / 20.0)
		print("skrypt %-10s %5.1f us na klatke" % [node.name, best])


func _parts(life: Life) -> Dictionary:
	var village: Node = life.village
	return {
		"tlo": [life.wildlife, life.cat, life.bus, village.get_node("Clouds")] + village.find_children("*", "Laundry", true, false),
		"cienie": [village.daylight.sun],
		"swiatla": get_tree().get_nodes_in_group("evening_light"),
		"ludzie": [life.residents, life.officer, life.rival],
		"dzwiek": [life.sounds, life.music, life.ambience, life.babble, life.busking],
		"efekty": [life.effects] + village.find_children("*", "CPUParticles3D", true, false) + village.find_children("*", "GPUParticles3D", true, false),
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


## Srodkowy czas klatki w milisekundach. W _fast zostaje czas, ponizej ktorego jest co dziesiata klatka:
## tyle potrafi komputer, gdy inne programy akurat nie przeszkadzaja.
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
	_fast = times[FRAMES / 10]
	return times[FRAMES / 2]
