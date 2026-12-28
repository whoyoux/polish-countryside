extends "res://tests/game/living_test.gd"
## Zdjecia do gazetki na dwoch kopiach gry: kazda robi wlasne, a na pierwszej stronie jest to samo.
## Uruchamia go tools/check.sh.

const GRASS := Vector3(-14, 0.05, 45)


func judge() -> void:
	label = "zdjecia"
	await _start_with_one()
	await _test_moments()
	await _test_chase()
	_test_files()
	await _test_paper()
	finish()


func _test_moments() -> void:
	var life := _life()
	check(life.photos.best_of(life.day).is_empty(), "bez wyglupow nie ma zdjecia")
	await ask("a", "stand", [GRASS, GRASS + Vector3(0, 1, -9)])
	await do_stand(GRASS + Vector3(1.5, 0, 0), GRASS)
	await wait(0.4)
	check(life.slapstick.trip(a), "gosc sie przewraca")
	await expect("jest zdjecie wywrotki", func(): return life.photos.best_of(1).get("kind") == &"fall", 2.0)
	check(String(life.photos.best_of(1).get("text", "")).contains("W tle: " + _my_name()), "z podpisem i kumplem w tle")
	await wait(Player.FALL_SECONDS + Slapstick.SAFE_SECONDS + 0.5)
	life.slapstick.throw(a, Vector3(9, 6, 0))
	await expect("lot jest lepszy i go zastepuje", func(): return life.photos.best_of(1).get("kind") == &"hurl", 2.0)
	await wait(0.3)
	check(await ask("a", "photo", [1]) == do_photo(1), "gosc ma to samo zdjecie")
	life.photos._next_at = 0.0
	life.photos.host_take(&"hurl", a)
	check(life.photos._taken.size() == 2, "ta sama chwila nie powtarza sie jednego dnia")


func _test_chase() -> void:
	var life := _life()
	life.photos._next_at = 0.0
	life.photos.host_take(&"chase", a)
	check(not life.photos._taken.has("chase:%d" % a), "kogo nikt nie goni, ten nie ucieka na zdjeciu")
	var officer := life.officer
	officer._walker.position = life.world.player_of(a).global_position + Vector3(9, 0, 0)
	officer._last_seen = life.world.player_of(a).global_position
	officer._chase_left = 9.0
	officer._set_state(Officer.State.CHASE, a)
	await expect("poscig tez trafia do aparatu", func(): return life.photos._taken.has("chase:%d" % a), 3.0)
	officer._set_state(Officer.State.PATROL, 0, 600.0)


## W grze kazde zdjecie laduje w folderze, w testach zwykle nie.
func _test_files() -> void:
	var photos := _life().photos
	check(not DirAccess.dir_exists_absolute(Photos.folder()), "testy nie zostawiaja zdjec")
	Photos.keeps_files = true
	photos._next_at = 0.0
	photos.host_take(&"blackout", a)
	Photos.keeps_files = false
	photos._finish_saving()
	var files := DirAccess.get_files_at(Photos.folder())
	check(files.size() == 1 and files[0].ends_with("-blackout.jpg"), "zdjecie jest w folderze: %s" % str(files))
	if files.size() == 1:
		var path := Photos.folder().path_join(files[0])
		check(Image.load_from_file(path).get_size() == Photos.SIZE, "i da sie je otworzyc")
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(Photos.folder())


func _test_paper() -> void:
	var life := _life()
	var yesterday: Array = do_photo(1)
	life.day_cycle.host_night()
	await wait(0.4)
	check(await ask("a", "front_photo") == [true, yesterday[1]], "gosc widzi je rano na pierwszej stronie")
	check(do_front_photo() == [true, yesterday[1]], "gospodarz tez")
	check(life.photos._taken.is_empty(), "nowy dzien, nowe zdjecia")
	life.day_cycle.host_night()
	await wait(0.4)
	check((await ask("a", "front_photo"))[0] == false and not life.photos.best.has(1), "po spokojnym dniu zdjecia nie ma, a stare znika z pamieci")


func do_photo(day: int) -> Array:
	var photo := _life().photos.best_of(day)
	return [photo.get("kind"), photo.get("text")]


func do_front_photo() -> Array:
	return [main.front_page._photo_side.visible, main.front_page._photo_text.text]
