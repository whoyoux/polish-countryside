class_name LifeMusic
extends LifeModule
## Co gra we wsi: radio w sklepie (ramowka w Radio), kolumna w remizie podczas imprezy,
## od czasu do czasu spokojny utwor na spacer, a w klopotach poscig.

const East := preload("res://scripts/village/places_east.gd")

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
## Tak blisko radia widac napisy z tego, co mowi spiker. Ustepuja kazdej innej rozmowie.
const HOST_HEARD := 7.0
const HOST_WAITS := 5.0
## Glos spikera: sylaby jak u mieszkancow (Babble), tylko nizej.
const HOST_PITCH := 0.84
const HOST_SYLLABLE := 0.13
const PARTY_DB := -8.0
## O tyle cichna radio, remiza i gitara podczas poscigu, a radio i remiza takze obok gitary. Dwie melodie naraz to halas.
const ASIDE_DB := -14.0

var _radio: AudioStreamPlayer3D
var _party: AudioStreamPlayer3D
var _host: AudioStreamPlayer3D
var _next_syllable := 0.0
## Ostatnia kwestia spikera, zeby kazda pokazala sie raz.
var _said := ""
var _talked_at := -INF
var _show: Array[Dictionary] = []
var _show_of := []
var _pause := 0.0
var _chase := 0.0
var _behind_db := 0.0
var _was_out := false


func _ready() -> void:
	_pause = randf_range(FIRST_WALK.x, FIRST_WALK.y)
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_radio = _make_speaker(radio_position(), 5.0, 32.0)
	_host = _make_speaker(radio_position(), 5.0, 32.0)
	_party = _make_speaker(East.FIREHOUSE + Vector3(0, 2.6, -East.HALL.y / 2.0 + 1.0), 7.0, 55.0)
	life.subtitle.connect(func(who: String, _text: String) -> void:
		if who != Radio.STATION:
			_talked_at = GameClock.now())
	life.day_cycle.night_passed.connect(func(_day: int, halves: int) -> void: Music.jingle("morning" if halves > 0 else "dry_morning"))


func _make_speaker(at: Vector3, unit_size: float, far: float) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.bus = SettingsOptions.BUS_TUNES
	speaker.unit_size = unit_size
	speaker.max_distance = far
	add_child(speaker)
	speaker.global_position = at
	return speaker


func _exit_tree() -> void:
	Music.play("")


func _process(delta: float) -> void:
	var player := life.world.local_player()
	var zul := life.local_zul()
	if player == null or zul == null:
		return
	_behind_db = ASIDE_DB if life.busking.is_heard(player.global_position) else aside_db()
	_play_radio(player)
	_play_party(player)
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
	var near_radio := life.busking.is_heard(player.global_position) or player.global_position.distance_to(_radio.global_position) < RADIO_HEARD \
		or _party.playing and player.global_position.distance_to(_party.global_position) < RADIO_HEARD * 2.0
	if Music.track == "walk":
		if near_radio or zul.is_down() or not Music.is_playing():
			_rest()
		return
	if near_radio or zul.is_down():
		return
	_pause -= delta
	if _pause <= 0.0:
		Music.play("walk", -5.0, false)


## O ile ma scichnac muzyka ze wsi, gdy lokalnego gracza goni dzielnicowy.
func aside_db() -> float:
	return ASIDE_DB if _chase > 0.0 else 0.0


func _rest() -> void:
	Music.play("")
	_pause = randf_range(WALK_PAUSE.x, WALK_PAUSE.y)


func _is_chased() -> bool:
	var officer := life.officer
	if officer.target == Net.local_id() and officer.state in [Officer.State.SHOUT, Officer.State.CHASE]:
		return true
	return life.rival.duel != null


