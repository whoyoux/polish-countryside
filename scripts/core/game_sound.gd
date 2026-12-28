class_name GameSound
extends RefCounted
## Dzwieki w swiecie gry: kroki i uderzenia (Kenney "Impact Sounds", CC0) i wlasne odglosy z tools/audio/sounds.py. Kazdy rodzaj to kilka nagran losowanych
## z lekko inna wysokoscia, zeby kroki nie brzmialy jak automat. Dzwiek gra w miejscu zdarzenia.

enum Kind { STEP_WOOD, STEP_GRASS, LAND, ITEM_PICK, ITEM_KNOCK, ITEM_BUMP, HIT,
	CAN_PICK, CAN_DROP, CAN_CRUSH, CAN_OPEN, GLASS_PICK, BAG, GULP, BURP_SMALL, BURP_BIG, EAT, HICCUP, SNORE, COINS, REGISTER,
	SHOP_BELL, CHOP, WHISTLE, STAMP, CELL_DOOR, PAGE, DICE, CARD, WHOOSH, TUMBLE, SPLASH, BARK, CLUCK, SQUAWK, POP, HEARTBEAT, MEOW, CLATTER, FLUTTER, HEY, CLAP, CLINK, BLEAT }

## Nazwy plikow w assets/sounds/game bez numeru (np. footstep_wood_000.ogg).
const FILES := {
	Kind.STEP_WOOD: "footstep_wood",
	Kind.STEP_GRASS: "footstep_grass",
	Kind.LAND: "impact_soft_medium",
	Kind.ITEM_PICK: "impact_wood_light",
	Kind.ITEM_KNOCK: "impact_wood_medium",
	Kind.ITEM_BUMP: "impact_wood_light",
	Kind.HIT: "impact_punch_medium",
	Kind.CAN_PICK: "can_pick",
	Kind.CAN_DROP: "can_drop",
	Kind.CAN_CRUSH: "can_crush",
	Kind.CAN_OPEN: "can_open",
	Kind.GLASS_PICK: "glass_pick",
	Kind.BAG: "bag",
	Kind.GULP: "gulp",
	Kind.BURP_SMALL: "burp_small",
	Kind.BURP_BIG: "burp_big",
	Kind.EAT: "eat",
	Kind.HICCUP: "hiccup",
	Kind.SNORE: "snore",
	Kind.COINS: "coins",
	Kind.REGISTER: "register",
	Kind.SHOP_BELL: "shop_bell",
	Kind.CHOP: "chop",
	Kind.WHISTLE: "whistle",
	Kind.STAMP: "stamp",
	Kind.CELL_DOOR: "cell_door",
	Kind.PAGE: "page",
	Kind.DICE: "dice",
	Kind.CARD: "card",
	Kind.WHOOSH: "whoosh",
	Kind.TUMBLE: "tumble",
	Kind.SPLASH: "splash",
	Kind.BARK: "bark",
	Kind.CLUCK: "cluck",
	Kind.SQUAWK: "squawk",
	Kind.POP: "pop",
	Kind.HEARTBEAT: "heartbeat",
	Kind.MEOW: "meow",
	Kind.BLEAT: "bleat",
	Kind.CLATTER: "clatter",
	Kind.FLUTTER: "flutter",
	Kind.HEY: "hey",
	Kind.CLAP: "clap",
	Kind.CLINK: "clink",
}
const LEVELS_DB := {
	Kind.STEP_WOOD: -10.0, Kind.STEP_GRASS: -8.0, Kind.LAND: -8.0, Kind.ITEM_PICK: -8.0,
	Kind.ITEM_KNOCK: -4.0, Kind.ITEM_BUMP: -6.0, Kind.HIT: -2.0,
	Kind.CAN_PICK: -9.0, Kind.CAN_DROP: -10.0, Kind.CAN_CRUSH: -8.0, Kind.CAN_OPEN: -9.0, Kind.GLASS_PICK: -10.0, Kind.BAG: -8.0, Kind.GULP: -14.0, Kind.BURP_SMALL: -13.0, Kind.BURP_BIG: -9.0, Kind.EAT: -7.0,
	Kind.HICCUP: -14.0, Kind.SNORE: -9.0, Kind.COINS: -9.0, Kind.REGISTER: -8.0, Kind.SHOP_BELL: -10.0, Kind.CHOP: -3.0, Kind.WHISTLE: -13.0, Kind.STAMP: -4.0, Kind.CELL_DOOR: -5.0, Kind.PAGE: -8.0,
	Kind.DICE: -6.0, Kind.CARD: -8.0, Kind.WHOOSH: -10.0, Kind.TUMBLE: -4.0, Kind.SPLASH: -6.0, Kind.BARK: -8.0, Kind.CLUCK: -10.0, Kind.SQUAWK: -6.0, Kind.POP: -10.0, Kind.HEARTBEAT: -8.0,
	Kind.MEOW: -9.0, Kind.BLEAT: -9.0, Kind.CLATTER: -4.0, Kind.FLUTTER: -10.0,
	Kind.HEY: -14.0, Kind.CLAP: -11.0, Kind.CLINK: -5.0,
}
const VARIANTS := 5
const PITCH_RANGE := 1.1
## Dalej niz tyle metrow dzwieku nie slychac.
const MAX_DISTANCE := 30.0

