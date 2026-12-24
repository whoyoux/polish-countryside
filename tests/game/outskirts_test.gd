extends "res://tests/game/living_test.gd"
## Nowe konce wsi na dwoch kopiach gry: dzialki, stacja, wysypisko, remiza, boisko i PGR.
## Uruchamia go tools/check.sh.

const East := preload("res://scripts/village/places_east.gd")
const West := preload("res://scripts/village/places_west.gd")


func judge() -> void:
	label = "okolica"
	await _start_with_one()
	_life().allotments.frozen = true
	_life().watchman.frozen = true
	_test_paths()
	await _test_allotments()
	await _test_train()
	await _test_wedding()
	await _test_match()
	await _test_watchman()
	finish()


func _at_hour(hour: float) -> void:
	_life().day_cycle.time = Train.seconds_at(hour)


func _event_cans(event: String) -> int:
	var life := _life()
	var total := 0
	for i in life.spots.size():
		total += 1 if life.spots[i] != &"" and life.spot_nodes[i].get_meta("event", "") == event else 0
	return total


func _test_paths() -> void:
	var life := _life()
	var lost := []
	for group: String in ["can_spot", "scrap_spot", "pickle_spot", "plate_spot", "hall_door", "pgr_gate"]:
		for node: Node3D in life.in_village(group):
			var at := Vector3(node.global_position.x, 0, node.global_position.z)
			if absf(at.x) < 64.0:
				continue
			var path := life.nav.path(Vector3(0, 0, 1), at)
			if path.is_empty() or path[-1].distance_to(at) > 1.8:
				lost.append([group, at])
	for guard: PropertyGuard in [life.allotments, life.watchman]:
		for at in guard.route:
			var path := life.nav.path(guard.gate, at)
			if path.is_empty() or path[-1].distance_to(at) > 1.5:
				lost.append([guard.id, at])
	check(lost.is_empty(), "do kazdego nowego miejsca da sie dojsc %s" % str(lost))
	var rich := life.scrap._nodes.filter(func(node: Node3D) -> bool: return node.has_meta("rich") and node.global_position.x < 0.0)
	check(rich.size() >= 10, "na wysypisku jest duzo miejsc ze zlomem (%d)" % rich.size())


func _test_allotments() -> void:
	var garden := _life().allotments
	var jar := garden._nodes[0].global_position
	garden._walker.position = Vector3(-85, 0, -39)
	garden._walker.yaw = PI
	_zul().products = {}
	_zul().empties = { &"can": 6 }
	# Przodem do altanki, bo od tylu zaslania ja sciana.
	await ask("a", "stand", [garden._nodes[0].global_transform * Vector3(0, 0.05, 1.1), jar + Vector3.UP * 0.15])
	await wait(0.3)
	await ask("a", "tap", ["interact"])
	await expect("sloik da sie zwinac", func(): return _zul().products.get(&"pickles", 0) == 1 and not garden.jars[0], 2.0)
	check(garden.prey == 0, "gdy dzialkowiec nie patrzy, uchodzi to na sucho")
	_zul().hangover = 80.0
	await ask("a", "ask_life", [{ "a": "consume", "p": &"pickles" }])
	await expect("ogorki pomagaja na kaca", func(): return _zul().hangover < 40.0 and _zul().products.is_empty(), 2.0)
	var second := garden._nodes[1].global_position
	await ask("a", "stand", [garden._nodes[1].global_transform * Vector3(0, 0.05, 1.1), second])
	await wait(0.3)
	var at: Vector3 = main.world.player_of(a).global_position
	garden._walker.position = life_point_near(at, 5.0)
	garden._walker.face(at)
	await ask("a", "ask_life", [{ "a": "pickle", "i": 1 }])
	await expect("na jego oczach juz nie", func(): return garden.prey == a, 2.0)
	await expect("zlapany traci ogorki i polowe puszek", func(): return garden.prey == 0 and _zul().products.is_empty() and _zul().empties_count() == 3, 8.0)
	await expect("i laduje za brama", func(): return not garden.contains(main.world.player_of(a).global_position), 2.0)


## Wolny punkt kilka metrow od gracza, z ktorego go widac.
func life_point_near(at: Vector3, distance: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = main.world.get_world_3d().direct_space_state
	for i in 16:
		var point := at + Vector3.BACK.rotated(Vector3.UP, i * TAU / 16.0) * distance
		point.y = 0.0
		var path := _life().nav.path(point, at)
		if not path.is_empty() and path[0].distance_to(point) < 0.8 and space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.5, at + Vector3.UP * 1.5, Item.LAYER_WORLD)).is_empty():
			return point
	return at


