extends Node
## Czat glosowy przez Steam Voice: Steam nagrywa mikrofon i kompresuje go (Opus), a my wysylamy
## paczki naszym polaczeniem (Steam Relay). Za darmo, bez serwerow. Bez Steama glos nie dziala.
##
## Tryby (ustawienie voice_mode): nacisnij i mow (klawisz "voice"), otwarty mikrofon, wylaczony.
## W swiecie gry glos dobiega z postaci i cichnie z odlegloscia, w lobby slychac wszystkich jednakowo.

signal speaking_changed(peer_id: int, speaking: bool)

enum Mode { PUSH_TO_TALK, OPEN, OFF }

## Czestotliwosc dzwieku po dekompresji. Steam koduje glos w tej jakosci, wiecej nic nie daje.
const SAMPLE_RATE := 24000
const READ_BUFFER := 8192
const DECOMPRESS_BUFFER := 22050 * 2
## Tyle sekund po ostatniej paczce uznajemy, ze ktos jeszcze mowi (wskaznik nad glowa i w lobby).
const SPEAKING_HOLD := 0.3
## Zapas bufora odtwarzania. Dluzszy lepiej znosi skoki w sieci, ale dodaje opoznienie.
const PLAYBACK_BUFFER := 0.4
## Glos innego gracza w swiecie: pelna glosnosc do kilku metrow, potem cichnie.
const VOICE_UNIT_SIZE := 4.0
const VOICE_MAX_DISTANCE := 30.0

## Test mikrofonu: wlasny glos wraca do glosnikow zamiast do innych graczy.
var loopback := false
var transmitting := false

var _steam: Object
var _recording := false
## peer_id -> {player: Node, playback: AudioStreamGeneratorPlayback}
var _speakers := {}
## peer_id -> czas (s) ostatniej paczki glosu.
var _last_voice := {}
var _speaking := {}
var _clock := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if SteamService.active:
		_steam = Engine.get_singleton("Steam")
	Net.voice_received.connect(receive)
	Net.session_ended.connect(func(_message): _clear_speakers())
	Net.players_changed.connect(_drop_missing_speakers)


func is_available() -> bool:
	return _steam != null


func is_speaking(peer_id: int) -> bool:
	return _speaking.get(peer_id, false)


## Slychac czyjs glos, wiec muzyka ma sciszyc. Wlasny glos i ktos po drugiej stronie wsi sie nie licza.
func anyone_heard() -> bool:
	if float(Settings.value("voice_volume")) <= 0.001:
		return false
	for id: int in _speaking:
		if _speaking[id] and _speakers.has(id) and (loopback or id != Net.local_id()) and _in_earshot(_speakers[id].player):
			return true
	return false


func _in_earshot(player: Object) -> bool:
	if not is_instance_valid(player):
		return false
	var camera := get_viewport().get_camera_3d()
	return not player is AudioStreamPlayer3D or camera == null \
		or camera.global_position.distance_to((player as AudioStreamPlayer3D).global_position) < VOICE_MAX_DISTANCE


func mode() -> Mode:
	return int(Settings.value("voice_mode")) as Mode


func _process(delta: float) -> void:
	_clock += delta
	if _steam == null:
		return
	transmitting = _wants_to_transmit()
	if transmitting != _recording:
		_recording = transmitting
		if _recording:
			_steam.startVoiceRecording()
		else:
			_steam.stopVoiceRecording()
		_steam.setInGameVoiceSpeaking(SteamService.steam_id, _recording)
	# Po puszczeniu klawisza Steam jeszcze chwile oddaje koncowke nagrania, wiec czytamy zawsze.
	_read_microphone()
	_update_speaking()


func _wants_to_transmit() -> bool:
	if loopback:
		return true
	if not Net.is_online() or not DisplayServer.window_is_focused():
		return false
	match mode():
		Mode.OPEN:
			return true
		Mode.PUSH_TO_TALK:
			# Pisanie w polu tekstowym nie wlacza mikrofonu.
			var focus := get_viewport().gui_get_focus_owner()
			return Input.is_action_pressed("voice") and not focus is LineEdit
	return false


func _read_microphone() -> void:
	var available: Dictionary = _steam.getAvailableVoice()
	if int(available.get("result", -1)) != _steam.VOICE_RESULT_OK or int(available.get("size", 0)) <= 0:
		return
	var voice: Dictionary = _steam.getVoice(READ_BUFFER)
	if int(voice.get("result", -1)) != _steam.VOICE_RESULT_OK:
		return
	var written := int(voice.get("size", 0))
	var data: PackedByteArray = voice.get("buffer", PackedByteArray())
	if written <= 0 or data.is_empty():
		return
	data = data.slice(0, written)
	var gain := float(Settings.value("mic_volume"))
	if loopback:
		receive(Net.local_id(), data, gain)
	else:
		_mark_speaking(Net.local_id())
		Net.send_voice(data, gain)


