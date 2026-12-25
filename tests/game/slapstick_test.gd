extends "res://tests/game/living_test.gd"
## Kopniak i wywrotka na dwoch kopiach gry: kto oberwie, kto lezy i kiedy nikt sie nie przewraca.
## Uruchamia go tools/check.sh.

const Village := preload("res://scripts/village/village.gd")
const GRASS := Vector3(-14, 0.05, 45)


func judge() -> void:
	label = "wyglupy"
	_test_chance()
	await _start_with_one()
	await _test_kick_player()
	await _test_kick_ball()
	await _test_kick_hen()
	await _test_kick_can()
	await _test_fall()
	await _test_busy()
	await _test_cart()
	finish()


func _stick() -> Slapstick:
	return _life().slapstick


func _guest() -> Player:
	return main.world.player_of(a)


func _test_chance() -> void:
	check(Slapstick.trip_chance(1.4) == 0.0, "lekko wypity biega bez ryzyka")
	check(Slapstick.trip_chance(2.0) > 0.0 and Slapstick.trip_chance(3.0) > Slapstick.trip_chance(2.0), "a im wiecej w czubie, tym czesciej lezy")


## Gosc stoi metr przed sedzia i dostaje kopa klawiszem.
func _test_kick_player() -> void:
	await ask("a", "stand", [GRASS + Vector3(0, 0, -1.3), GRASS + Vector3(0, 1, -9)])
	await do_stand(GRASS, GRASS + Vector3(0, 1, -9))
	await wait(0.4)
	var before := _guest().global_position
	await do_tap("kick")
	await expect("kopniak odpycha gracza", func(): return before.z - _guest().global_position.z > 0.8, 2.0)
	await _until_up()
	await ask("a", "stand", [GRASS + Vector3(0, 0, 1.3), GRASS + Vector3(0, 1, 9)])
	await wait(0.4)
	before = _guest().global_position
	await do_tap("kick")
	await wait(0.8)
	check(_guest().global_position.distance_to(before) < 0.1, "stojacy za plecami nic nie czuje")
	await do_stand(GRASS, GRASS + Vector3(0, 1, -9))
	await ask("a", "stand", [GRASS + Vector3(0, 0, 1.3), GRASS])
	await wait(0.4)
	before = me().global_position
	await ask("a", "tap", ["kick"])
	await expect("gosc kopie tak samo", func(): return before.z - me().global_position.z > 0.8, 2.0)
	await _until_up()


func _test_kick_ball() -> void:
	var balls: Array = main.world.items._items.values().filter(func(item: Item): return item is Ball)
	check(balls.size() == 2, "jedna pilka lezy we wsi, a druga na boisku")
	var ball: Ball = balls[0]
	check(await ask("a", "ball_at") != null, "gosc tez ja ma")
	await ask("a", "stand", [FAR, FAR + Vector3.FORWARD])
	await do_stand(Vector3(ball.global_position.x, 0.05, ball.global_position.z + 1.0), ball.global_position)
	var before := ball.global_position
	await do_tap("kick")
	await expect("pilka leci", func(): return before.z - ball.global_position.z > 3.0, 3.0)
	await _same_items("po kopnieciu pilki", ["a"])


func _test_kick_hen() -> void:
	var quests := _life().quests
	quests.book.take(&"hen", 0)
	quests.hen.place_at(GRASS)
	quests.send_quest(&"hen")
	await do_stand(GRASS + Vector3(0, 0, 1.0), GRASS)
	quests.hen.place_at(GRASS)
	await do_tap("kick")
	await expect("kura odlatuje", func(): return quests.hen.spot.distance_to(GRASS) > 4.0, 3.0)
	quests.hen_holder = a
	check(not quests.kick_hen(Vector3.FORWARD), "zlapanej nie da sie kopnac")
	_stick().trip(a)
	check(quests.hen_holder == 0, "a z rak przewroconego ucieka")
	await _until_up()


func _test_kick_can() -> void:
	var life := _life()
	# Mietek potrafi stanac przy puszce i ja zaslonic, a nowa puszka moze spasc akurat w trakcie.
	life.rival._walker.position = FAR + Vector3(4, 0, 0)
	life.rival._set_state(Rival.State.KNOCKED, 30.0)
	life._respawn_in = 30.0
	var from := -1
	var way := Vector3.ZERO
	# Puszka, za ktora jest wolne miejsce i do ktorej da sie podejsc. Sama, bo kopniak rusza tez sasiednie
	# i moglyby wpasc na jej miejsce.
	for i in life.spots.size():
		if life.spots[i] == &"" or life.spot_nodes[i].has_meta("event") or _has_neighbour(i):
			continue
		for turn in 8:
			way = Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0)
			var goal := _stick()._free_spot(life.spot_nodes[i].global_position, way, Slapstick.CAN_NEAR, 0.6)
			if goal >= 0 and _is_free(life.spot_nodes[i].global_position - way * 1.0):
				from = i
				break
		if from >= 0:
			break
	if not check(from >= 0, "jest puszka do kopania"):
		return
	var can := life.spot_nodes[from].global_position
	var before := life.spots.duplicate()
	await do_stand(can - way * 1.0 + Vector3.UP * 0.05, can)
	await do_tap("kick")
	await expect("puszka zmienia miejsce", func(): return life.spots != before and life.spots[from] == &"", 2.0)
	check(_count(life.spots) == _count(before), "ale zadna nie ginie")
	await _same_spots("i obaj widza ja w nowym miejscu")