func _test_train() -> void:
	var train := _life().train
	check(_event_cans("train") == 0 and train.phase == Train.Phase.AWAY, "rano peron jest pusty")
	_zul().empties = { &"can": 10 }
	await ask("a", "stand", [Vector3(East.RAIL_X, 0.2, -23), Vector3(East.RAIL_X, 1, -40)])
	_at_hour(Train.ARRIVES)
	await expect("pociag potraca tego, kto stoi na torach", func(): return _zul().empties_count() == 5, 12.0)
	await expect("i staje przy peronie", func(): return train.phase == Train.Phase.STANDING, 12.0)
	check(absf(train._model.position.z - East.PLATFORM.get_center().y) < 0.1, "dokladnie tam, gdzie trzeba")
	_life().day_cycle.time += Train.DWELL_SECONDS - 1.0
	await expect("po odjezdzie peron jest pelen", func(): return _event_cans("train") == 10, 4.0)
	await wait(0.3)
	check(await ask("a", "event_cans", ["train"]) == 10, "gosc tez to widzi")


func _test_wedding() -> void:
	var life := _life()
	var wedding := life.wedding
	life.day = Wedding.WEDDING_DAY - 1
	_at_hour(Wedding.FROM_HOUR + 0.5)
	await wait(0.3)
	check(not wedding.on, "w piatek w remizie jest cicho")
	life.day = Wedding.WEDDING_DAY
	await expect("w sobote jest wesele", func(): return wedding.on, 2.0)
	_zul().products = {}
	var plate := wedding._nodes[0].global_position
	await ask("a", "stand", [Vector3(plate.x, 0.05, plate.z + 1.0), plate])
	await wait(0.3)
	check(await ask("a", "guests") > 3, "gosc widzi weselnikow")
	await ask("a", "tap", ["interact"])
	await expect("talerz schodzi ze stolu", func(): return _zul().products.get(Wedding.FOOD[0], 0) == 1 and wedding.plates[0] == &"", 2.0)
	wedding.suspicion[a] = 0.97
	await expect("a w koncu wujek wyrzuca za drzwi", func(): return not wedding.in_hall(main.world.player_of(a).global_position), 4.0)
	_at_hour(Wedding.TO_HOUR + 0.01)
	await expect("po weselu zostaja butelki", func(): return not wedding.on and _event_cans("wedding") == 8, 2.0)
	check(wedding.plates[1] != &"", "i resztki na stolach")


func _test_match() -> void:
	var life := _life()
	life.day = 4
	_at_hour(MatchDay.FROM_HOUR + 0.2)
	await expect("co drugi dzien jest mecz", func(): return life.match_day.on, 2.0)
	check(_event_cans("match") == 0, "w trakcie trybuna jest jeszcze czysta")
	var before := life.match_day.score_at(MatchDay.TO_HOUR)
	check(before[0] + before[1] == 7, "pada siedem goli")
	_at_hour(MatchDay.TO_HOUR + 0.01)
	await expect("po meczu jest pelna puszek", func(): return not life.match_day.on and _event_cans("match") == 12, 2.0)


func _test_watchman() -> void:
	var guard := _life().watchman
	var yard := Vector3(86, 0.05, 33)
	guard._walker.position = Vector3(94, 0, 33)
	guard._walker.yaw = PI / 2.0
	_zul().scrap = {}
	_zul().add_scrap(&"battery", false)
	await ask("a", "stand", [yard, yard + Vector3.LEFT])
	await wait(1.0)
	check(guard.prey == 0, "kto stoi poza swiatlem, tego stroz nie widzi")
	guard._walker.yaw = -PI / 2.0
	await expect("w snopie swiatla widzi", func(): return guard.prey == a, 1.5)
	await expect("i zabiera caly zlom", func(): return guard.prey == 0 and _zul().scrap_weight() == 0, 6.0)
	await expect("a potem wyrzuca za brame", func(): return not guard.contains(main.world.player_of(a).global_position), 2.0)


# --- Zlecenia -------------------------------------------------------------------

func do_event_cans(event: String) -> int:
	return _event_cans(event)


func do_guests() -> int:
	return _life().wedding._guests.size()
