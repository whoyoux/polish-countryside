extends "res://tests/game/outskirts_test.gd"
## Nocna zmiana w PGR na dwoch kopiach gry: zapisy, noszenie we dwoch, huk, korki, rzut butelka i wyplata.
## Uruchamia go tools/check.sh.


func judge() -> void:
	label = "nocka"
	await _start_with_one()
	_life().allotments.frozen = true
	_life().watchman.frozen = true
	_life().day = 2
	await _test_sign_up()
	await _test_carry()
	await _test_noise()
	await _test_fuses()
	await _test_caught_and_pay()
	finish()


func _shift() -> NightShift:
	return _life().night_shift


func _thing(kind: StringName) -> int:
	for i in _shift().things.size():
		if _shift().things[i].k == kind:
			return i
	return -1


func _test_sign_up() -> void:
	var life := _life()
	var gate: Vector3 = (life.in_village("pgr_gate")[0] as Node3D).global_position
	_at_hour(18.0)
	life.request({ "a": "shift_join" })
	check(_shift().crew.is_empty(), "przed wieczorem zapisow nie ma")
	_at_hour(20.5)
	await wait(0.2)
	await do_stand(gate + Vector3(-1.5, 0.05, 0), gate + Vector3(1.5, 1.2, 0))
	check(do_seen_hints().contains("Zapisz się na nockę"), "pod brama sa zapisy")
	await do_tap("interact")
	check(_shift().crew.has(1), "gospodarz zapisany")
	await ask("a", "stand", [gate + Vector3(-1, 0.05, 1), gate])
	await ask("a", "ask_life", [{ "a": "shift_join" }])
	await expect("gosc tez", func(): return _shift().crew.size() == 2, 2.0)
	life.day_cycle.time = 599.9
	await expect("o 22:00 zaczyna sie nocka", func(): return _shift().phase == NightShift.Phase.ON, 2.0)
	await wait(0.3)
	check(life.day == 2, "a nowy dzien czeka")
	check(await ask("a", "shift_state") == [NightShift.Phase.ON, 5], "gosc widzi te same rzeczy")


func _test_carry() -> void:
	var life := _life()
	var index := _thing(&"bath")
	_shift().things[index].p = Vector3(90, 0, 36)
	_shift()._send()
	await do_stand(Vector3(90, 0.05, 37.5), Vector3(90, 0.35, 36))
	check(do_seen_hints().contains("Podnieś wannę"), "wanne da sie podniesc")
	await do_tap("interact")
	check(_shift().is_carrying(1) and is_equal_approx(_shift().pace(1), NightShift.SOLO_PACE), "sam ciagnie ja wolno")
	await ask("a", "stand", [Vector3(90, 0.05, 34.8), Vector3(90, 0.35, 36)])
	await ask("a", "ask_life", [{ "a": "shift_lift", "i": index }])
	await expect("we dwoch idzie sie szybciej", func(): return is_equal_approx(_shift().pace(a), NightShift.DUO_PACE), 2.0)
	check(_shift().place_of(index).origin.distance_to(Vector3(90, 0.55, 36.15)) < 0.4, "wanna wisi miedzy nimi")
	await wait(0.3)
	check(await ask("a", "is_carrying"), "gosc niesie ja takze u siebie")
	life.watchman._heard = Vector3.INF
	await ask("a", "stand", [Vector3(90, 0.05, 32), Vector3(90, 0.35, 36)])
	await expect("kto odejdzie za daleko, ten ja upuszcza", func(): return not _shift().is_carrying(a) and not _shift().is_carrying(1), 2.0)
	check(life.watchman._heard.distance_to(_shift().things[index].p) < 3.0, "a stroz slyszy huk")
	var before := _shift().things.size()
	_shift().things[index].p = NightShift.DROP_OFF + Vector3(0, 0, 4)
	_shift()._send()
	await do_stand(NightShift.DROP_OFF + Vector3(0, 0.05, 3.5), NightShift.DROP_OFF + Vector3(0, 0.3, 0))
	life.request({ "a": "shift_lift", "i": index })
	await do_walk(0.0, 2.0)
	await expect("za plotem wanna idzie do skupu", func(): return _shift().things.size() == before - 1 and _shift().pot == 4000, 3.0)


func _test_noise() -> void:
	var life := _life()
	life.watchman._walker.position = Vector3(80, 0, 36)
	life.watchman._heard = Vector3.INF
	var me := main.world.player_of(1) as Player
	await do_stand(Vector3(64, 0.05, 36), Vector3(72, 2.5, 36))
	life.local_zul().empties = { &"glass_bottle": 1 }
	await do_tap("use")
	check(life.local_zul().empties.is_empty(), "butelka leci")
	await expect("stroz idzie tam, gdzie sie rozbila", func(): return life.watchman._heard != Vector3.INF and life.watchman._heard.distance_to(me.global_position) > 4.0, 4.0)


func _test_fuses() -> void:
	var life := _life()
	life.watchman.frozen = false
	life.watchman._walker.position = Vector3(84, 0, 30)
	await wait(0.1)
	check(is_equal_approx(life.watchman.sight, NightShift.LIT_SIGHT), "przy lampach stroz widzi dalej")
	await do_stand(NightShift.FUSES + Vector3(0, -1.25, 1.4), NightShift.FUSES)
	check(do_seen_hints().contains("Wykręć korki"), "korki da sie wykrecic")
	await do_tap("interact")
	check(_shift().lights_out and not _shift()._lamps[0].visible, "lampy gasna")
	await do_stand(Vector3(64, 0.05, 45), Vector3(60, 1, 45))
	await expect("stroz naprawia i nic nie widzi", func(): return life.watchman.blind, 8.0)
	_shift()._fixing = NightShift.FIX_SECONDS
	await expect("po naprawie swieci sie znowu", func(): return not _shift().lights_out and not life.watchman.blind, 2.0)
	life.watchman.frozen = true


func _test_caught_and_pay() -> void:
	var life := _life()
	_zul().money = 100000
	life.local_zul().money = 0
	_shift().caught(a)
	check(not _shift().crew.has(a) and _zul().money < 100000, "zlapany wypada z nocki i placi mandat")
	var fined := _zul().money
	_shift().left = 0.1
	await expect("po czasie nocka sie konczy", func(): return _shift().phase == NightShift.Phase.ENDING, 2.0)
	check(life.local_zul().money == 4000 and _zul().money == fined, "zysk dostaja ci, ktorzy zostali")
	_shift().left = 0.1
	await expect("i zaczyna sie nowy dzien", func(): return life.day == 3 and _shift().phase == NightShift.Phase.OFF, 2.0)
	check(_zul().hangover >= NightShift.CAUGHT_HANGOVER, "a zlapany wstaje z kacem")
	check(not _shift().hour_ok(), "nocka jest co drugi dzien")


# --- Zlecenia -------------------------------------------------------------------

func do_shift_state() -> Array:
	return [_shift().phase, _shift().things.size()]


func do_is_carrying() -> bool:
	return _shift().is_carrying(Net.local_id()) and me().carrying
