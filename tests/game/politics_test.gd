extends "res://tests/game/living_test.gd"
## Gitara, wybory na soltysa, koza i plotki na dwoch kopiach gry. Uruchamia go tools/check.sh.

const DayRules := preload("res://scripts/gameplay/day_rules.gd")


func judge() -> void:
	label = "wybory"
	await _start_with_one()
	await _test_guitar()
	await _test_rules()
	await _test_campaign()
	await _test_law()
	await _test_goat()
	await _test_goat_works()
	await _test_gossip()
	finish()


func _near(point: Vector3, away := Vector3(0, 0.05, 1.7)) -> Vector3:
	return point + away


# --- Gitara ----------------------------------------------------------------------

func _test_guitar() -> void:
	var life := _life()
	var busking := life.busking
	life.request({ "a": "gesture", "g": &"guitar" })
	check(me().gesture == &"", "bez gitary nie ma grania")
	life.broadcast({ "a": "guitar", "p": Busking.PLACES[2] })
	await do_stand(_near(Busking.PLACES[2]), Busking.PLACES[2] + Vector3.UP * 0.4)
	check(do_seen_hints().contains("Weź gitarę"), "gitara lezy pod plotem")
	await do_tap("interact")
	check(life.local_zul().guitar and busking.lying == Vector3.INF, "i jest moja")
	var stage := _npc(&"halina").global_position + Vector3(3, 0.05, -2)
	await do_stand(stage, stage + Vector3.FORWARD)
	await wait(0.6)
	life.request({ "a": "gesture", "g": &"guitar" })
	await wait(0.3)
	check(busking.is_playing(1) and busking._tunes.has(1), "gram, dopoki stoje")
	check(await ask("a", "hears_guitar"), "gosc tez to slyszy")
	var zul := life.local_zul()
	zul.money = 0
	check(busking.host_tip(1) and zul.money > 0, "Halina rzuca drobne")
	zul.money = 0
	_zul().money = 500
	life.send_zul(a)
	await ask("a", "stand", [stage + Vector3(0, 0, 1.6), stage + Vector3.UP * 0.8])
	await wait(0.3)
	await ask("a", "tap", ["interact"])
	await expect("kumpel tez moze wrzucic", func(): return zul.money == Busking.FRIEND_TIP and _zul().money == 500 - Busking.FRIEND_TIP, 2.0)
	await do_stand(FAR, FAR + Vector3.FORWARD)
	check(not busking.host_tip(1), "w polu nikt nie placi")


func do_hears_guitar() -> bool:
	return _life().busking._tunes.has(1)


# --- Wybory ----------------------------------------------------------------------

## Kampania na papierze: kilka kielbas dziennie nie wystarcza, a okolo czterdziestu juz tak.
func _votes_after(per_day: int, opinion := 0) -> int:
	var support := {}
	for id: StringName in ElectionRules.HOUSEHOLDS:
		support[id] = ElectionRules.start_support(opinion)
	for day in ElectionRules.CAMPAIGN_DAYS:
		for i in per_day:
			var ids := ElectionRules.HOUSEHOLDS.keys()
			var id: StringName = ids[i % ids.size()]
			@warning_ignore("integer_division")
			support[id] = minf(support[id] + ElectionRules.gain(opinion, i / ids.size()), 100.0)
		if day < ElectionRules.CAMPAIGN_DAYS - 1:
			for id: StringName in support:
				support[id] *= ElectionRules.NIGHT_KEEPS
	return ElectionRules.votes_for(support)


func _test_rules() -> void:
	check(_votes_after(5) < ElectionRules.needed(), "dwadziescia kielbas to za malo")
	check(_votes_after(12) >= ElectionRules.needed(), "czterdziesci osiem wystarcza")
	check(ElectionRules.gain(-3, 0) == 0.0, "wrog nie wezmie kielbasy")


func _test_campaign() -> void:
	var life := _life()
	var election := life.election
	var zul := life.local_zul()
	zul.money = ElectionRules.FEE
	await do_stand(_near(Election.BOARD), Election.BOARD + Vector3.UP * 1.4)
	check(do_seen_hints().contains("Wybory na sołtysa"), "tablica wyborcza stoi")
	await do_tap("interact")
	await wait(0.2)
	check(main.election_menu.is_open(), "i otwiera sie ekran")
	life.request({ "a": "elect_join" })
	check(election.phase == Election.Phase.CAMPAIGN and zul.money == 0, "kandydat zaplacil i startuje")
	main.election_menu.close()
	check(await ask("a", "election") == [Election.Phase.CAMPAIGN, 0], "gosc widzi kampanie")
	_zul().products = { &"sausage": 2 }
	life.send_zul(a)
	var at := _npc(&"jadzia").global_position
	await ask("a", "stand", [at + Vector3(0, 0.05, 1.6), at + Vector3.UP * 0.8])
	await wait(0.3)
	check((await ask("a", "seen_hints")).contains("Wręcz kiełbasę"), "gosc tez moze rozdawac")
	await ask("a", "tap", ["interact"])
	await expect("Jadzia bierze", func(): return election.support[&"jadzia"] > 9.0 and _zul().products.get(&"sausage", 0) == 1, 2.0)
	var spot := Election.SIGNS[2]
	await do_stand(_near(spot), spot + Vector3.UP * 0.7)
	check(do_seen_hints().contains("Przewróć tabliczkę"), "tabliczka czeka na nieszczescie")
	await do_tap("interact")
	check(not election.signs[2] and election.support[&"priest"] > 0.0, "przewrocona daje troche poparcia")
	life.day_cycle.host_night()
	await wait(0.3)
	check(election.signs[2] and election.support[&"jadzia"] < 9.5, "przez noc soltys odrabia straty")


