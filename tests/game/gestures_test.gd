extends "res://tests/game/living_test.gd"
## Gesty na dwoch kopiach gry: kolko, machanie z odpowiedzia, siad, toast z bonusem i taniec przy radiu.
## Uruchamia go tools/check.sh.

const GRASS := Vector3(-14, 0.05, 45)
const SHOP_FRONT := Vector3(-12.3, 0.05, -4.0)


func judge() -> void:
	label = "gesty"
	await _start_with_one()
	await _test_wheel()
	await _test_sit()
	await _test_wave()
	await _test_toast()
	await _test_dance()
	await _test_refused()
	finish()


func _mine() -> ZulState:
	return _life().local_zul()


func _guest() -> Player:
	return main.world.player_of(a)


## Przytrzymany klawisz, ruch mysza w prawo i w gore, puszczony klawisz: taniec.
func _test_wheel() -> void:
	await do_stand(GRASS, GRASS + Vector3(0, 1.5, -9))
	var wheel: EmoteWheel = main.emote_wheel
	press("gesture")
	await expect("klawisz otwiera kolko", func(): return wheel.is_open(), 1.0)
	_push_mouse(Vector2(60, -10))
	await wait(0.1)
	check(wheel._wheel.picked == 1, "ruch mysza wybiera kawalek")
	check(me().look_locked, "a widok jest wtedy zablokowany")
	let_go("gesture")
	await expect("puszczenie klawisza zaczyna taniec", func(): return me().gesture == &"dance", 1.0)
	check(not wheel.is_open() and not me().look_locked, "i zamyka kolko")
	await wait(0.2)
	check(await ask("a", "gesture_of", [1]) == &"dance", "gosc widzi ten taniec")
	await do_walk(0.0, 0.9)
	check(me().gesture == &"", "kto rusza, ten przestaje")
	press("gesture")
	await wait(0.1)
	let_go("gesture")
	await wait(0.3)
	check(me().gesture == &"", "kolko bez wyboru nic nie robi")


