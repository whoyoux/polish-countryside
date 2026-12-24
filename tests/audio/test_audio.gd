extends SceneTree
## Kazdy rodzaj dzwieku ma swoj plik, a muzyka miesci sie w limicie.

const MUSIC_LIMIT := 10 * 1024 * 1024
const LOOPS := ["wind_loop", "crickets_loop", "fridge_loop", "cart_loop"]

var _failed := 0


func _initialize() -> void:
	# Dopiero tutaj, bo skrypt testu kompiluje sie przed autoloadami.
	var game_sound: GDScript = load("res://scripts/core/game_sound.gd")
	var life_music: GDScript = load("res://scripts/gameplay/life_music.gd")
	for kind: String in game_sound.Kind:
		var value: int = game_sound.Kind[kind]
		_check(game_sound.FILES.has(value) and game_sound.LEVELS_DB.has(value), "%s ma plik i glosnosc" % kind)
		_check(ResourceLoader.exists("res://assets/sounds/game/%s_000.ogg" % game_sound.FILES.get(value, "")), "%s: plik istnieje" % kind)
	for file: String in LOOPS:
		_check(ResourceLoader.exists("res://assets/sounds/ambient/%s.ogg" % file), "jest petla %s" % file)
	for track: String in life_music.RADIO + ["walk", "chase", "morning", "dry_morning", "game_over", "reward"]:
		_check(ResourceLoader.exists("res://assets/music/%s.ogg" % track), "jest utwor %s" % track)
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


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("BLAD: ", what)