func do_election() -> Array:
	return [_life().election.phase, _life().election.votes()]


func _test_law() -> void:
	var life := _life()
	var election := life.election
	for id: StringName in ElectionRules.HOUSEHOLDS:
		election.support[id] = 90.0
	life.day = election.last_day
	life.day_cycle.host_night()
	check(election.phase == Election.Phase.TERM, "z takim poparciem sie wygrywa")
	await expect("rano jest wynik", func(): return main.election_menu.is_open(), 25.0)
	main.election_menu.close()
	var price := DayRules.flask_price(life.day)
	life.request({ "a": "elect_law", "l": &"flask" })
	check(election.has_law(&"flask") and DayRules.flask_price(life.day) < price, "flaszka z dotacja jest tansza")
	life.request({ "a": "elect_law", "l": &"no_police" })
	check(election.has_law(&"flask"), "prawo jest jedno")
	await wait(0.3)
	check(await ask("a", "flask_price") == DayRules.flask_price(life.day), "u goscia tez")
	life.day = election.last_day
	life.day_cycle.host_night()
	check(election.phase == Election.Phase.IDLE and DayRules.flask_rate == 1.0, "po trzech dniach wraca Bogdan")


func do_flask_price() -> int:
	return DayRules.flask_price(_life().day)


# --- Koza ------------------------------------------------------------------------

func _test_goat() -> void:
	var life := _life()
	var goat := life.goat
	var zul := life.local_zul()
	life.residents.frozen = true
	for i in life.spots.size():
		life.take_spot(i)
	zul.money = Goat.PRICE
	zul.opinion = {}
	await do_stand(_near(Goat.FOR_SALE, Vector3(-1.4, 0.05, -1.4)), Goat.FOR_SALE + Vector3.UP * 0.8)
	check(do_seen_hints().contains("Kup kozę"), "koza jest na sprzedaz")
	await do_tap("interact")
	check(goat.owned and goat.leader == 1 and zul.money == 0, "kupiona i na sznurku")
	await do_stand(Goat.FOR_SALE + Vector3(-9, 0.05, -4), Goat.FOR_SALE)
	await expect("idzie za mna", func(): return goat.place().distance_to(me().global_position) < 3.2, 5.0)
	check((await ask("a", "goat_at")).distance_to(goat.place()) < 1.5, "gosc widzi ja obok")
	check(goat.guards(me().global_position), "Mietek sie jej boi")
	life.set_spot(0, &"can")
	life.spot_nodes[0].global_position = goat.place() + Vector3(1, 0, 0)
	goat._hungry_in = 0.0
	await expect("zjada puszke po drodze", func(): return life.spots[0] == &"", 2.0)
	goat.butt()
	check(life.slapstick.is_down(1), "czasem bodzie")
	await expect("wtedy sznurek puszcza", func(): return goat.leader == 0, 2.0)


func do_goat_at() -> Vector3:
	return _life().goat._model.global_position


func _test_goat_works() -> void:
	var life := _life()
	var goat := life.goat
	var odd := life.odd_jobs
	odd.active = &"mow"
	odd._send()
	goat._walker.position = OddJobs.MEADOW + Vector3(0, 0, 1.0)
	await expect("na lace kosi sama", func(): return odd.steps_done(&"mow") >= 2 and odd.workers.has(1), 9.0)
	check(is_equal_approx(odd.quality[&"mow"][0], Goat.MOW_QUALITY), "ale srednio")
	life.den.empties = { &"can": 10 }
	var eaten := goat.raid_stash()
	check(eaten > 0 and life.den.empties[&"can"] == 10 - eaten, "ze schowka tez zje")
	goat.after_night()
	check(goat.place().distance_to(goat.home()) < 0.1 and not life.nav.path(goat.home(), Vector3.ZERO).is_empty(), "rano jest przy melinie")


# --- Plotki ----------------------------------------------------------------------

func _test_gossip() -> void:
	var life := _life()
	var gossip := life.gossip
	gossip.rumors.clear()
	await do_stand(_npc(&"zdzisiek").global_position + Vector3(0, 0.05, 2), Vector3.ZERO)
	gossip._look()
	life.local_zul().note_deed("ditch")
	gossip._look()
	check(gossip.rumors.size() == 1 and gossip.rumors[0].l == { &"zdzisiek": 0 }, "jeden swiadek widzial row")
	for i in 4:
		gossip.spread()
	check(gossip.rumors[0].l.size() == Residents.PLAN.size() and gossip.rumors[0].l.values().max() == 3, "i cala wies juz wie lepiej")
	var heard := []
	life.subtitle.connect(func(who: String, text: String): heard.append([who, text]))
	check(gossip.tell_story(1, &"zdzisiek") and not gossip.tell_story(1, &"zdzisiek"), "kazdy mowi to raz")
	check(not heard.is_empty() and String(heard[0][1]).contains("sedzia"), "z imieniem bohatera")
	gossip.restore(gossip.saved())
	check(gossip.rumors.size() == 1, "plotka przezywa zapis")