## Paczka glosu od innego gracza (albo wlasna w tescie mikrofonu). `gain` to glosnosc mikrofonu nadawcy.
## Klucze slownikow GodotSteam 4.23: getAvailableVoice i getVoice zwracaja "size", getVoice dodatkowo
## "buffer", a decompressVoice "size" i "uncompressed".
func receive(peer_id: int, data: PackedByteArray, gain := 1.0) -> void:
	if _steam == null or data.is_empty():
		return
	var result: Dictionary = _steam.decompressVoice(data, SAMPLE_RATE, DECOMPRESS_BUFFER)
	if int(result.get("result", -1)) != _steam.VOICE_RESULT_OK:
		return
	var pcm: PackedByteArray = result.get("uncompressed", PackedByteArray())
	var size := mini(int(result.get("size", pcm.size())), pcm.size())
	if size <= 0:
		return
	_mark_speaking(peer_id)
	var playback := _playback_for(peer_id)
	if playback == null:
		return
	var frames := mini(size / 2, playback.get_frames_available())
	var buffer := PackedVector2Array()
	buffer.resize(frames)
	for i in frames:
		var sample := clampf(pcm.decode_s16(i * 2) / 32768.0 * gain, -1.0, 1.0)
		buffer[i] = Vector2(sample, sample)
	playback.push_buffer(buffer)


# --- Glosniki -----------------------------------------------------------------

## Swiat podpina glos gracza pod jego postac, zeby dobiegal z jej miejsca.
func attach(peer_id: int, node: Node3D) -> void:
	_remove_speaker(peer_id)
	var player := AudioStreamPlayer3D.new()
	player.unit_size = VOICE_UNIT_SIZE
	player.max_distance = VOICE_MAX_DISTANCE
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.position = Vector3(0, 1.5, 0)
	node.add_child(player)
	_start_speaker(peer_id, player)


func detach(peer_id: int) -> void:
	_remove_speaker(peer_id)


func _playback_for(peer_id: int) -> AudioStreamGeneratorPlayback:
	if not _speakers.has(peer_id):
		# Poza swiatem (lobby, test mikrofonu) glos jest zwykly, bez kierunku.
		var player := AudioStreamPlayer.new()
		add_child(player)
		_start_speaker(peer_id, player)
	var entry: Dictionary = _speakers[peer_id]
	if not is_instance_valid(entry.player):
		_speakers.erase(peer_id)
		return null
	return entry.playback


func _start_speaker(peer_id: int, player: Node) -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = SAMPLE_RATE
	stream.buffer_length = PLAYBACK_BUFFER
	player.set("stream", stream)
	player.set("volume_db", linear_to_db(maxf(float(Settings.value("voice_volume")), 0.001)))
	player.call("play")
	_speakers[peer_id] = { "player": player, "playback": player.call("get_stream_playback") }


func _remove_speaker(peer_id: int) -> void:
	if _speakers.has(peer_id):
		var player: Node = _speakers[peer_id].player
		if is_instance_valid(player):
			player.queue_free()
		_speakers.erase(peer_id)


func _clear_speakers() -> void:
	for id in _speakers.keys():
		_remove_speaker(id)
	for id in _speaking.keys():
		if _speaking[id]:
			speaking_changed.emit(id, false)
	_speaking.clear()
	_last_voice.clear()


func _drop_missing_speakers() -> void:
	for id: int in _speakers.keys():
		if id != Net.local_id() and not Net.players.has(id):
			_remove_speaker(id)


## Glosnosc z ustawien dziala od razu na wszystkich, ktorzy juz mowia.
func apply_volume() -> void:
	var db := linear_to_db(maxf(float(Settings.value("voice_volume")), 0.001))
	for entry: Dictionary in _speakers.values():
		if is_instance_valid(entry.player):
			entry.player.set("volume_db", db)


# --- Kto mowi -------------------------------------------------------------------

func _mark_speaking(peer_id: int) -> void:
	_last_voice[peer_id] = _clock


func _update_speaking() -> void:
	for id: int in _last_voice.keys():
		var now: bool = _clock - float(_last_voice[id]) < SPEAKING_HOLD
		if now != _speaking.get(id, false):
			_speaking[id] = now
			speaking_changed.emit(id, now)
