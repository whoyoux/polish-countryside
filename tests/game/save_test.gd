extends "res://tests/game/life_test.gd"
## Zapis gry: ekipa wychodzi i wraca do tego samego, a zepsuty plik niczego nie psuje. Uruchamia go tools/check.sh.

const QuestLog := preload("res://scripts/quests/quest_log.gd")


func judge() -> void:
	label = "zapis"
	_clear()
	SaveGame.enabled = true
	await _test_short_game()
	await _test_round_trip()
	await _test_new_game()
	_test_broken_files()
	_clear()
	finish()


## Zapisy z poprzedniego uruchomienia tego testu.
func _clear() -> void:
	if DirAccess.dir_exists_absolute(SaveGame.folder()):
		for file in DirAccess.get_files_at(SaveGame.folder()):
			DirAccess.remove_absolute(SaveGame.folder().path_join(file))


func _start() -> void:
	main.menu.host_ip(port)
	await wait(0.2)


func _play() -> void:
	Net.start_game()
	await until(func(): return me() != null, 10.0)
	await wait(0.3)


func _quit() -> void:
	Net.leave()
	await until(func(): return main.world == null)
	await wait(0.3)


func _test_short_game() -> void:
	await _start()
	await _play()
	await _quit()
	check(SaveGame.latest().is_empty(), "gra na chwile nie zostawia zapisu")


func _test_round_trip() -> void:
	await _start()
	await _play()
	var life := _life()
	var zul := life.local_zul()
	life.day = 5
	life.day_cycle.time = 222.0
	zul.money = 4321
	zul.debt = 900
	zul.debt_due = 6
	zul.cart = true
	zul.cart_gear = { &"grease": true }
	zul.products = { &"harnol": 2 }
	zul.opinion = { &"jadzia": -2 }
	zul.blackout_left = 9.0
	zul.note_deed("cans", 7)
	life.day_cycle.crew.join(1)
	life.day_cycle.crew.fund = 700
	# Kumpel, ktory wyszedl wczesniej. Zapis nie zna jeszcze ktorejs z nowych rzeczy.
	var friend := zul.to_dict()
	friend.money = 55
	friend.erase("scratch_card")
	life._left["name:Stefan"] = { "name": "Stefan", "zul": friend, "crew": true }
	life.den.paid = { &"mattress": int(Den.GEAR[&"mattress"]["price"]) }
	life.den.empties = { &"can": 12 }
	life.tractor.apply({ "a": "tractor", "n": 2, "r": [0, 0, 0, 0], "e": false })
	life.rival.cans = 3
	life.finale.crew_sold(8)
	life.race.record = 12.5
	life.quests.book.take(&"posters")
	life.events.start(DayEvents.DayEvent.PROMO)
	var promo := life.events.today.product
	await _quit()
	var saves := SaveGame.latest()
	check(saves.size() == 1 and saves[0].day == 5 and saves[0].names.has("Stefan"), "wyjscie zapisuje gre")
	await _start()
	check(SaveGame.chosen == saves[0].path, "lobby samo wybiera ostatni zapis")
	await _play()
	life = _life()
	zul = life.local_zul()
	check(life.day == 5 and life.day_cycle.time > 221.0 and life.day_cycle.time < 225.0, "wraca dzien i godzina")
	check(zul.money == 4321 and zul.debt == 900 and zul.cart and zul.cart_gear.has(&"grease") and zul.products.get(&"harnol", 0) == 2, "kasa, dlug, wozek i zakupy")
	check(zul.opinion.get(&"jadzia", 0) == -2 and zul.game_deeds.get("cans", 0) == 7, "opinia i kronika")
	check(not zul.is_passed_out(), "ale nikt nie lezy po wczytaniu")
	check(life.day_cycle.crew.members.has(1) and life.day_cycle.crew.fund == 700, "wspolna kasa")
	check(life.den.has(&"mattress") and life.den.stash_count() == 12 and life.tractor.parts == 2, "melina i czesci Ursusa")
	check(life.rival.cans >= 3 and life.finale.crew_cans == 8 and life.race.record == 12.5, "Mietek, lawka i rekord (%d, %d, %.1f)" % [life.rival.cans, life.finale.crew_cans, life.race.record])
	check(life.quests.book.stage_of(&"posters") == QuestLog.Stage.ACTIVE, "wzieta fucha")
	check(life.events.today.id == DayEvents.DayEvent.PROMO and life.events.today.product == promo, "i promocja dnia")
	Net.players[2] = { "name": "Stefan", "steam_id": 0, "ready": true, "slot": 1 }
	life._on_players_changed()
	check(life.zul_of(2).money == 55 and life.zul_of(2).scratch_card.is_empty() and life.day_cycle.crew.members.has(2), "kumpel po powrocie ma swoje rzeczy")
	Net.players.erase(2)
	life._on_players_changed()
	life.day_cycle.host_night()
	await wait(0.2)
	check(SaveGame.latest().size() == 1 and SaveGame.latest()[0].day == 6, "rano zapis jest nadpisany")
	await _quit()


func _test_new_game() -> void:
	await _start()
	SaveGame.chosen = ""
	await _play()
	check(_life().day == 1 and _life().local_zul().money == 0, "nowa gra zaczyna od zera")
	_life().day = 2
	await _quit()
	check(SaveGame.latest().size() == 2, "i ma osobny zapis")


func _test_broken_files() -> void:
	var good: String = SaveGame.latest()[0].path
	var bytes := FileAccess.get_file_as_bytes(good)
	for size: int in [0, 10, 33, bytes.size() - 5]:
		var file := FileAccess.open(good, FileAccess.WRITE)
		file.store_buffer(bytes.slice(0, size))
		file.close()
		check(SaveGame.read(good).is_empty(), "uciety zapis (%d B) jest pomijany" % size)
	SaveGame.write(good, { "day": 1 })
	check(SaveGame.read(good).is_empty() and SaveGame.latest().size() == 1, "niepelny tez, a drugi dalej dziala")