static var _streams := {}


static func _stream(kind: Kind) -> AudioStream:
	if not _streams.has(kind):
		var randomizer := AudioStreamRandomizer.new()
		randomizer.random_pitch = PITCH_RANGE
		for i in VARIANTS:
			var path := "res://assets/sounds/game/%s_%03d.ogg" % [FILES[kind], i]
			if ResourceLoader.exists(path):
				randomizer.add_stream(-1, load(path))
		_streams[kind] = randomizer
	return _streams[kind]


static func preload_all() -> void:
	for kind: Kind in FILES:
		_stream(kind)


## Pula odtwarzaczy: dzwieki nie tworza nowych wezlow. Gdy wszystkie graja, nowy dzwiek zabiera
## najstarszy glos, a kroki (najmniej wazne) wtedy po prostu nie graja.
const VOICES := 32
## Kroki dalej niz tyle metrow od kamery nie graja wcale (duzo postaci naraz).
const STEP_HEAR_DISTANCE := 16.0

static var _pool: Array[AudioStreamPlayer3D] = []
static var _next := 0


static func _ensure_pool(tree: SceneTree) -> bool:
	if not _pool.is_empty() and is_instance_valid(_pool[0]):
		return true
	var parent := tree.current_scene if tree.current_scene != null else tree.root
	if parent == null:
		return false
	_pool.clear()
	var holder := Node.new()
	holder.name = "GameSoundPool"
	holder.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(holder)
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 4.0
		voice.max_distance = MAX_DISTANCE
		voice.attenuation_filter_cutoff_hz = 20500.0
		voice.bus = SettingsOptions.BUS_SFX
		holder.add_child(voice)
		_pool.append(voice)
	return true


static func _is_step(kind: Kind) -> bool:
	return kind == Kind.STEP_WOOD or kind == Kind.STEP_GRASS


## `gain_db` dodaje sie do poziomu rodzaju, np. cichszy krok wlasnej postaci albo slabsze uderzenie.
## `pitch` obniza albo podnosi caly dzwiek.
static func play(kind: Kind, where: Node3D, position: Vector3, gain_db := 0.0, pitch := 1.0) -> void:
	if where == null or not where.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if not _ensure_pool(where.get_tree()):
		return
	var step := _is_step(kind)
	if step:
		var camera := where.get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_to(position) > STEP_HEAR_DISTANCE:
			return
	var voice: AudioStreamPlayer3D = null
	for i in VOICES:
		var candidate := _pool[(_next + i) % VOICES]
		if not candidate.playing:
			voice = candidate
			_next = (_next + i + 1) % VOICES
			break
	if voice == null:
		if step:
			return
		voice = _pool[_next]
		_next = (_next + 1) % VOICES
	voice.stop()
	voice.stream = _stream(kind)
	voice.volume_db = LEVELS_DB[kind] + gain_db
	voice.pitch_scale = pitch
	voice.global_position = position
	voice.play()


## Dzwiek bez konca z assets/sounds/ambient. Kto go zrobil, ten dodaje go do swiata i steruje glosnoscia.
static func make_loop(file: String, unit_size: float, max_distance: float) -> AudioStreamPlayer3D:
	var stream: AudioStreamOggVorbis = load("res://assets/sounds/ambient/%s.ogg" % file)
	stream.loop = true
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.unit_size = unit_size
	player.max_distance = max_distance
	player.volume_db = -60.0
	player.bus = SettingsOptions.BUS_AMBIENT
	player.autoplay = true
	return player
