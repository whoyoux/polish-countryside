extends Node
## Muzyka: jeden utwor naraz, z lagodnym przejsciem do nastepnego, i dzingle ponad nim.
## Utwory powstaja w tools/audio/songs.py. O tym, co gra we wsi, decyduje LifeMusic.

const FOLDER := "res://assets/music/%s.ogg"
const FADE_SECONDS := 1.2
const SILENT_DB := -50.0
## Rozmowa i dzingiel maja byc slyszalne ponad muzyka.
const DUCK_DB := -10.0

## Nazwa grajacego utworu albo pusta.
var track := ""

var _players: Array[AudioStreamPlayer] = []
var _current := 0
var _jingle: AudioStreamPlayer
var _duck := 0.0
var _level := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for i in 3:
		var player := AudioStreamPlayer.new()
		player.bus = SettingsOptions.BUS_MUSIC
		add_child(player)
		if i < 2:
			player.volume_db = SILENT_DB
			_players.append(player)
		else:
			_jingle = player


## Pusta nazwa wycisza muzyke. Ten sam utwor drugi raz niczego nie zmienia.
func play(new_track: String, level_db := 0.0, loop := true) -> void:
	_level = level_db
	if new_track == track:
		return
	track = new_track
	if _players.is_empty():
		return
	_current = 1 - _current
	var player := _players[_current]
	if track.is_empty():
		player.stop()
		return
	player.stream = stream(track, loop)
	player.volume_db = SILENT_DB
	player.play()


func jingle(jingle_name: String) -> void:
	if _jingle != null:
		_jingle.stream = stream(jingle_name, false)
		_jingle.play()


static func stream(track_name: String, loop: bool) -> AudioStream:
	var file: AudioStreamOggVorbis = load(FOLDER % track_name)
	file.loop = loop
	return file


func is_playing() -> bool:
	return not _players.is_empty() and _players[_current].playing


func _process(delta: float) -> void:
	var quiet := _jingle.playing or Voice.anyone_speaking()
	_duck = move_toward(_duck, DUCK_DB if quiet else 0.0, delta * 30.0)
	for i in _players.size():
		var player := _players[i]
		if not player.playing:
			continue
		var wanted := _level + _duck if i == _current and not track.is_empty() else SILENT_DB
		# Znika rownym tempem, a pojawia sie szybciej, zeby poczatek utworu nie przepadl.
		player.volume_db = move_toward(player.volume_db, wanted, delta * (absf(SILENT_DB) / FADE_SECONDS) * (3.0 if wanted > player.volume_db else 1.0))
		if player.volume_db <= SILENT_DB and i != _current:
			player.stop()
