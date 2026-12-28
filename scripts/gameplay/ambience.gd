class_name Ambience
extends LifeModule
## Tlo wsi: wiatr, ptaki rano i w dzien, swierszcze wieczorem, zaby przy stawie, lodowka w sklepie
## i dzwon, ktory bije godziny. Slychac to, co jest blisko, wiec z zamknietymi oczami wiadomo, gdzie sie stoi.

const BELL := Vector3(2.0, 11.0, -52.0)
const POND := Vector3(-38.0, 0.0, 42.0)
const FRIDGE := Vector3(-18.9, 1.2, -14.0)
const BELL_GAP := 1.7
const PEAL_GAP := 0.85
## Od tej godziny ptaki milkna, a zaczynaja swierszcze.
const CRICKETS_HOUR := 18.5
const ROOSTER_HOUR := 9.5
const BIRDS_FROM := 9.0
const BIRDS_TO := 26.0
## Sekundy miedzy grzmotami w ulewie.
const THUNDER_PAUSE := Vector2(18.0, 50.0)

var _wind: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _bird: AudioStreamPlayer3D
var _frog: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _fridge: AudioStreamPlayer3D
var _rain: AudioStreamPlayer
var _thunder: AudioStreamPlayer3D
var _thunder_in := 6.0
var _bird_in := 2.0
var _frog_in := 1.0
var _strikes := 0
var _strike_in := 0.0
var _peal := 0
var _hour := -1


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_wind = _background("wind_loop")
	_crickets = _background("crickets_loop")
	_bird = _voice(7.0, 60.0)
	_frog = _voice(6.0, 45.0)
	_bell = _voice(26.0, 400.0)
	_bell.stream = load("res://assets/sounds/ambient/church_bell_000.ogg")
	_bell.max_polyphony = 4
	_bell.position = BELL
	_rain = _background("rain_loop")
	_thunder = _voice(60.0, 500.0)
	_fridge = GameSound.make_loop("fridge_loop", 1.6, 8.0)
	_fridge.volume_db = -20.0
	_fridge.position = FRIDGE
	add_child(_fridge)


func _background(file: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = load("res://assets/sounds/ambient/%s.ogg" % file)
	stream.loop = true
	player.stream = stream
	player.volume_db = -60.0
	player.bus = SettingsOptions.BUS_AMBIENT
	player.autoplay = true
	add_child(player)
	return player


func _voice(unit_size: float, max_distance: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.unit_size = unit_size
	player.max_distance = max_distance
	player.bus = SettingsOptions.BUS_AMBIENT
	add_child(player)
	return player


func _process(delta: float) -> void:
	var player := life.world.local_player()
	if player == null:
		return
	var hour := life.day_cycle.hour()
	var here := player.global_position
	var indoors := LifeSounds.SHOP.has_point(Vector2(here.x, here.z))
	_wind.volume_db = move_toward(_wind.volume_db, (-40.0 if indoors else -22.0) + 12.0 * maxf(life.weather.wind - 0.25, 0.0), delta * 25.0)
	_crickets.volume_db = move_toward(_crickets.volume_db, lerpf(-60.0, -34.0, life.weather.heat) if hour < CRICKETS_HOUR else (-42.0 if indoors else -26.0), delta * 12.0)
	_fridge.stream_paused = not life.events.today.has_power()
	_ring(hour, delta)
	var storm := life.events.today.id == DayEvents.DayEvent.RAIN
	var raining := storm or life.weather.rain > 0.15
	# Pod dachem deszcz tylko szumi za drzwiami.
	_rain.volume_db = move_toward(_rain.volume_db, (-27.0 if indoors else -13.0) - (0.0 if storm else 5.0) if raining else -60.0, delta * 25.0)
	if storm:
		_rumble(here, indoors, delta)
	elif not raining:
		_sing(here, hour, delta)
	_croak(hour, delta)


## Dlugie bicie w poludnie, wieczorem i po szarpnieciu za sznur (Bells). Zaczyna sie po wybiciu godziny.
func peal(strikes: int) -> void:
	_peal = strikes


## Bije tyle razy, ktora jest godzina. Zegar jest wspolny, wiec wszyscy slysza to samo.
func _ring(hour: float, delta: float) -> void:
	if int(hour) != _hour:
		if _hour >= 0 and int(hour) == _hour + 1:
			_strikes = (int(hour) - 1) % 12 + 1
			_strike_in = 0.0
		_hour = int(hour)
	_strike_in -= delta
	if (_strikes > 0 or _peal > 0) and _strike_in <= 0.0:
		var hourly := _strikes > 0
		_strikes -= 1 if hourly else 0
		_peal -= 0 if hourly else 1
		_strike_in = BELL_GAP if hourly else PEAL_GAP
		_bell.pitch_scale = 1.0 if hourly or _peal % 2 == 0 else 1.19
		_bell.volume_db = -8.0 if hourly else -10.0
		_bell.play()


## Burza jest daleko: grzmi rzadko i za kazdym razem z innej strony.
func _rumble(here: Vector3, indoors: bool, delta: float) -> void:
	_thunder_in -= delta
	if _thunder_in > 0.0:
		return
	_thunder_in = randf_range(THUNDER_PAUSE.x, THUNDER_PAUSE.y)
	var away := Vector2.from_angle(randf() * TAU) * randf_range(60.0, 180.0)
	_thunder.position = here + Vector3(away.x, 40.0, away.y)
	_thunder.stream = load("res://assets/sounds/ambient/thunder_%03d.ogg" % (randi() % 2))
	_thunder.volume_db = -12.0 if indoors else -5.0
	_thunder.pitch_scale = randf_range(0.8, 1.05)
	_thunder.play()


func _sing(here: Vector3, hour: float, delta: float) -> void:
	_bird_in -= delta
	if _bird_in > 0.0 or hour > CRICKETS_HOUR:
		return
	# Rano spiewaja czesciej niz w poludnie.
	_bird_in = randf_range(1.2, 4.5) * lerpf(0.8, 2.2, clampf((hour - 8.0) / 6.0, 0.0, 1.0))
	var away := Vector2.from_angle(randf() * TAU) * randf_range(BIRDS_FROM, BIRDS_TO)
	_bird.position = here + Vector3(away.x, randf_range(3.0, 7.0), away.y)
	if hour < ROOSTER_HOUR and randf() < 0.08:
		_bird.stream = load("res://assets/sounds/game/rooster_000.ogg")
		_bird.volume_db = -8.0
	else:
		_bird.stream = load("res://assets/sounds/ambient/bird_%03d.ogg" % (randi() % 5))
		_bird.volume_db = randf_range(-12.0, -6.0)
	_bird.pitch_scale = randf_range(0.93, 1.07)
	_bird.play()


func _croak(hour: float, delta: float) -> void:
	_frog_in -= delta
	if _frog_in > 0.0:
		return
	# Wieczorem rechocza jedna przez druga, a w dzien tylko od czasu do czasu.
	_frog_in = randf_range(0.4, 2.5) * (0.6 if hour > CRICKETS_HOUR else 2.5)
	_frog.position = POND + Vector3(randf_range(-7.0, 7.0), 0.2, randf_range(-6.0, 6.0))
	_frog.stream = load("res://assets/sounds/ambient/frog_%03d.ogg" % (randi() % 3))
	_frog.volume_db = randf_range(-14.0, -8.0)
	_frog.pitch_scale = randf_range(0.85, 1.1)
	_frog.play()
