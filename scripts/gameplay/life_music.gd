class_name LifeMusic
extends LifeModule
## Co gra we wsi: radio w sklepie, od czasu do czasu spokojny utwor na spacer, a w klopotach poscig.

const RADIO: Array[String] = ["menu", "radio_polka", "radio_slow"]
## Tempo tych utworow (tools/audio/songs.py), zeby tanczacy trafiali w rytm.
const RADIO_BPM: Array[float] = [128.0, 122.0, 76.0]
## Sekundy ciszy miedzy utworami na spacer. Muzyka ma byc wydarzeniem, a nie tapeta.
const FIRST_WALK := Vector2(25.0, 45.0)
const WALK_PAUSE := Vector2(70.0, 140.0)
const RADIO_HEARD := 16.0
## Radio w srodku i to samo radio slyszane zza sciany.
const INSIDE_DB := -9.0
const OUTSIDE_DB := -17.0
const OUTSIDE_CUTOFF := 1100.0
## Poscig cichnie dopiero po chwili, zeby nie migal, gdy dzielnicowy gubi gracza na sekunde.
const CHASE_TAIL := 3.0

var _radio: AudioStreamPlayer3D
var _radio_track := -1
var _pause := 0.0
var _chase := 0.0
var _was_out := false


func _ready() -> void:
	_pause = randf_range(FIRST_WALK.x, FIRST_WALK.y)
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_radio = AudioStreamPlayer3D.new()
	_radio.bus = SettingsOptions.BUS_MUSIC
	_radio.unit_size = 5.0
	_radio.max_distance = 32.0
	add_child(_radio)
	_radio.global_position = radio_position()
	life.day_cycle.night_passed.connect(func(_day: int, halves: int) -> void: Music.jingle("morning" if halves > 0 else "dry_morning"))


func _exit_tree() -> void:
	Music.play("")


func _process(delta: float) -> void:
	var player := life.world.local_player()
	var zul := life.local_zul()
	if player == null or zul == null:
		return
	_play_radio(player)
	if zul.is_out() != _was_out:
		_was_out = zul.is_out()
		if _was_out:
			Music.jingle("game_over")
	_chase = CHASE_TAIL if _is_chased() else _chase - delta
	if _chase > 0.0:
		Music.play("chase", -7.0)
		return
	if Music.track == "chase":
		_rest()
	var near_radio := player.global_position.distance_to(_radio.global_position) < RADIO_HEARD
	if Music.track == "walk":
		if near_radio or zul.is_down() or not Music.is_playing():
			_rest()
		return
	if near_radio or zul.is_down():
		return
	_pause -= delta
	if _pause <= 0.0:
		Music.play("walk", -5.0, false)


func _rest() -> void:
	Music.play("")
	_pause = randf_range(WALK_PAUSE.x, WALK_PAUSE.y)


func _is_chased() -> bool:
	var officer := life.officer
	if officer.target == Net.local_id() and officer.state in [Officer.State.SHOUT, Officer.State.CHASE]:
		return true
	return life.rival.duel != null


## U wszystkich gra to samo miejsce tego samego utworu, bo liczy sie z zegara gry.
func _play_radio(player: Player) -> void:
	if not life.events.today.has_power():
		_radio.stop()
		return
	var place := _radio_place()
	var index: int = place[0]
	var now: float = place[1]
	if index != _radio_track or not _radio.playing or absf(_radio.get_playback_position() - now) > 1.5:
		_radio_track = index
		_radio.stream = Music.stream(RADIO[index], false)
		_radio.play(now)
	var inside := LifeSounds.SHOP.has_point(Vector2(player.global_position.x, player.global_position.z))
	_radio.volume_db = move_toward(_radio.volume_db, (INSIDE_DB if inside else OUTSIDE_DB), 1.0)
	_radio.attenuation_filter_cutoff_hz = 20500.0 if inside else OUTSIDE_CUTOFF
	_radio.attenuation_filter_db = 0.0 if inside else -30.0


## Co i od ktorej sekundy gra teraz radio: [numer utworu, sekunda].
func _radio_place() -> Array:
	var now := life.day_cycle.time
	var total := 0.0
	for track in RADIO:
		total += Music.stream(track, false).get_length()
	now = fmod(now + life.day * 37.0, total)
	var index := 0
	while now >= Music.stream(RADIO[index], false).get_length():
		now -= Music.stream(RADIO[index], false).get_length()
		index += 1
	return [index, now]


## Ktore uderzenie utworu z radia wlasnie trwa, z ulamkiem. U wszystkich takie samo.
func beat() -> float:
	var place := _radio_place()
	return float(place[1]) * RADIO_BPM[place[0]] / 60.0


func radio_position() -> Vector3:
	return (life.in_village("radio")[0] as Node3D).global_position
