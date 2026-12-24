class_name SaveGame
extends RefCounted
## Zapisy gry na komputerze gospodarza: jeden plik na kazda rozgrywke, wiec nowa gra niczego nie kasuje.
## Tu sa tylko pliki. Co sie zapisuje, decyduja Life i moduly (LifeModule.saved()).
## Plik to suma kontrolna i slownik. Uszkodzony albo z innej wersji zapisu jest pomijany, ale zostaje na dysku.

const VERSION := 1
const DEFAULT_FOLDER := "user://saves"
const EXTENSION := "save"

## Testy i zrzuty nie moga ani czytac, ani tworzyc zapisow. Ustawia to main.gd.
static var enabled := true
## Plik, od ktorego zacznie sie nastepna gra. Pusty to nowa gra. Wybiera sie go w lobby.
static var chosen := ""


## Obok ustawien, wiec kopia gry z --settings-path ma tez wlasne zapisy.
static func folder() -> String:
	return DEFAULT_FOLDER if Settings.path == Settings.DEFAULT_PATH else Settings.path.get_basename() + "-saves"


static func new_path() -> String:
	return folder().path_join("%d-%04d.%s" % [int(Time.get_unix_time_from_system()), randi() % 10000, EXTENSION])


## Najnowsze na poczatku: [{ "path", "day", "names", "when" }].
static func latest(limit := 3) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not enabled or not DirAccess.dir_exists_absolute(folder()):
		return found
	for file in DirAccess.get_files_at(folder()):
		if file.get_extension() != EXTENSION:
			continue
		var path := folder().path_join(file)
		var data := read(path)
		if not data.is_empty():
			found.append({ "path": path, "day": int(data.day), "names": data.names, "when": int(data.when) })
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.when > y.when)
	return found.slice(0, limit)


## Domyslnie gra sie dalej w to, w co gralo sie ostatnio.
static func choose_latest() -> void:
	var saves := latest(1)
	chosen = "" if saves.is_empty() else String(saves[0].path)


## Pusty slownik, gdy pliku nie ma, jest uszkodzony albo z innej wersji.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ) if path != "" else null
	if file == null or file.get_length() < 33:
		return {}
	var sum := file.get_buffer(32).get_string_from_ascii()
	var bytes := file.get_buffer(file.get_length() - 32)
	if _sum_of(bytes) != sum:
		return {}
	var data: Variant = bytes_to_var(bytes)
	if not data is Dictionary or data.get("version") != VERSION or not data.has_all(["day", "names", "when", "players", "modules"]):
		return {}
	return data


## Najpierw do pliku obok, zeby zanik pradu w trakcie zapisu nie popsul poprzedniego.
static func write(path: String, data: Dictionary) -> bool:
	data.version = VERSION
	data.when = int(Time.get_unix_time_from_system())
	var bytes := var_to_bytes(data)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("Nie mozna zapisac gry: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_buffer(_sum_of(bytes).to_ascii_buffer())
	file.store_buffer(bytes)
	var good := file.get_error() == OK
	file.close()
	return good and DirAccess.rename_absolute(path + ".tmp", path) == OK


static func _sum_of(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_MD5)
	context.update(bytes)
	return context.finish().hex_encode()