## U wszystkich gra to samo miejsce tej samej audycji, bo liczy sie z zegara gry.
func _play_radio(player: Player) -> void:
	if not life.events.today.has_power():
		_radio.stop()
		_host.stop()
		return
	var item := on_air()
	var now: float = item.now
	_tune(_radio, item.file, now)
	var inside := LifeSounds.SHOP.has_point(Vector2(player.global_position.x, player.global_position.z))
	for speaker: AudioStreamPlayer3D in [_radio, _host]:
		_muffle(speaker, inside, INSIDE_DB, OUTSIDE_DB)
	if item.kind == "talk":
		_host_talks(player, item, now)


func _play_party(player: Player) -> void:
	if not life.wedding.on or not life.events.today.has_power():
		_party.stop()
		return
	var list := Radio.PARTY if Wedding.weekday(life.day) == Wedding.WEDDING_DAY else Radio.FUNERAL
	var place := Radio.song_at(list, life.day_cycle.time)
	_tune(_party, place[0], place[1])
	_muffle(_party, life.wedding.in_hall(player.global_position), PARTY_DB, PARTY_DB - 6.0)


func _tune(speaker: AudioStreamPlayer3D, file: String, now: float) -> void:
	var stream := Music.stream(file, false)
	# Podklad pod spikera jest krotszy niz gadanie, wiec leci w kolko.
	now = fmod(now, stream.get_length())
	if speaker.stream != stream or not speaker.playing or absf(speaker.get_playback_position() - now) > 1.5:
		speaker.stream = stream
		speaker.play(now)


## Zza sciany slychac glownie bas.
func _muffle(speaker: AudioStreamPlayer3D, inside: bool, inside_db: float, outside_db: float) -> void:
	speaker.volume_db = move_toward(speaker.volume_db, (inside_db if inside else outside_db) + _behind_db, 1.0)
	speaker.attenuation_filter_cutoff_hz = 20500.0 if inside else OUTSIDE_CUTOFF
	speaker.attenuation_filter_db = 0.0 if inside else -30.0


func _host_talks(player: Player, item: Dictionary, now: float) -> void:
	for line: Array in item.lines:
		if now < line[0] or now >= line[1]:
			continue
		var key := "%d %.1f" % [life.day, item.from + line[0]]
		if key != _said:
			_said = key
			if player.global_position.distance_to(_radio.global_position) < HOST_HEARD and GameClock.now() - _talked_at > HOST_WAITS:
				life.subtitle.emit(Radio.STATION, Radio.text_of(line))
		# Ostatnie pol sekundy to oddech.
		if now > _next_syllable and now < line[1] - 0.5 or _next_syllable > now + 1.0:
			_next_syllable = now + HOST_SYLLABLE * (2.2 if randf() < 0.15 else randf_range(0.85, 1.2))
			_host.stream = load("res://assets/sounds/voice/voice_man_%03d.ogg" % (randi() % Babble.SYLLABLES))
			_host.pitch_scale = HOST_PITCH * randf_range(0.93, 1.1)
			_host.play()


## Co leci w radiu: pozycja z ramowki z dopisana sekunda "now".
func on_air() -> Dictionary:
	var storm := life.events.today.id == Weather.DayEvent.RAIN
	var today := [life.day, life.events.today.id]
	if today != _show_of:
		_show_of = today
		_show = Radio.program(life.day, life.events.today.id, Weather.Kind.CLEAR if storm else Weather.kind_of(life.day), DayRules.DAY_SECONDS)
	var item := Radio.item_at(_show, life.day_cycle.time).duplicate()
	var last: Dictionary = _show.back()
	item.now = fposmod(life.day_cycle.time, last.from + last.length) - item.from
	return item


## Ktore uderzenie utworu z radia wlasnie trwa, z ulamkiem. U wszystkich takie samo.
func beat() -> float:
	var item := on_air()
	return float(item.now) * float(Radio.SONGS[item.file][0] if item.kind == "song" else 116.0) / 60.0


func radio_position() -> Vector3:
	return (life.in_village("radio")[0] as Node3D).global_position
