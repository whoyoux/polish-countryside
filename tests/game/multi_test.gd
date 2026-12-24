extends "res://tests/game/test_base.gd"
## Testy na kilku kopiach gry naraz, polaczonych po IP. Kopia, ktora sprawdza (sedzia), sama uruchamia
## pozostale jako osobne procesy, zleca im czynnosci przez RPC i porownuje, co widzi kazda z nich.
## Zlecenia to metody "do_*" na koncu tego pliku.

## Procesy potomne koncza sie same po tylu sekundach, nawet gdy sedzia padnie.
const CHILD_LIFETIME := 100.0
## Bledy silnika, ktore nic nie psuja: brak GodotSteam na Linuksie (CI) i pakiet wyslany w chwili,
## gdy druga strona wlasnie sie rozlaczyla.
const HARMLESS: Array[String] = ["GDExtension", "gdextension", "Unable to send packet"]

var port := 0
var _folder := ""
var _children := {}
var _answers := {}
var _next_question := 1


func _ready() -> void:
	port = int(main.args.get("port", Net.DEFAULT_PORT))
	if not main.args.has("role"):
		# Folder na logi i ustawienia pozostalych kopii. Port rozroznia testy uruchomione naraz.
		_folder = OS.get_temp_dir().path_join("polish-countryside-test-%d" % port)
		DirAccess.make_dir_recursive_absolute(_folder)
		judge()
		return
	label = String(main.args.role)
	_folder = String(main.args.folder)
	get_tree().create_timer(CHILD_LIFETIME).timeout.connect(func(): get_tree().quit(1))
	# Komunikat z konca sesji zapisujemy do pliku, bo po rozlaczeniu nie ma juz jak go odeslac.
	Net.session_ended.connect(func(message: String):
		var file := FileAccess.open(_result_path(label), FileAccess.WRITE)
		file.store_string(message))
	if label == "host":
		main.menu.host_ip(port)
	else:
		main.menu.join_ip("127.0.0.1", port)


## Scenariusz sedziego, do nadpisania.
func judge() -> void:
	pass


# --- Procesy --------------------------------------------------------------------

func launch(role: String) -> void:
	DirAccess.remove_absolute(_result_path(role))
	var arguments := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--log-file", _folder.path_join(role + ".log"), "--", "--no-steam", "--lang=pl", "--test=" + String(main.args.test), "--role=" + role,
		"--name=" + role, "--port=%d" % port, "--folder=" + _folder, "--auto-ready", "--settings-path=" + _folder.path_join(role + ".cfg")])
	_children[role] = OS.create_process(OS.get_executable_path(), arguments)


func kill(role: String) -> void:
	OS.kill(int(_children[role]))
	_children[role] = 0


func _result_path(role: String) -> String:
	return _folder.path_join(role + ".txt")


## Komunikat, z ktorym kopia `role` wyladowala w menu, albo null, gdy jeszcze gra.
func ended_with(role: String) -> Variant:
	return FileAccess.get_file_as_string(_result_path(role)) if FileAccess.file_exists(_result_path(role)) else null


func finish() -> void:
	for role: String in _children:
		if int(_children[role]) != 0 and OS.is_process_running(int(_children[role])):
			OS.kill(int(_children[role]))
		# Bledy skryptow w pozostalych kopiach tez sa bledem testu.
		for line in FileAccess.get_file_as_string(_folder.path_join(role + ".log")).split("\n"):
			if line.contains("SCRIPT ERROR") or (line.begins_with("ERROR") and not HARMLESS.any(func(part: String): return line.contains(part))):
				check(false, "%s: %s" % [role, line])
	super()


# --- Zlecenia -------------------------------------------------------------------

func peer_named(player_name: String) -> int:
	for id: int in Net.players:
		if Net.players[id].name == player_name:
			return id
	return 0


## Wykonuje "do_<what>" u gracza i czeka na wynik. U sedziego dziala bez sieci.
func ask(who: String, what: String, params: Array = []) -> Variant:
	var id := peer_named(who)
	if id == Net.local_id():
		return await callv("do_" + what, params)
	var question := _next_question
	_next_question += 1
	_question.rpc_id(id, question, what, params)
	if not await until(func(): return _answers.has(question), 15.0):
		check(false, "%s odpowiada na \"%s\"" % [who, what])
		return null
	return _answers[question]


@rpc("any_peer", "reliable")
func _question(question: int, what: String, params: Array) -> void:
	var sender := multiplayer.get_remote_sender_id()
	var result: Variant = await callv("do_" + what, params)
	if Net.is_online():
		_answer.rpc_id(sender, question, result)


@rpc("any_peer", "reliable")
func _answer(question: int, result: Variant) -> void:
	_answers[question] = result


