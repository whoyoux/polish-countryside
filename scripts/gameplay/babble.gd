class_name Babble
extends LifeModule
## Glosy mieszkancow: gdy ktos cos mowi, slychac belkot z miejsca, w ktorym stoi. Sylaby sa w assets/sounds/voice.
## Kwestie zwykle widzi tylko jeden gracz, wiec jego gra prosi gospodarza, zeby glos uslyszeli tez pozostali.
## Wiadomosci: prosba "gab" i "gab" do wszystkich: kto ("n"), ile sylab ("c") i jak ("m").

enum Mood { CALM, QUESTION, SHOUT }

const SYLLABLES := 14
const MAX_SYLLABLES := 22
## Z polskimi ogonkami: a, e, o.
const VOWELS := "aeiouy\u0105\u0119\u00f3"
const LEVEL_DB := -11.0
const FAR := 26.0
## Meskie glosy maja mniej wysokich tonow, wiec przy tych samych decybelach wydaja sie cichsze.
const VOICE_DB := { "man": 0.0, "woman": -2.0, "gruff": 1.0, "granny": -2.0 }
## Postac: [glos, wysokosc, sekundy na sylabe].
const VOICES := {
	&"magda": ["woman", 1.0, 0.125], &"officer": ["man", 0.9, 0.15], &"priest": ["man", 0.98, 0.19], &"rival": ["gruff", 1.22, 0.105],
	&"owner": ["man", 0.86, 0.14], &"son": ["man", 1.16, 0.13], &"gardener": ["granny", 0.74, 0.14], &"watchman": ["gruff", 0.9, 0.17],
	&"guest": ["gruff", 1.08, 0.14], &"fan": ["gruff", 1.16, 0.11], &"footballer": ["man", 1.1, 0.12], &"footballer_guest": ["man", 1.04, 0.12],
	&"halina": ["woman", 1.16, 0.1], &"zdzisiek": ["gruff", 1.0, 0.16], &"soltys": ["man", 1.02, 0.15], &"jadzia": ["granny", 1.0, 0.15],
	&"inspector": ["man", 1.22, 0.115],
}

## { npc, player, voice, left, next_in, count, mood }
var _speaking: Array[Dictionary] = []
var _streams := {}
## Do ktorej chwili gospodarz nie powtarza glosu tej postaci.
var _busy_until := {}


func _ready() -> void:
	life.subtitle.connect(_on_subtitle)
	life.shop_said.connect(func(text: String) -> void: _said(_npc_named(&"magda"), text))


func _on_subtitle(who: String, text: String) -> void:
	if who.is_empty():
		return
	for npc: Npc in life.in_village("npc"):
		if npc.display_name == who and VOICES.has(npc.npc_id):
			_said(npc, text)
			return


func _said(npc: Npc, text: String) -> void:
	if npc == null or is_speaking(npc.npc_id):
		return
	var line := tr(text)
	var count := count_syllables(line)
	var mood := Mood.SHOUT if line.contains("!") else Mood.QUESTION if line.ends_with("?") else Mood.CALM
	_speak(npc, count, mood)
	if Net.is_online():
		life.request({ "a": "gab", "n": npc.npc_id, "c": count, "m": mood })


## Tyle belkotu, ile samoglosek, ale dluga kwestia nie ciagnie sie bez konca.
static func count_syllables(text: String) -> int:
	var count := 0
	text = text.to_lower()
	for i in text.length():
		# "i" przed samogloska tylko zmiekcza, jak w slowie "dzien".
		if VOWELS.contains(text[i]) and not (text[i] == "i" and i + 1 < text.length() and VOWELS.contains(text[i + 1])):
			count += 1
	return clampi(count, 1, MAX_SYLLABLES)


func is_speaking(id: StringName) -> bool:
	return _speaking.any(func(talk: Dictionary) -> bool: return talk.id == id)


func handle(_peer: int, _player: Player, _zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "gab":
		return false
	var id := StringName(message.get("n", &""))
	if VOICES.has(id) and GameClock.now() >= float(_busy_until.get(id, -INF)):
		var count := clampi(int(message.get("c", 1)), 1, MAX_SYLLABLES)
		_busy_until[id] = GameClock.now() + count * float(VOICES[id][2])
		life.broadcast({ "a": "gab", "n": id, "c": count, "m": clampi(int(message.get("m", 0)), 0, 2) })
	return true


func apply(message: Dictionary) -> void:
	if String(message.a) == "gab" and not is_speaking(StringName(message.n)):
		_speak(_npc_named(StringName(message.n)), int(message.c), int(message.m) as Mood)


func _npc_named(id: StringName) -> Npc:
	for npc: Npc in life.in_village("npc"):
		if npc.npc_id == id:
			return npc
	return null


func _speak(npc: Npc, count: int, mood: Mood) -> void:
	if npc == null:
		return
	var voice: Array = VOICES[npc.npc_id]
	var player := AudioStreamPlayer3D.new()
	player.bus = SettingsOptions.BUS_SFX
	player.unit_size = 5.0
	player.max_distance = FAR
	player.volume_db = LEVEL_DB + VOICE_DB[voice[0]] + (3.0 if mood == Mood.SHOUT else 0.0)
	# Koncowka poprzedniej sylaby wybrzmiewa pod nastepna.
	player.max_polyphony = 2
	player.position = Vector3.UP * 1.5
	npc.add_child(player)
	_speaking.append({ "id": npc.npc_id, "npc": npc, "player": player, "voice": voice, "left": count, "count": count, "next_in": 0.0, "mood": mood })


func _process(delta: float) -> void:
	for talk in _speaking.duplicate():
		talk.next_in -= delta
		if talk.next_in > 0.0:
			continue
		if not is_instance_valid(talk.npc) or talk.left <= 0:
			if is_instance_valid(talk.player):
				talk.player.queue_free()
			_speaking.erase(talk)
			continue
		_say_one(talk)


func _say_one(talk: Dictionary) -> void:
	var voice: Array = talk.voice
	var part := 1.0 - float(talk.left) / float(talk.count)
	# Zdanie opada, pytanie na koncu idzie w gore, a krzyk caly jest wyzej.
	var tune := lerpf(1.05, 0.94, part)
	match int(talk.mood):
		Mood.QUESTION:
			tune = 1.0 + 0.24 * smoothstep(0.65, 1.0, part)
		Mood.SHOUT:
			tune = lerpf(1.2, 1.1, part)
	var player: AudioStreamPlayer3D = talk.player
	player.stream = _syllable(voice[0], randi() % SYLLABLES)
	player.pitch_scale = float(voice[1]) * tune * randf_range(0.94, 1.07)
	player.play()
	(talk.npc as Npc).bob(1.4 if talk.mood == Mood.SHOUT else 1.0)
	talk.left -= 1
	talk.next_in = float(voice[2]) * randf_range(0.85, 1.2)
	# Co kilka sylab oddech, jak miedzy slowami. Po ostatniej czekamy, az wybrzmi.
	if talk.left <= 0:
		talk.next_in = 0.4
	elif randf() < 0.16:
		talk.next_in += float(voice[2]) * 1.3


func _syllable(voice: String, index: int) -> AudioStream:
	var path := "res://assets/sounds/voice/voice_%s_%03d.ogg" % [voice, index]
	if not _streams.has(path):
		_streams[path] = load(path)
	return _streams[path]
