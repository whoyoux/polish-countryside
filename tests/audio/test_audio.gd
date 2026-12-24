extends SceneTree
## Kazdy rodzaj dzwieku ma swoj plik, a muzyka miesci sie w limicie.

const MUSIC_LIMIT := 10 * 1024 * 1024
const LOOPS := ["wind_loop", "crickets_loop", "fridge_loop", "cart_loop"]

var _failed := 0


func _initialize() -> void:
	# Dopiero tutaj, bo skrypt testu kompiluje sie przed autoloadami.
	var game_sound: GDScript = load("res://scripts/core/game_sound.gd")
	for kind: String in game_sound.Kind:
		var value: int = game_sound.Kind[kind]
		_check(game_sound.FILES.has(value) and game_sound.LEVELS_DB.has(value), "%s ma plik i glosnosc" % kind)
		_check(ResourceLoader.exists("res://assets/sounds/game/%s_000.ogg" % game_sound.FILES.get(value, "")), "%s: plik istnieje" % kind)
	for file: String in LOOPS:
		_check(ResourceLoader.exists("res://assets/sounds/ambient/%s.ogg" % file), "jest petla %s" % file)
	var radio: GDScript = load("res://scripts/gameplay/radio.gd")
	for track: String in radio.SONGS.keys() + ["radio_ident", "radio_bed", "walk", "chase", "morning", "dry_morning", "game_over", "reward"]:
		_check(ResourceLoader.exists("res://assets/music/%s.ogg" % track), "jest utwor %s" % track)
	_test_radio(radio)
	var babble: GDScript = load("res://scripts/gameplay/babble.gd")
	for id: StringName in babble.VOICES:
		for i in babble.SYLLABLES:
			var file := "res://assets/sounds/voice/voice_%s_%03d.ogg" % [babble.VOICES[id][0], i]
			_check(ResourceLoader.exists(file), "%s: jest sylaba %s" % [id, file])
	var size := 0
	for file in DirAccess.get_files_at("res://assets/music"):
		if file.ends_with(".ogg"):
			size += FileAccess.open("res://assets/music/" + file, FileAccess.READ).get_length()
	_check(size > 0 and size < MUSIC_LIMIT, "muzyka miesci sie w limicie (%d KB)" % (size / 1024.0))
	quit(1 if _failed > 0 else 0)


## Ramowka jest taka sama za kazdym razem, nie ma dziur i miesci sie w niej kazda piosenka.
func _test_radio(radio: GDScript) -> void:
	for day in range(1, 8):
		var show: Array = radio.program(day, &"rain", 0, 600.0)
		_check(show == radio.program(day, &"rain", 0, 600.0), "dzien %d: u wszystkich ta sama ramowka" % day)
		var at := 0.0
		var songs := {}
		for item: Dictionary in show:
			_check(is_equal_approx(item.from, at), "dzien %d: bez dziur" % day)
			at += item.length
			if item.kind == "song":
				songs[item.file] = true
			for line: Array in item.get("lines", []):
				_check(line[1] <= item.length and not radio.text_of(line).contains("%"), "kwestia sie miesci: %s" % radio.text_of(line))
		_check(at >= 600.0 and songs.size() == radio.SONGS.size(), "dzien %d: audycji starcza na caly dzien i leci kazda piosenka (%d)" % [day, songs.size()])
		_check(show[1].lines[0][2] == radio.EVENT_NEWS[&"rain"][0], "najpierw o tym, co sie dzis dzieje")
		_check(radio.item_at(show, at + 1.0) == show[0], "po koncu od nowa")
	_check(radio.program(1, &"", 0, 600.0) != radio.program(2, &"", 0, 600.0), "jutro co innego")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("BLAD: ", what)
