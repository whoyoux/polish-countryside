extends "res://tests/game/life_test.gd"
## Klotnia o puszki na trzech kopiach gry: propozycja, odmowa, kosci i karty z tym samym wynikiem u wszystkich,
## oszukiwanie, falszywe oskarzenie, wyjscie w trakcie i noc. Uruchamia go tools/check.sh.

const TableGame := preload("res://scripts/dispute/table_game.gd")
const Dice := preload("res://scripts/dispute/dice.gd")
const Cards := preload("res://scripts/dispute/cards.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
## Pusta laka, daleko od puszek i Mietka. Stoja twarza w twarz.
const A_AT := Vector3(0, 0.05, 55)
const B_AT := Vector3(0, 0.05, 57)
const WATCH_AT := Vector3(4, 0.05, 56)
const FACE := Vector3(0, 1.45, 0)


func judge() -> void:
	label = "klotnia"
	await start_with_two()
	await do_ready()
	await _test_agreement()
	await _test_refusal()
	await _test_dice()
	await _test_cheating()
	await _test_cards()
	await _test_accusing()
	await _test_leaving()
	await _test_night()
	finish()


func _dispute() -> Dispute:
	return _life().dispute


func _zul(who: String) -> ZulState:
	return _life().zul_of(peer_named(who))


func _cans(who: String) -> int:
	return _zul(who).empties_count()


## "a" i "b" twarza w twarz z podana liczba puszek, sedzia patrzy z boku.
func _set_up(a_cans: int, b_cans: int) -> void:
	_dispute()._sulk.clear()
	for entry: Array in [["a", a_cans], ["b", b_cans]]:
		_zul(entry[0]).empties = { &"can": entry[1] } if entry[1] > 0 else {}
		_zul(entry[0]).promile = 1.0
		_life().send_zul(peer_named(entry[0]))
	do_stand(WATCH_AT, A_AT.lerp(B_AT, 0.5))
	ask("b", "stand", [B_AT, A_AT + FACE])
	await ask("a", "stand", [A_AT, B_AT + FACE])
	await wait(0.3)


## Zaczyna gre od razu, z pominieciem propozycji.
func _start(game: StringName, stake: int) -> TableGame:
	await _set_up(10, 10)
	_dispute().start(peer_named("a"), peer_named("b"), game, stake, 7)
	var table: Dictionary = _dispute()._host[peer_named("a")]
	return table.game


func _until_phase(game: TableGame, phase: TableGame.Phase) -> void:
	# Bez czekania na animacje.
	game.left = minf(game.left, 0.2)
	await expect("faza %s" % TableGame.Phase.keys()[phase], func(): return game.phase == phase, 3.0)
	await wait(0.25)


func _same_view(what: String) -> void:
	var mine := do_table()
	for who: String in ["a", "b"]:
		var theirs: Dictionary = await ask(who, "table")
		check(theirs.d == mine.d and theirs.w == mine.w and theirs.c == mine.c, "%s: %s widzi ten sam wynik %s" % [what, who, "" if theirs.d == mine.d else str([theirs, mine])])


func _done(game: TableGame) -> void:
	game.left = minf(game.left, 0.1)
	await expect("stol znika", func(): return _dispute().games.is_empty(), 2.0)
	await wait(0.2)
	check(await ask("b", "table") == {} and await ask("b", "hud") == false, "u wszystkich")


func _test_agreement() -> void:
	await _set_up(4, 9)
	check(String(await ask("a", "hints")).contains("Pokłóć się o puszki: b"), "twarza w twarz jest podpowiedz")
	await ask("a", "tap", ["interact"])
	check(await ask("a", "propose", [&"dice", 3]) == true, "otwiera sie wybor gry i stawki")
	await wait(0.3)
	check(_dispute().games.is_empty() and _cans("a") == 4, "bez zgody nie ma gry")
	check(await ask("b", "hud") == true and await ask("a", "hud") == true and not main.dispute_hud.is_shown(), "propozycje widza tylko oni dwaj")
	check(String(await ask("b", "hints")).contains("Dobra, gramy!"), "drugi moze sie zgodzic")
	await ask("b", "tap", ["interact"])
	await expect("i wtedy zaczyna sie gra", func(): return _dispute().games.size() == 1, 2.0)
	check(_cans("a") == 1 and _cans("b") == 6, "stawka lezy na stole")
	await wait(0.3)
	await _same_view("rzut")
	check(_dispute()._tables.size() == 1, "stol widac tez z boku")
	var at: Vector3 = main.world.player_of(peer_named("a")).global_position
	await ask("a", "walk", [0.0, 0.3])
	check(main.world.player_of(peer_named("a")).global_position.distance_to(at) < 0.3, "przy stole sie stoi")
	# Trzeci gracz nie moze sie wtracic.
	_zul(_my_name()).empties = { &"can": 5 }
	_life().request({ "a": "dispute", "o": peer_named("a"), "g": &"dice", "n": 1 })
	check(_dispute()._asks.is_empty(), "grajacych nikt nie zaczepia")
	var game: TableGame = _dispute()._host[peer_named("a")].game
	game.dice = [[6, 6, 6], [1, 1, 1]]
	await _until_phase(game, TableGame.Phase.CHOOSE)
	await _until_phase(game, TableGame.Phase.REVEAL)
	await _until_phase(game, TableGame.Phase.RESULT)
	check(_cans("a") == 7 and _cans("b") == 6, "zwyciezca bierze wszystko ze stolu")
	check(String(do_subtitle()).contains("a wygrywa kłótnię"), "ktos obok widzi, kto wygral")
	await _done(game)


func _test_refusal() -> void:
	await _set_up(5, 5)
	await ask("a", "ask_life", [{ "a": "dispute", "o": peer_named("b"), "g": &"cards", "n": 1 }])
	await expect("propozycja dochodzi", func(): return _dispute()._asks.has(peer_named("b")), 2.0)
	await wait(0.2)
	await ask("b", "tap", ["alt_use"])
	await expect("mozna odmowic", func(): return _dispute()._asks.is_empty(), 2.0)
	await wait(0.2)
	check(_cans("a") == 5 and _cans("b") == 5 and _dispute().games.is_empty(), "i nikt nic nie traci")
	check(String(await ask("a", "subtitle")).contains("Nie to nie"), "zaczepiajacy sie o tym dowiaduje")
	await ask("a", "ask_life", [{ "a": "dispute", "o": peer_named("b"), "g": &"cards", "n": 1 }])
	await wait(0.3)
	check(_dispute()._asks.is_empty(), "i nie moze od razu zapytac znowu")
	# Bzdurne prosby.
	await _set_up(2, 5)
	for bad: Array in [[&"dice", 3], [&"dice", 100], [&"dice", -1], [&"chess", 1]]:
		await ask("a", "ask_life", [{ "a": "dispute", "o": peer_named("b"), "g": bad[0], "n": bad[1] }])
	await ask("a", "ask_life", [{ "a": "dispute", "o": peer_named("a"), "g": &"dice", "n": 1 }])
	await ask("b", "ask_life", [{ "a": "dispute_yes" }])
	await ask("b", "ask_life", [{ "a": "dispute_act", "x": &"swap" }])
	await wait(0.3)
	check(_dispute()._asks.is_empty() and _dispute().games.is_empty(), "bezsensowne prosby nic nie robia")
	# Odejscie to tez odpowiedz.
	await ask("a", "ask_life", [{ "a": "dispute", "o": peer_named("b"), "g": &"dice", "n": 1 }])
	await expect("propozycja wisi", func(): return _dispute()._asks.size() == 1, 2.0)
	await ask("b", "stand", [B_AT + Vector3(0, 0, -20), A_AT])
	await expect("az ktos odejdzie", func(): return _dispute()._asks.is_empty(), 2.0)


func _test_dice() -> void:
	var game: Dice = await _start(&"dice", 5)
	game.dice = [[1, 2, 3], [5, 5, 5]]
	await _until_phase(game, TableGame.Phase.CHOOSE)
	await ask("a", "tap", ["interact"])
	await expect("ruch klawiszem", func(): return game.choices[0] == Dice.REROLL, 2.0)
	await wait(0.2)
	check((await ask("b", "table")).h[0] == &"ready" and do_table().h[0] == &"ready", "nikt nie wie, jaki")
	await ask("b", "tap", ["use"])
	await expect("gdy obaj wybrali, wszystko widac", func(): return game.phase == TableGame.Phase.REVEAL, 2.0)
	await wait(0.2)
	check(do_table().h == [Dice.REROLL, Dice.SWAP] and do_table().d[1] == [6, 5, 5], "takze podmieniona kosc")
	await _until_phase(game, TableGame.Phase.RESULT)
	await _same_view("kosci")
	var winner: String = ["a", "b"][game.winner]
	check(_cans(winner) == 15 and _cans("b" if winner == "a" else "a") == 5, "puszki zgadzaja sie z wynikiem")
	await _done(game)


func _test_cheating() -> void:
	var game: Dice = await _start(&"dice", 3)
	game.dice = [[1, 6, 6], [1, 1, 1]]
	await _until_phase(game, TableGame.Phase.CHOOSE)
	await ask("a", "tap", ["use"])
	await ask("b", "tap", ["alt_use"])
	await expect("oboje wybrali", func(): return game.phase == TableGame.Phase.REVEAL, 2.0)
	await _until_phase(game, TableGame.Phase.RESULT)
	check(game.caught == 0 and _cans("a") == 7 and _cans("b") == 13, "zlapany oszust przegrywa mimo lepszych kosci")
	await _same_view("oszustwo")
	await _done(game)


func _test_cards() -> void:
	var game: Cards = await _start(&"cards", 3)
	# Osiem i piec dobiera asa, wiec przesadza. Drugi staje na 19.
	game.hands = [[7, 4], [9, 8]]
	game._deck.append(0)
	await _until_phase(game, TableGame.Phase.CHOOSE)
	check((await ask("a", "table")).d == [[7, 4], [-1, -1]] and do_table().d == [[-1, -1], [-1, -1]], "kazdy widzi tylko swoje karty")
	await ask("a", "tap", ["interact"])
	await expect("dobiera karte", func(): return game.hands[0].size() == 3, 2.0)
	await ask("b", "tap", ["use"])
	await expect("i karty ida na stol", func(): return game.phase == TableGame.Phase.REVEAL, 2.0)
	await wait(0.2)
	await _same_view("karty")
	check((await ask("a", "table")).x == [Cards.ACCUSE, Cards.ACCEPT], "przegrywajacy moze sprawdzic rekaw")
	await ask("a", "tap", ["use"])
	await expect("albo uznac przegrana", func(): return game.phase == TableGame.Phase.RESULT, 2.0)
	# Wyplata idzie dopiero w kroku fizyki po koncu partii.
	await expect("i puszki zmieniaja wlasciciela", func(): return _cans("a") == 7 and _cans("b") == 13, 1.0)
	await _done(game)


func _test_accusing() -> void:
	var game: Cards = await _start(&"cards", 3)
	game.hands = [[9, 1], [9, 5]]
	await _until_phase(game, TableGame.Phase.CHOOSE)
	await ask("a", "tap", ["alt_use"])
	await ask("b", "tap", ["use"])
	await expect("karta z rekawa daje przewage", func(): return game.phase == TableGame.Phase.REVEAL and Cards.points(game.hands[0]) >= 19, 2.0)
	await wait(0.2)
	check(not (await ask("b", "table")).has("cheated") and (await ask("b", "table")).c == TableGame.NOBODY, "drugi o niej nie wie")
	await ask("b", "tap", ["interact"])
	await expect("ale moze sprawdzic", func(): return game.phase == TableGame.Phase.RESULT, 2.0)
	await expect("i oszust przegrywa", func(): return game.caught == 0 and _cans("b") == 13, 1.0)
	await _done(game)
	game = await _start(&"cards", 3)
	game.hands = [[9, 8], [9, 5]]
	await _until_phase(game, TableGame.Phase.CHOOSE)
	await ask("a", "tap", ["use"])
	await ask("b", "tap", ["use"])
	await expect("uczciwa wygrana", func(): return game.phase == TableGame.Phase.REVEAL, 2.0)
	await wait(0.2)
	await ask("b", "tap", ["interact"])
	await expect("falszywe oskarzenie", func(): return game.phase == TableGame.Phase.RESULT, 2.0)
	await expect("kosztuje dwie dodatkowe puszki", func(): return _cans("a") == 15 and _cans("b") == 5, 1.0)
	await _done(game)


func _test_leaving() -> void:
	var game: Dice = await _start(&"dice", 5)
	await _until_phase(game, TableGame.Phase.CHOOSE)
	await ask("b", "rejoin")
	await expect("jeden wychodzi w trakcie", func(): return peer_named("b") == 0, 3.0)
	await expect("drugi wygrywa walkowerem", func(): return game.phase == TableGame.Phase.RESULT and game.walkover, 2.0)
	check(_cans("a") == 15, "i bierze pule")
	await _done_alone(game)
	await expect("uciekinier wraca", func(): return peer_named("b") != 0, 10.0)
	await ask("b", "ready")
	await wait(0.7)
	check(_cans("b") == 5, "bez stawki")


func _done_alone(game: TableGame) -> void:
	game.left = 0.1
	await expect("stol znika", func(): return _dispute().games.is_empty(), 2.0)


## Gospodarz tez gra, a trzeci gracz wchodzi w trakcie.
func _test_night() -> void:
	await _set_up(10, 10)
	var host := _my_name()
	_zul(host).empties = { &"glass_bottle": 6 }
	_dispute().start(1, peer_named("a"), &"cards", 5, 7)
	var game: TableGame = _dispute()._host[1].game
	await _until_phase(game, TableGame.Phase.CHOOSE)
	check(main.dispute_hud.is_shown() and do_table().d[0].min() >= 0, "gospodarz widzi swoje karty")
	await tap("use")
	check(game.standing[0], "i gra klawiszami")
	await ask("b", "rejoin")
	await expect("widz wychodzi", func(): return peer_named("b") == 0, 3.0)
	await expect("i wraca", func(): return peer_named("b") != 0, 10.0)
	await ask("b", "ready")
	game.left = 10.0
	await wait(0.7)
	check((await ask("b", "table")).get("d", []) == [[-1, -1], [-1, -1]], "widzi stol z zakrytymi kartami")
	_life().day_cycle.host_night()
	await wait(0.3)
	check(_dispute().games.is_empty() and _cans(host) == 6 and _cans("a") == 10, "noca kazdy bierze swoje")
	check(await ask("b", "table") == {} and await ask("a", "table") == {}, "i stolu juz nie ma")


# --- Zlecenia -------------------------------------------------------------------

var _subtitle := ""


func do_ready() -> bool:
	var ready: bool = await super()
	if ready:
		_life().subtitle.connect(func(_who: String, text: String): _subtitle = tr(text))
	return ready


func do_subtitle() -> String:
	return _subtitle


func do_hints() -> String:
	return str(me().hints)


func do_hud() -> bool:
	return main.dispute_hud.is_shown()


func do_propose(game: StringName, stake: int) -> bool:
	var menu: DisputeMenu = main.dispute_menu
	if not menu.is_open:
		return false
	menu._game = game
	menu._stake = stake
	menu._propose()
	return not Player.menu_open


## Widok stolu bez uplywajacego czasu.
func do_table() -> Dictionary:
	for game: Dictionary in _dispute().games.values():
		var view: Dictionary = game.v.duplicate(true)
		view.erase("l")
		return view
	return {}
