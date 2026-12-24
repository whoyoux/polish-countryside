class_name Weather
extends LifeModule
## Pogoda: poranna mgla, wiatr, przelotny deszcz z tecza i upal. Wynika z numeru dnia i godziny (now_at),
## wiec wszyscy widza to samo i nic nie idzie przez siec. Ulewa to osobna sprawa, bo jest zdarzeniem dnia (DayEvent).

enum Kind { CLEAR, FOG, WIND, SHOWER, HEAT }

const DayEvent := preload("res://scripts/gameplay/day_event.gd")
const Rain := preload("res://scripts/village/rain.gd")
const WindScene := preload("res://scripts/village/wind.gd")
const HEAT_SHADER := preload("res://assets/shaders/heat_haze.gdshader")

## Co stoi w gazetce.
const FORECASTS := {
	Kind.FOG: "Pogoda: mgła do południa. Dzielnicowy też nic nie widzi.",
	Kind.WIND: "Pogoda: wieje. Wiatr wywiewa puszki z koszy.",
	Kind.SHOWER: "Pogoda: przelotny deszcz. Będzie ślisko, potem tęcza.",
	Kind.HEAT: "Pogoda: upał. Dzielnicowy szybko się męczy.",
}
const FOG_SIGHT := 0.55
const RAIN_SIGHT := 0.75
const ROAD_GRIP := 0.2
const GRASS_GRIP := 0.8
const WIND_LITTER := 1.6
const HEAT_CHASE := 0.87
## Deszcz pada poltorej godziny, a potem schnie z tecza.
const SHOWER_HOURS := 1.5
const RAINBOW_HOURS := 2.6

## Do zrzutow i testow: rodzaj pogody zamiast tego z kalendarza.
static var forced := -1

## Sila kazdego zjawiska teraz, od 0 do 1.
var mist := 0.0
var wind := 0.0
var rain := 0.0
var heat := 0.0
var rainbow := 0.0

var _daylight: Daylight
var _rain: Rain
var _wind: WindScene
var _haze: MeshInstance3D


func _ready() -> void:
	_daylight = life.village.get_node("Daylight")
	_wind = WindScene.new()
	add_child(_wind)
	_haze = MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 24.0
	ring.bottom_radius = 24.0
	ring.height = 5.0
	ring.cap_top = false
	ring.cap_bottom = false
	var material := ShaderMaterial.new()
	material.shader = HEAT_SHADER
	ring.material = material
	_haze.mesh = ring
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haze.visible = false
	add_child(_haze)


## Pogoda tego dnia. Pierwszy dzien jest pogodny, a potem w kazdej piatce dni jest po jednym z kazdego rodzaju.
static func kind_of(day: int) -> Kind:
	if forced >= 0:
		return forced as Kind
	if day <= 1 or not DayEvents.random_days:
		return Kind.CLEAR
	var random := RandomNumberGenerator.new()
	@warning_ignore("integer_division")
	random.seed = 4051 + (day - 2) / Kind.size() * 97
	var left := range(Kind.size())
	var place := (day - 2) % Kind.size()
	for i in place:
		left.remove_at(random.randi_range(0, left.size() - 1))
	return left[random.randi_range(0, left.size() - 1)] as Kind


## O ktorej zaczyna padac. Co dzien o innej porze, ale zawsze po poludniu, zeby tecza zdazyla przed noca.
static func shower_hour(day: int) -> float:
	return 12.0 + fposmod(day * 1.7, 4.0)


## Sila zjawisk o tej godzinie: { mist, wind, rain, heat, rainbow }.
static func now_at(day: int, hour: float) -> Dictionary:
	var now := { "mist": 0.0, "wind": 0.25, "rain": 0.0, "heat": 0.0, "rainbow": 0.0 }
	match kind_of(day):
		Kind.FOG:
			now.mist = 1.0 - smoothstep(9.5, 12.0, hour)
			now.wind = 0.08
		Kind.WIND:
			now.wind = 1.0
		Kind.SHOWER:
			var from := shower_hour(day)
			var to := from + SHOWER_HOURS
			now.rain = smoothstep(from, from + 0.25, hour) * (1.0 - smoothstep(to - 0.3, to, hour))
			now.wind = lerpf(0.25, 0.6, now.rain)
			now.rainbow = smoothstep(to - 0.25, to + 0.2, hour) * (1.0 - smoothstep(to + RAINBOW_HOURS - 0.8, to + RAINBOW_HOURS, hour))
		Kind.HEAT:
			now.heat = smoothstep(10.0, 12.5, hour) * (1.0 - smoothstep(18.0, 20.0, hour))
			now.wind = 0.05
	return now


func _process(_delta: float) -> void:
	var now := now_at(life.day, life.day_cycle.hour())
	var today := life.events.today
	if today.id == DayEvent.RAIN:
		# Ulewa rzadzi sama, tylko jeszcze wieje.
		now = { "mist": 0.0, "wind": 0.7, "rain": 0.0, "heat": 0.0, "rainbow": 0.0 }
	mist = now.mist
	wind = now.wind
	rain = now.rain
	heat = now.heat
	rainbow = now.rainbow
	_daylight.mist = mist
	_daylight.cover = maxf(rain * 0.7, maxf(mist * 0.35, 0.25 if kind_of(life.day) == Kind.WIND else 0.0))
	_daylight.heat = heat
	_daylight.rainbow = rainbow
	_wind.strength = wind
	(life.village.get_node("Clouds") as Clouds).speed = lerpf(0.6, 4.0, wind)
	_show_rain()
	_haze.visible = heat > 0.02
	if _haze.visible:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			_haze.global_position = Vector3(camera.global_position.x, camera.global_position.y + 0.4, camera.global_position.z)
		((_haze.mesh as CylinderMesh).material as ShaderMaterial).set_shader_parameter("strength", heat)


## Kaluze zostaja, dopoki widac tecze.
func _show_rain() -> void:
	var wet := rain > 0.01 or rainbow > 0.01
	if wet and _rain == null:
		_rain = Rain.new()
		add_child(_rain)
	elif not wet and _rain != null:
		_rain.queue_free()
		_rain = null
	if _rain != null:
		_rain.set_strength(rain)


# --- Co to zmienia w grze -------------------------------------------------------

## Mnoznik zasiegu wzroku dzielnicowego.
func sight() -> float:
	return lerpf(1.0, FOG_SIGHT, mist) * lerpf(1.0, RAIN_SIGHT, rain)


func grip(on_road: bool) -> float:
	return lerpf(1.0, ROAD_GRIP if on_road else GRASS_GRIP, rain)


## Ile razy szybciej przybywa puszek na ziemi.
func litter_rate() -> float:
	return WIND_LITTER if kind_of(life.day) == Kind.WIND else 1.0


## Mnoznik szybkosci dzielnicowego w poscigu.
func chase() -> float:
	return lerpf(1.0, HEAT_CHASE, heat)


## Zdanie do gazetki albo pusty napis, gdy pogoda jest zwykla.
func forecast() -> String:
	return "" if life.events.today.id == DayEvent.RAIN else String(FORECASTS.get(kind_of(life.day), ""))