## Hostuje gre i czeka, az goscie "a" i "b" wejda do swiata.
func start_with_two() -> void:
	main.menu.host_ip(port)
	launch("a")
	launch("b")
	await expect("dwoch gosci w lobby, obaj gotowi", func(): return Net.players.size() == 3 and Net.can_start(), 20.0)
	Net.start_game()
	for who: String in ["a", "b"]:
		check(await ask(who, "ready") == true, "%s wszedl do gry" % who)
	if main.world.life != null:
		# Mietek nie moze okradac graczy w trakcie testow czego innego.
		main.world.life.rival.next_theft = INF
		main.world.life.residents.frozen = true
		main.world.life.dog.next_escape = INF


func _my_name() -> String:
	return String(Net.players[1].name)


func _name_of(peer: int) -> String:
	return String(Net.players[peer].name)


func _item(id: int) -> Item:
	return main.world.items.item_by_id(id)


## Kazda z kopii widzi te same przedmioty w tych samych rekach i miejscach.
func _same_items(what: String, others: Array) -> void:
	for who: String in [_my_name()] + others:
		var awake: Variant = await ask(who, "settle")
		if awake != null and not awake.is_empty():
			check(false, "%s: przedmioty u %s nie staja: %s" % [what, who, awake])
	# Ostatni stan idzie siecia, a inni pokazuja go z opoznieniem.
	await wait(0.5)
	var mine := do_state()
	var problems := PackedStringArray()
	for who: String in others:
		var theirs: Variant = await ask(who, "state")
		if theirs == null:
			continue
		if theirs.items.size() != mine.items.size():
			problems.append("%s ma %d przedmiotow zamiast %d" % [who, theirs.items.size(), mine.items.size()])
		for id: int in mine.items:
			if not theirs.items.has(id):
				problems.append("%s nie ma przedmiotu %d" % [who, id])
				continue
			if theirs.items[id][0] != mine.items[id][0]:
				problems.append("przedmiot %d u %s trzyma %d zamiast %d" % [id, who, theirs.items[id][0], mine.items[id][0]])
			elif mine.items[id][0] == 0 and (theirs.items[id][1] as Vector3).distance_to(mine.items[id][1]) > 0.03:
				problems.append("przedmiot %d u %s jest o %.2f m dalej" % [id, who, (theirs.items[id][1] as Vector3).distance_to(mine.items[id][1])])
	check(problems.is_empty(), "%s: wszyscy widza to samo %s" % [what, "" if problems.is_empty() else str(problems)])


func me() -> Player:
	return main.world.local_player() if main.world != null else null


func do_ready() -> bool:
	return await until(func(): return me() != null and me().is_on_floor(), 10.0)


## Co widzi ta kopia: przedmioty {numer: [kto trzyma, pozycja]} i gracze {peer: [pozycja, slot, trafienia]}.
func do_state() -> Dictionary:
	var items := {}
	for item: Item in main.world.items._items.values():
		items[item.item_id] = [item.holder, item.global_position]
	var players := {}
	for player: Player in main.world.players():
		players[player.peer_id] = [player.global_position, player.slot, player.hits_taken]
	return { "items": items, "players": players }


func do_stand(at: Vector3, look_at: Vector3) -> void:
	me().teleport(at)
	look_at_point(me(), look_at)
	await wait(0.2)


func do_walk(yaw: float, seconds: float) -> void:
	me().yaw = yaw
	press("move_forward")
	await wait(seconds)
	let_go("move_forward")


func do_tap(action: String) -> void:
	await tap(action)


## Prosba o przedmiot bez celowania. Dwie naraz sprawdzaja, czy gospodarz da go tylko jednemu.
func do_request(item_id: int) -> void:
	main.world.items.request_pick(main.world.items.item_by_id(item_id))


## Czeka, az zatrzymaja sie przedmioty, ktorych fizyke liczy ta kopia. Zwraca te, ktore dalej sie ruszaja.
## Przedmiot oparty o gracza (np. zostawiony na miejscu startu) stoi, ale nie zasypia. Wtedy liczy sie to,
## ze wyslal juz swoj koncowy stan.
func do_settle() -> Array:
	var moving := func() -> Array: return main.world.items._items.values().filter(func(i: Item): return i.simulating() and not i.sleeping and not i._rest_sent)
	# Musza stac przez chwile bez przerwy, bo w szczycie odbicia przedmiot tez prawie sie nie rusza.
	var moved_at := [Item.now()]
	await until(func():
		if not moving.call().is_empty():
			moved_at[0] = Item.now()
		return Item.now() - moved_at[0] > 0.3, 12.0)
	return moving.call().map(func(i: Item): return "%s w %s, %.3f m/s" % [i.name, i.global_position.snapped(Vector3.ONE * 0.001), i.linear_velocity.length()])


func do_rejoin() -> void:
	_rejoin.call_deferred()


func _rejoin() -> void:
	# Chwila na wyslanie odpowiedzi do sedziego, zanim polaczenie sie zamknie.
	await wait(0.3)
	Net.leave()
	await until(func(): return main.world == null)
	await wait(0.3)
	main.menu.join_ip("127.0.0.1", port)