func _has_neighbour(can: int) -> bool:
	var life := _life()
	for i in life.spots.size():
		if i != can and life.spots[i] != &"" and life.spot_nodes[i].global_position.distance_to(life.spot_nodes[can].global_position) < Slapstick.REACH * 2.0:
			return true
	return false


func _is_free(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.45
	query.shape = shape
	query.collision_mask = Item.LAYER_WORLD
	query.transform.origin = Vector3(at.x, at.y + 0.9, at.z)
	return me().get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _count(spots: Array) -> int:
	return spots.filter(func(kind: StringName): return kind != &"").size()


func _test_fall() -> void:
	await ask("a", "stand", [GRASS, GRASS + Vector3.FORWARD])
	await _until_up()
	_zul().empties = { &"can": 5 }
	check(_stick().trip(a), "gosc sie przewraca")
	check(not _stick().trip(a), "lezacy nie przewroci sie drugi raz")
	check(_life().is_busy(a), "i niczego innego teraz nie robi")
	check(_zul().empties_count() == 4, "gubi jedna puszke")
	await expect("sedzia widzi, ze lezy", func(): return _guest().is_fallen(), 1.0)
	await wait(0.2)
	check(await ask("a", "fallen") == true, "gosc tez")
	await _same_spots("zgubiona puszka lezy u obu w tym samym miejscu")
	var before := _guest().global_position
	await ask("a", "walk", [0.0, 0.4])
	check(_guest().global_position.distance_to(before) < 1.2, "lezac nie chodzi")
	await wait(1.6)
	check(not _guest().is_fallen() and await ask("a", "fallen") == false, "po dwoch sekundach stoi")
	check(not _stick().trip(a), "zaraz po wstaniu ma chwile spokoju")
	await _until_up()
	# Tym razem z pilka w rekach.
	var ball: Ball = main.world.items._items.values().filter(func(item: Item): return item is Ball)[0]
	await ask("a", "stand", [ball.global_position + Vector3(0, 0, 1.0), ball.global_position])
	await ask("a", "request", [ball.item_id])
	await expect("gosc trzyma pilke", func(): return ball.holder == a, 2.0)
	check(_stick().trip(a) and _zul().empties_count() == 3, "a potem znow moze upasc")
	await expect("i wypuszcza pilke z rak", func(): return ball.holder == 0, 2.0)
	await _until_up()


## W areszcie, bez przytomnosci i przy koszu nikt sie nie przewraca ani nie obrywa.
func _test_busy() -> void:
	_zul().jail_left = 20.0
	check(not _stick().trip(a), "w areszcie nikt sie nie przewraca")
	check(not _stick()._kick_player(_guest(), Vector3.FORWARD), "ani nie dostaje kopniaka")
	await wait(0.1)
	_stick().handle(a, _guest(), _zul(), { "a": "kick", "y": 0.0, "x": 0.0 })
	check(_stick()._kicks.is_empty(), "ani sam nie kopie")
	_zul().jail_left = 0.0
	_zul().blackout_left = 5.0
	check(not _stick().trip(a), "nieprzytomny juz lezy")
	_zul().blackout_left = 0.0
	_life().send_zul(a)


## Sedzia pcha wozek z nieprzytomnym gosciem.
func _test_cart() -> void:
	var life := _life()
	_mine().cart = true
	_mine().empties = {}
	_zul().empties = { &"can": 4 }
	_zul().blackout_left = 30.0
	life.send_zul(a)
	await do_stand(GRASS, GRASS + Vector3.FORWARD)
	life.broadcast({ "a": "haul", "v": a, "c": Net.local_id() })
	life.haul._left[a] = Haul.RIDE_SECONDS
	await wait(0.4)
	check(not _stick().trip(a) and not _stick()._kick_player(_guest(), Vector3.FORWARD), "pasazera wozka nikt nie przewroci")
	check(life.haul.rides.has(a), "i dalej jedzie")
	check(_stick().trip(Net.local_id()), "za to pchajacy moze upasc")
	check(not life.haul.rides.has(a), "a wtedy pasazer wypada")
	await wait(0.6)
	check(_guest().global_position.y < 0.5 and _guest().global_position.distance_to(me().global_position) < 5.0, "na trawe obok")
	check(_mine().cart and _zul().empties_count() == 4, "wozek i puszki kumpla zostaja")
	_mine().cart = false
	_zul().blackout_left = 0.0


func _mine() -> ZulState:
	return _life().local_zul()


## Nikt nie lezy i minal tez spokojny czas po wstaniu.
func _until_up() -> void:
	await until(func(): return [a, Net.local_id()].all(func(peer: int): return GameClock.now() > float(_stick()._down_until.get(peer, -INF)) + Slapstick.SAFE_SECONDS + 0.1), 6.0)


# --- Zlecenia -------------------------------------------------------------------

func do_fallen() -> bool:
	return me().is_fallen()


func do_ball_at() -> Variant:
	for item: Item in main.world.items._items.values():
		if item is Ball:
			return item.global_position
	return null
