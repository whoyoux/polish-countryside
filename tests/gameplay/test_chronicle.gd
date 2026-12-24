extends SceneTree
## Kronika: liczenie uczynkow, tytuly i rekordy w pliku.
## godot --headless --path . --script res://tests/gameplay/test_chronicle.gd

const Rules := preload("res://scripts/gameplay/chronicle_rules.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")

var _failures := 0


func _initialize() -> void:
	_test_deeds()
	_test_titles()
	_test_random_crews()
	_test_records()
	print("chronicle: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _test_deeds() -> void:
	var zul := ZulState.new()
	zul.collect(&"can")
	zul.products = { &"harnol": 1, &"roll": 1 }
	zul.consume(&"harnol")
	zul.consume(&"roll")
	_check(zul.deeds == { "cans": 1, "drinks": 1 }, "puszka po wlasnym piwie to nie zbieractwo, a bulka to nie kolejka: %s" % zul.deeds)
	zul.promile = 3.95
	zul.products = { &"harnol": 1 }
	zul.consume(&"harnol")
	_check(zul.deeds.get("ditch", 0) == 1, "urwany film to row")
	zul.blackout_left = 0.0
	zul.flask_halves = 2
	zul.sleep_through_night()
	_check(zul.deeds.drinks == 4, "cala flaszka to dwie kolejki")
	zul.lock_up()
	_check(zul.deeds.get("jail", 0) == 1, "izba tez sie liczy")
	var copy := ZulState.new()
	copy.from_dict(zul.to_dict())
	_check(copy.deeds == zul.deeds and copy.game_deeds == zul.game_deeds, "uczynki ida z graczem")
	copy.deeds = {}
	copy.note_deed("cans", 2)
	_check(copy.deeds == { "cans": 2 } and copy.game_deeds.cans == 3 and zul.game_deeds.cans == 1, "dzien liczy sie osobno od calej gry")
	copy.reset()
	_check(copy.game_deeds.cans == 3, "zaczecie od nowa nie wymazuje kroniki")


func _test_titles() -> void:
	var rows := Rules.rows([
		{ "n": "Zenek", "s": { "cans": 40, "drinks": 5 } },
		{ "n": "Olo", "s": { "cans": 39 } },
		{ "n": "Wiesiek", "s": { "drinks": 4, "jail": 1 } },
	])
	var titles := _titles(rows)
	_check(titles["Zenek"] == "cans", "najlepszy zbieracz to Krol Kaucji")
	_check(Rules.IDLE.has(titles["Olo"]), "drugi zbieracz nie jest krolem")
	_check(titles["Wiesiek"] == "jail", "a kto siedzial, jest Gosciem Izby")
	_check(Rules.victims_of({ "stolen": 5, "from:Zenek": 2, "from:Olo": 3 }) == [["Olo", 3], ["Zenek", 2]], "wiadomo, czyje puszki")


## Kazdy ma dokladnie jeden tytul, inny niz pozostali, i jest najlepszy w tym, za co go dostal.
func _test_random_crews() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 2004
	for game in 500:
		var crew: Array = []
		for i in random.randi_range(1, 4):
			var deeds := {}
			for deed: String in Rules.TITLES:
				if random.randf() < 0.4:
					deeds[deed] = random.randi_range(1, 6)
			crew.append({ "n": "g%d" % i, "s": deeds })
		var rows := Rules.rows(crew)
		var titles := _titles(rows)
		var used := {}
		for title: String in titles.values():
			used[title] = true
		_check(rows.size() == crew.size() and used.size() == crew.size(), "po jednym innym tytule")
		_check(rows == Rules.rows(crew), "ten sam wynik za kazdym razem")
		for row: Dictionary in rows:
			if Rules.TITLES.has(row.t):
				_check(row.s[row.t] == crew.map(func(one: Dictionary) -> int: return one.s.get(row.t, 0)).max(), "tytul ma najlepszy")


func _titles(rows: Array) -> Dictionary:
	var found := {}
	for row: Dictionary in rows:
		found[row.n] = row.t
	return found


func _test_records() -> void:
	# Records uzywa autoloadu Settings, wiec laduje sie dopiero tutaj.
	var script: GDScript = load("res://scripts/gameplay/records.gd")
	var path := OS.get_temp_dir().path_join("polish-countryside-records-%d.cfg" % OS.get_process_id())
	var records: RefCounted = script.new()
	records.read(path)
	records.offer(1, Rules.rows([{ "n": "Zenek", "s": {} }]), Rules.rows([{ "n": "Zenek", "s": {} }]))
	records.write()
	_check(not FileAccess.file_exists(path), "gra bez uczynkow nie zapisuje niczego")
	var good := Rules.rows([{ "n": "Zenek", "s": { "cans": 30 } }, { "n": "Olo", "s": { "cans": 5, "ditch": 2 } }])
	records.offer(3, good, good)
	var worse := Rules.rows([{ "n": "Olo", "s": { "cans": 29, "ditch": 2 } }])
	records.offer(2, worse, worse)
	records.write()
	var copy: RefCounted = script.new()
	copy.read(path)
	_check(copy.best.cans == { "v": 30, "n": "Zenek", "d": 3 } and copy.best.ditch.d == 3, "zostaje najlepszy wynik, a remis go nie zmienia")
	_check(copy.longest == 3 and copy.last.d == 2 and copy.last.r == worse, "najdluzsza i ostatnia gra")
	DirAccess.remove_absolute(path)
	var settings := root.get_node("Settings")
	_check(settings.path == settings.DEFAULT_PATH or script.default_path() != script.PATH, "testy nie pisza po prawdziwych rekordach")