func _push_mouse(by: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = by
	Input.parse_input_event(motion)


func _test_sit() -> void:
	await ask("a", "stand", [GRASS + Vector3(3, 0, 0), GRASS])
	await ask("a", "ask_life", [{ "a": "gesture", "g": &"sit" }])
	await expect("gosc siada", func(): return _guest().gesture == &"sit", 1.0)
	await wait(1.2)
	check(_guest().gesture == &"sit" and await ask("a", "gesture_of", [a]) == &"sit", "i siedzi, dopoki chce")
	await ask("a", "walk", [0.0, 0.9])
	check(_guest().gesture == &"" and await ask("a", "gesture_of", [a]) == &"", "a gdy rusza, wstaje na obu kopiach")


func _test_wave() -> void:
	var walker: RefCounted = _life().residents._walkers[&"halina"]
	walker.position = GRASS + Vector3(0, -0.05, -4)
	await do_stand(GRASS, GRASS + Vector3(0, 1.3, -4))
	await wait(0.6)
	_mine().opinion = {}
	_life().request({ "a": "gesture", "g": &"wave" })
	await wait(0.3)
	check(_npc(&"halina")._wave_left > 0.0 and await ask("a", "waves", [&"halina"]) == true, "pani Halina odmachuje na obu kopiach")
	await wait(2.4)
	check(me().gesture == &"", "machanie samo sie konczy")
	_mine().opinion = { &"halina": -3 }
	_life().request({ "a": "gesture", "g": &"wave" })
	await wait(0.3)
	check(_npc(&"halina")._wave_left <= 0.0, "obrazona nie odmacha")
	_mine().opinion = {}


func _test_toast() -> void:
	_life().residents._walkers[&"halina"].position = FAR
	await ask("a", "stand", [GRASS + Vector3(0, 0, -1.6), GRASS + Vector3(0, 1.4, 0)])
	await wait(0.5)
	_mine().products = { &"harnol": 1 }
	_zul().products = {}
	_ready_to_drink()
	await _both_toast()
	check(_mine().hangover > 49.0 and _zul().hangover > 49.0, "z pusta reka toast sie nie liczy")
	await wait(4.2)
	_zul().products = { &"zuber": 1 }
	_ready_to_drink()
	await _both_toast()
	check(absf(_mine().hangover - 35.0) < 3.0 and absf(_zul().hangover - 35.0) < 3.0, "stukniecie dwoch puszek leczy kaca obu (%.0f, %.0f)" % [_mine().hangover, _zul().hangover])
	check(_mine().promile > 0.15 and _zul().promile > 0.15, "i dodaje odrobine promili")
	check(_mine().products == { &"harnol": 1 } and _zul().products == { &"zuber": 1 }, "a piwo zostaje na potem")
	_ready_to_drink()
	await _both_toast()
	check(_mine().hangover > 49.0, "drugi toast zaraz potem to juz tylko stukanie")
	_life().gestures._next_bonus.clear()
	await ask("a", "stand", [GRASS + Vector3(0, 0, -9), GRASS])
	await wait(4.2)
	_ready_to_drink()
	await _both_toast()
	check(_mine().hangover > 49.0, "z daleka tez sie nie liczy")


## Promile sa pod progiem, przy ktorym kac sam mija.
func _ready_to_drink() -> void:
	for zul: ZulState in [_mine(), _zul()]:
		zul.hangover = 50.0
		zul.promile = 0.1


func _both_toast() -> void:
	await wait(0.5)
	_life().request({ "a": "gesture", "g": &"toast" })
	await ask("a", "ask_life", [{ "a": "gesture", "g": &"toast" }])
	await wait(0.3)


func _test_dance() -> void:
	var life := _life()
	life.residents._walkers[&"halina"].position = Vector3(-9, 0, -4.6)
	life.residents._walkers[&"soltys"].position = Vector3(-15.5, 0, -4.5)
	life.residents._walkers[&"zdzisiek"].position = Vector3(-6, 0, 28)
	_mine().opinion = { &"soltys": -3 }
	await do_stand(SHOP_FRONT, SHOP_FRONT + Vector3(0, 1.4, 5))
	await wait(0.6)
	life.request({ "a": "gesture", "g": &"dance" })
	await expect("taniec przy radiu wciaga mieszkancow", func(): return life.gestures.crowd.has(&"halina"), 2.0)
	check(not life.gestures.crowd.has(&"soltys") and not life.gestures.crowd.has(&"zdzisiek"), "ale nie obrazonych i nie tych z daleka")
	await wait(0.4)
	check(await ask("a", "crowd") == life.gestures.crowd, "gosc widzi te same pary")
	check(_npc(&"halina")._gestures.is_shown(&"dance"), "pani Halina naprawde tanczy")
	await do_walk(PI, 0.9)
	await expect("koniec tanca, wszyscy do domu", func(): return life.gestures.crowd.is_empty(), 2.0)
	await do_stand(GRASS, GRASS + Vector3.FORWARD)
	life.residents._walkers[&"halina"].position = GRASS + Vector3(2, -0.05, 0)
	await wait(0.6)
	life.request({ "a": "gesture", "g": &"dance" })
	await wait(1.0)
	check(me().gesture == &"dance" and life.gestures.crowd.is_empty(), "bez radia tanczy sie samemu")
	_mine().opinion = {}


func _test_refused() -> void:
	var life := _life()
	await ask("a", "stand", [GRASS + Vector3(4, 0, 0), GRASS])
	await wait(0.5)
	await ask("a", "ask_life", [{ "a": "gesture", "g": &"sit" }])
	await expect("gosc siedzi", func(): return _guest().gesture == &"sit", 1.0)
	life.slapstick.trip(a)
	await wait(0.2)
	check(_guest().gesture == &"" and await ask("a", "gesture_of", [a]) == &"", "wywrotka przerywa gest")
	await ask("a", "ask_life", [{ "a": "gesture", "g": &"wave" }])
	await wait(0.2)
	check(_guest().gesture == &"", "lezacy nie macha")
	await wait(2.2)
	_zul().jail_left = 20.0
	await ask("a", "ask_life", [{ "a": "gesture", "g": &"wave" }])
	await wait(0.2)
	check(_guest().gesture == &"", "z aresztu tez nie")
	_zul().jail_left = 0.0
	await ask("a", "ask_life", [{ "a": "gesture", "g": &"salto" }])
	await wait(0.2)
	check(_guest().gesture == &"", "nieznany gest nic nie robi")
	_zul().cart = true
	life.send_zul(a)
	await wait(0.6)
	await ask("a", "ask_life", [{ "a": "gesture", "g": &"dance" }])
	await expect("z wozkiem tez da sie tanczyc", func(): return _guest().gesture == &"dance" and _guest().lets_go(), 1.0)
	_zul().cart = false


# --- Zlecenia -------------------------------------------------------------------

func do_gesture_of(peer: int) -> StringName:
	return main.world.player_of(peer).gesture


func do_waves(id: StringName) -> bool:
	return _life().gestures.npc_of(id)._wave_left > 0.0


func do_crowd() -> Dictionary:
	return _life().gestures.crowd
