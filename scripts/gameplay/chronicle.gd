class_name Chronicle
extends LifeModule
## Kronika wsi: kto ile zebral, wypil, ile razy lezal w rowie i komu zabral puszki. Uczynki sa w stanie gracza
## (ZulState.deeds), a tytuly rozdaje gospodarz, wiec wszyscy widza to samo. Zasady sa w ChronicleRules,
## strona w gazetce w FrontPage, a rekordy na tym komputerze zapisuje Records.
## Wiadomosc "chronicle": dzien "d", wpisy z tego dnia "t" i z calej gry "g". Rano ma "m", a po ostatnim dniu
## przed wyborami takze "w" (na stronie jest wtedy cala gra).

const Rules := preload("res://scripts/gameplay/chronicle_rules.gd")
const Records := preload("res://scripts/gameplay/records.gd")
const SEND_SECONDS := 5.0

## Rano: strona do gazetki.
signal published(rows: Array, day: int, whole_game: bool)

## Wpisy z calej gry, jak z ChronicleRules.rows().
var game_rows: Array = []

var _records := Records.new()
var _send_in := 0.0


func _ready() -> void:
	_records.read(Records.default_path())


func _exit_tree() -> void:
	_records.write()


# --- Gospodarz ----------------------------------------------------------------

func host_tick(delta: float) -> void:
	_send_in -= delta
	if _send_in <= 0.0:
		_send_in = SEND_SECONDS
		life.broadcast(_message(life.day))


## Wola to DayCycle, gdy nowy dzien juz sie zaczal.
func host_morning() -> void:
	var ended := life.day - 1
	var page := _message(ended)
	page.m = true
	page.w = ended % Finale.DAYS == 0
	life.broadcast(page)
	for zul: ZulState in life.zuls.values():
		zul.deeds = {}
	# Kto wyszedl, tez zaczyna nowy dzien z czysta kartka.
	for gone: Dictionary in life._left.values():
		gone.zul.deeds = {}


## Zlodziej zabral komus puszki.
func host_stolen(thief: int, victim: int, count: int) -> void:
	life.zul_of(thief).note_deed("stolen", count)
	life.zul_of(thief).note_deed(Rules.FROM + _name_of(victim), count)


func _message(day: int) -> Dictionary:
	var today: Array = []
	var game: Array = []
	for peer: int in life.zuls:
		today.append({ "n": _name_of(peer), "s": life.zul_of(peer).deeds })
		game.append({ "n": _name_of(peer), "s": life.zul_of(peer).game_deeds })
	return { "a": "chronicle", "d": day, "t": Rules.rows(today), "g": Rules.rows(game) }


func _name_of(peer: int) -> String:
	return String(Net.players.get(peer, {}).get("name", "?"))


# --- U wszystkich -------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [_message(life.day)]


func apply(message: Dictionary) -> void:
	if String(message.a) != "chronicle":
		return
	game_rows = message.g
	_records.offer(int(message.d), message.t, message.g)
	if message.has("m"):
		_records.write()
		published.emit(message.g if message.w else message.t, int(message.d), bool(message.w))
