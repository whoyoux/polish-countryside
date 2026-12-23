extends "res://tests/game/test_base.gd"
## Test jednej kopii gry: ekrany menu, zapis ustawien, ruch, przedmioty, pauza i powrot do menu.
## Uruchamia go tools/check.sh (parametr --test=solo).


func _ready() -> void:
	label = "solo"
	_run()


func _run() -> void:
	await _test_menu()
	await _test_settings()
	_test_translations()
	await _start_game()
	await _test_movement()
	await _test_items()
	await _test_pause()
	await _test_leaving()
	finish()


func _texts(root: Node) -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in root.find_children("*", "", true, false):
		if node is Label or node is Button:
			found.append(String(node.get("text")))
	return found


func _button(root: Node, text: String) -> Button:
	for node: Button in root.find_children("*", "Button", true, false):
		if node.text == text and node.is_visible_in_tree() and not node.is_queued_for_deletion():
			return node
	return null


func _click(root: Node, text: String) -> void:
	var button := _button(root, text)
	if check(button != null and not button.disabled, "jest przycisk \"%s\"" % text):
		button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame


# --- Menu -----------------------------------------------------------------------

func _test_menu() -> void:
	var menu: MainMenu = main.menu
	check(_texts(menu).has("Hostuj"), "menu glowne pokazuje gre po IP")
	menu._show(MainMenu.Screen.BROWSER)
	await get_tree().process_frame
	check(_texts(menu).has("Publiczne gry"), "ekran publicznych gier")
	menu._show(MainMenu.Screen.CONNECTING)
	await get_tree().process_frame
	await _click(menu, "Anuluj")
	check(_texts(menu).has("Hostuj"), "anulowanie laczenia wraca do menu")
	var credits := menu.show_credits()
	credits._show_full_licenses()
	await get_tree().process_frame
	check(FileAccess.file_exists("res://assets/fonts/OFL.txt"), "jest tekst licencji czcionki")
	await _click(menu, "Gotowe")
	check(not is_instance_valid(credits) or credits.is_queued_for_deletion(), "ekran tworcow sie zamyka")


func _test_settings() -> void:
	var menu: MainMenu = main.menu
	menu.show_settings()
	await get_tree().process_frame
	for tab: String in ["Dźwięk", "Sterowanie", "Klawisze", "Grafika"]:
		await _click(menu, tab)
		check(menu.find_children("*", "SettingsPanel", true, false).size() == 1, "zakladka ustawien: %s" % tab)
		await _click(menu, "Przywróć domyślne")
	await _click(menu, "Gotowe")

	Settings.set_value("fov", 95.0)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	Settings.assign_keybind("jump", key)
	Settings.save()
	var saved := ConfigFile.new()
	saved.load(Settings.path)
	check(saved.get_value(Settings.SECTION, "fov", 0.0) == 95.0, "zmiana ustawienia trafia do pliku")
	Keybinds.load_from(saved)
	check(Keybinds.code_of("jump") == "key:%d" % KEY_K, "zmieniony klawisz wczytuje sie z pliku")
	# Klawisz zajety przez inna akcje zamienia sie miejscami.
	key.physical_keycode = KEY_E
	Settings.assign_keybind("jump", key)
	check(Keybinds.code_of("jump") == "key:%d" % KEY_E and Keybinds.code_of("interact") == "key:%d" % KEY_K, "zajety klawisz zamienia sie miejscami")
	Settings.reset_keybinds()
	check(Keybinds.code_of("jump") == "key:%d" % KEY_SPACE and Keybinds.code_of("interact") == "key:%d" % KEY_E, "przywrocenie domyslnych klawiszy")
	Settings.set_value("fov", Settings.default_of("fov"))


