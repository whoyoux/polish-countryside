extends "res://tests/game/test_base.gd"
## Droga z lobby do wsi: kartki zaslaniaja ekran, kamera leci nad wsia, a kartka prowadzi przez pierwsza minute.
## Uruchamia go tools/check.sh.


func _ready() -> void:
	label = "wejscie"
	Settings.set_value("first_steps", true)
	main.menu.host_ip(int(main.args.get("port", Net.DEFAULT_PORT)))
	await expect("lobby stoi", func(): return Net.is_online() and Net.can_start())
	var cover: Control = main.transition._root
	check(not cover.visible, "przed startem nic nie zaslania ekranu")
	Net.launch()
	Net.launch()
	check(cover.visible and main.world == null, "start najpierw zaslania ekran")
	if not await expect("a potem jest wies", func(): return main.world != null):
		finish()
		return
	check(main.transition._sheets[2].front >= 1.0, "wies powstaje pod kartka")
	await _test_flight()
	await expect("kartka odslania ekran", func(): return not cover.visible)
	await _test_steps()
	Net.leave()
	await expect("koniec gry tez zaslania ekran", func(): return cover.visible and main.world == null)
	await expect("i wraca do menu", func(): return not cover.visible and main.menu.visible)
	finish()


func _test_flight() -> void:
	var player: Player = main.world.local_player()
	var camera := get_viewport().get_camera_3d()
	check(camera != player.camera and Player.menu_open, "na poczatku kamera jest nad wsia, a gracz stoi")
	check(camera.global_position.y > 10.0, "wysoko")
	await wait(0.4)
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.pressed = true
	Input.parse_input_event(event)
	await expect("klawisz pomija lot", func(): return get_viewport().get_camera_3d() == player.camera, 1.0)
	check(not Player.menu_open, "i mozna chodzic")
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)


func _test_steps() -> void:
	var steps: FirstSteps = main.first_steps
	var zul: RefCounted = main.world.life.local_zul()
	check(steps._step == FirstSteps.Step.COLLECT, "najpierw puszki")
	zul.empties = { &"can": FirstSteps.CANS }
	await expect("potem skup", func(): return steps._step == FirstSteps.Step.SELL)
	await wait(0.1)
	check(steps._way.text.contains("m"), "z odlegloscia do sklepu (%s)" % steps._way.text)
	zul.money += 250
	await expect("potem flaszka", func(): return steps._step == FirstSteps.Step.FLASK)
	zul.flask_halves = 1
	await expect("i kartka znika", func(): return not is_instance_valid(steps))
	check(not Settings.value("first_steps"), "drugi raz juz sie nie pokaze")
