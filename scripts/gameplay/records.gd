extends RefCounted
## Rekordy wsi na tym komputerze: najlepsze dni i ostatnia gra. Osobny plik obok ustawien, zeby przywrocenie
## domyslnych ustawien ich nie skasowalo.

const Rules := preload("res://scripts/gameplay/chronicle_rules.gd")

const PATH := "user://records.cfg"
## Uczynki, w ktorych bije sie rekordy jednego dnia.
const DEEDS: Array[String] = ["cans", "drinks", "ditch", "stolen", "jobs", "scrap"]

## Uczynek -> { "v": ile, "n": kto, "d": ktorego dnia gry }.
var best := {}
## Do ktorego dnia doszla najdluzsza gra.
var longest := 0
## Ostatnia gra: { "d": dzien, "r": wpisy z ChronicleRules.rows() } albo pusto.
var last := {}

var _path := ""
var _dirty := false


## Testy i zrzuty maja wlasne ustawienia (--settings-path), wiec i wlasne rekordy.
static func default_path() -> String:
	return PATH if Settings.path == Settings.DEFAULT_PATH else Settings.path.get_basename() + "-records.cfg"


func read(path: String) -> void:
	_path = path
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for deed in DEEDS:
		if file.has_section_key("best", deed):
			best[deed] = file.get_value("best", deed)
	longest = file.get_value("game", "longest", 0)
	last = file.get_value("game", "last", {})


func write() -> void:
	if not _dirty:
		return
	_dirty = false
	var file := ConfigFile.new()
	for deed: String in best:
		file.set_value("best", deed, best[deed])
	file.set_value("game", "longest", longest)
	file.set_value("game", "last", last)
	var error := file.save(_path)
	if error != OK:
		push_error("Nie mozna zapisac rekordow: %s" % error_string(error))


## Wpisy z jednego dnia i z calej gry. Te same mozna podac wiele razy.
func offer(day: int, today: Array, game: Array) -> void:
	# Gra, w ktorej nikt nic nie zrobil, nie zaslania poprzedniej.
	if game.all(func(row: Dictionary) -> bool: return Rules.score_of(row.s) == 0.0):
		return
	_dirty = true
	longest = maxi(longest, day)
	last = { "d": day, "r": game }
	for row: Dictionary in today:
		for deed in DEEDS:
			var amount := int(row.s.get(deed, 0))
			if amount > int(best.get(deed, {}).get("v", 0)):
				best[deed] = { "v": amount, "n": row.n, "d": day }