## Kazdy polski tekst z kodu musi miec wpis w translations/en.po. Szukamy napisow z polskimi literami
## we wszystkich skryptach, poza komentarzami i komunikatami dla programisty.
func _test_translations() -> void:
	var english := load("res://translations/en.po") as Translation
	var missing := PackedStringArray()
	var strings := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var amount := RegEx.create_from_string(" zł(?![a-ząćęłńóśźż])")
	var polish := RegEx.create_from_string("[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]")
	for path in _scripts("res://scripts"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var code := line.strip_edges()
			if code.begins_with("#") or code.begins_with("print(") or code.begins_with("push_error("):
				continue
			for found in strings.search_all(code):
				# Kwota ("12,50 zł") wyglada tak samo w obu jezykach.
				var text := amount.sub(found.get_string(1).replace("\\n", "\n"), "", true)
				if text == "zł":
					continue
				# Nazwa jezyka jest celowo w dwoch jezykach naraz.
				if polish.search(text) != null and not text.begins_with("Język /") and english.get_message(text).is_empty() and not missing.has(text):
					missing.append(text)
	check(missing.is_empty(), "wszystkie teksty maja angielskie tlumaczenie %s" % ("" if missing.is_empty() else str(missing)))


func _scripts(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		if sub != "tests":
			found.append_array(_scripts(folder.path_join(sub)))
	return found


# --- Gra ------------------------------------------------------------------------

func _start_game() -> void:
	main.menu.host_ip(int(main.args.get("port", Net.DEFAULT_PORT)))
	await get_tree().process_frame
	check(_texts(main.menu).has("Lobby"), "ekran lobby po hostowaniu")
	await _click(main.menu, "Start")
	await expect("swiat gry powstal", func(): return main.world != null and main.world.local_player() != null)
	await expect("gracz stoi na ziemi", func(): return _me().is_on_floor())


func _me() -> Player:
	return main.world.local_player()


func _test_movement() -> void:
	var me := _me()
	me.yaw = 0.0
	var from := me.global_position
	press("move_forward")
	press("move_right")
	await wait(0.6)
	var speed := Vector2(me.velocity.x, me.velocity.z)
	check(absf(speed.length() - Player.SPEED) < 0.1, "po skosie idzie tak samo szybko jak prosto (%.2f m/s)" % speed.length())
	let_go("move_right")
	let_go("move_forward")
	check(me.global_position.distance_to(from) > 1.0, "gracz idzie")
	await expect("gracz sie zatrzymuje", func(): return Vector2(me.velocity.x, me.velocity.z).length() < 0.01)

	me.teleport(Vector3(0, 0.05, 8))
	press("move_forward")
	press("sprint")
	await wait(0.6)
	check(me.velocity.length() > Player.SPEED * 1.3 and me.stamina < Player.STAMINA_MAX, "sprint jest szybszy i zuzywa pasek")
	let_go("sprint")
	let_go("move_forward")
	await wait(0.3)

	var ground := me.global_position.y
	press("jump")
	await expect("skok", func(): return me.global_position.y > ground + 0.8, 1.0)
	let_go("jump")
	await expect("ladowanie", func(): return me.is_on_floor(), 2.0)

	# Pod belka mozna przejsc tylko w kucki, a wstac dopiero za nia.
	me.teleport(Vector3(Field.BEAM.x, 0.05, Field.BEAM.z))
	press("crouch")
	await wait(0.3)
	me.teleport(Vector3(Field.BEAM.x, 0.05, Field.BEAM.z))
	let_go("crouch")
	await wait(0.4)
	check(me.crouching, "pod belka gracz nie wstaje")
	me.teleport(Vector3(0, 0.05, 8))
	await expect("na otwartej przestrzeni wstaje", func(): return not me.crouching, 1.0)

	Settings.set_value("toggle_crouch", true)
	await tap("crouch")
	await wait(0.2)
	check(me.crouching, "przelaczane kucanie wlacza sie jednym klawiszem")
	await tap("crouch")
	await wait(0.2)
	check(not me.crouching, "i tak samo wylacza")
	Settings.set_value("toggle_crouch", false)

	# Przez plot i sciane za nim nie da sie przejsc ani przeskoczyc.
	me.teleport(Vector3(0, 0.05, Field.HALF - 1.0))
	me.yaw = PI
	press("move_forward")
	press("jump")
	await wait(1.2)
	let_go("jump")
	let_go("move_forward")
	check(me.global_position.z < Field.HALF, "plot zatrzymuje gracza")

	me.teleport(Vector3(200, -15, 0))
	await expect("po wypadnieciu ze swiata wraca na start", func(): return me.global_position.distance_to(me.spawn_point) < 1.0, 4.0)


func _test_items() -> void:
	var me := _me()
	var items: Items = main.world.items
	check(items.count() == Field.ITEMS.size(), "sa wszystkie przedmioty startowe")
	await expect("przedmioty staja i zasypiaja", func(): return items._items.values().all(func(i: Item): return i.sleeping), 6.0)
	for item: Item in items._items.values():
		var start := item.spawn_transform.origin
		if item.global_position.distance_to(start) > 0.1:
			check(false, "%s zostal na miejscu startowym (przesunal sie o %.2f m)" % [item.name, item.global_position.distance_to(start)])

	var crate := items.item_by_id(1)
	me.teleport(Vector3(crate.global_position.x, 0.05, Field.TABLE.z + 1.2))
	look_at_point(me, crate.aim_center())
	await expect("gracz widzi skrzynke", func(): return me.focus == crate, 1.0)
	check(me.hints.size() == 1 and String(me.hints[0][1]).contains("skrzynkę"), "podpowiedz podniesienia")
	await tap("interact")
	await expect("skrzynka w rekach", func(): return crate.holder == 1, 1.0)
	await wait(0.2)
	check(crate.global_position.distance_to(me.camera.global_position) < 1.2, "trzymana skrzynka jest przed kamera")

	# Odstawienie na stol w innym miejscu.
	var spot := Vector3(-1.2, Field.TABLE.y, Field.TABLE.z + 0.3)
	look_at_point(me, spot)
	await wait(0.1)
	await tap("interact")
	await wait(0.6)
	check(crate.holder == 0 and absf(crate.global_position.y - Field.TABLE.y - crate.bottom) < 0.05, "skrzynka stoi na stole")
	check(Vector2(crate.global_position.x - spot.x, crate.global_position.z - spot.z).length() < 0.2, "tam, gdzie patrzyl gracz")

	look_at_point(me, crate.aim_center())
	await wait(0.1)
	await tap("interact")
	await until(func(): return crate.holder == 1, 1.0)
	me.teleport(Vector3(0, 0.05, 6))
	me.yaw = PI / 2.0
	me.pitch = 0.2
	await wait(0.1)
	var thrown_from := me.global_position
	await tap("alt_use")
	await wait(0.4)
	check(crate.holder == 0 and crate.linear_velocity.length() > 5.0, "rzut nadaje predkosc")
	await expect("rzucona skrzynka sie zatrzymuje", func(): return crate.sleeping, 12.0)
	check(crate.global_position.distance_to(thrown_from) > 5.0 and crate.global_position.y > -0.1, "skrzynka doleciala daleko i nie przebila ziemi")
	check(absf(crate.global_position.x) < Field.HALF and absf(crate.global_position.z) < Field.HALF, "i zostala na lace")
	check(me.hits_taken == 0, "rzucajacy nie obrywa wlasna skrzynka")

	crate.global_position = Vector3(300, -30, 0)
	crate.sleeping = false
	await expect("przedmiot spoza swiata wraca na miejsce", func(): return crate.global_position.distance_to(crate.spawn_transform.origin) < 0.5, 3.0)


func _test_pause() -> void:
	var pause: PauseMenu = main.pause
	await tap("pause")
	check(pause.is_open and get_tree().paused and GameClock.is_paused(), "Esc w pojedynke zatrzymuje gre")
	var clock := GameClock.now()
	await wait(0.4)
	check(is_equal_approx(GameClock.now(), clock), "zegar gry stoi")
	await _click(pause, "Ustawienia")
	check(pause.find_children("*", "SettingsPanel", true, false).size() == 1, "ustawienia w pauzie")
	await _click(pause, "Gotowe")
	await tap("pause")
	check(not pause.is_open and not get_tree().paused and not GameClock.is_paused(), "Esc wznawia gre")
	check(GameClock.now() - clock < 0.3, "czas pauzy sie nie liczy")


func _test_leaving() -> void:
	await tap("pause")
	await _click(main.pause, "Wyjdź do menu")
	await expect("powrot do menu", func(): return main.world == null and main.menu.visible, 2.0)
	check(not get_tree().paused and not GameClock.is_paused() and not Player.menu_open, "po wyjsciu z pauzy nic nie zostaje zatrzymane")
	check(not Net.is_online() and Net.players.is_empty(), "sesja jest zamknieta")
	main.menu.host_ip(int(main.args.get("port", Net.DEFAULT_PORT)))
	await get_tree().process_frame
	Net.start_game()
	await expect("druga gra po powrocie do menu", func(): return main.world != null and main.world.local_player() != null)
	Net.leave()
	await wait(0.2)
