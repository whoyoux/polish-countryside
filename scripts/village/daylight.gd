class_name Daylight
extends Node
## Pora dnia we wsi: slonce, niebo, mgla i to, co swieci wieczorem. Zalezy tylko od godziny i pogody,
## wiec u wszystkich wyglada tak samo. W grze ustawia ja DayCycle, a w menu zostaje na zlotej godzinie.
##
## Grupy: street_lamp (latarnie), evening_light (swiecace czesci modeli), house_light (okna, zolte swiatlo zapala Scrap, gdy wlasciciel patrzy).
## Wieczorem w ciemnych oknach miga telewizor. Jest niebieski, zeby nie mylil sie z tym zoltym ostrzezeniem.

const SKY := preload("res://assets/shaders/village_sky.gdshader")
const LAMP := "res://assets/models/props/street_lamp.glb"

const MENU_HOUR := 19.0
## Co tyle sekund liczymy swiatlo od nowa. Slonce przesuwa sie w tym czasie o ulamek stopnia.
const STEP_SECONDS := 0.2
const MOON_DIR := Vector3(0.42, 0.42, -0.8)
const LAMPS_ON := 20.2
const TV_ON := 18.6
const MIST := Color("d9dcd6")
const MIST_DENSITY := 0.042
const HOT := Color("ffe39a")
const GREY := Color("7d8790")
const TV_COLORS: Array[Color] = [Color("6f9fd8"), Color("9fc4ee"), Color("4a6fae"), Color("b7c9e8"), Color("7fb0c9")]
const LAMP_COLOR := Color("ffb465")

## Godzina, wysokosc i kierunek slonca (stopnie), jego kolor i sila, gora nieba, horyzont, sila i kolor swiatla z nieba, mgla, luna.
## Slonce wstaje na koncu drogi od strony PGR, a zachodzi nad dzialkami.
const HOURS: Array[Array] = [
	[8.0, 24.0, 68.0, "ffd9a0", 1.0, "7fa9cc", "f0dfc2", 0.62, "ffffff", 0.0042, 0.45],
	[9.5, 38.0, 45.0, "ffe9c4", 1.0, "639acb", "dbe2d3", 0.5, "ffffff", 0.0028, 0.25],
	[12.5, 58.0, 5.0, "fff4dc", 1.0, "4f8ecb", "cfe0e0", 0.48, "ffffff", 0.0020, 0.18],
	[16.0, 40.0, -48.0, "ffe6b8", 1.15, "6a9ac6", "dfdcc6", 0.55, "fff6e6", 0.0024, 0.25],
	[18.5, 21.0, -74.0, "ffc67a", 1.1, "7a93b8", "f0cf9e", 0.55, "ffe9cf", 0.0030, 0.55],
	[20.0, 8.0, -86.0, "ff9a4d", 0.9, "6d7aa8", "f3a56b", 0.55, "f2cfc4", 0.0036, 0.9],
	[20.9, 0.5, -93.0, "ff6a3a", 0.12, "48558c", "d97f63", 0.62, "c3b0d0", 0.0038, 0.9],
	[21.4, -6.0, -97.0, "d84f3f", 0.0, "2c3a6b", "8a6480", 0.75, "93a0d0", 0.0038, 0.4],
	[22.0, -12.0, -100.0, "a04040", 0.0, "141d42", "3f4a78", 0.85, "7f92cc", 0.0040, 0.1],
]

var hour := MENU_HOUR
## Ile swiatla zabieraja chmury, od 0 do 1.
var gloom := 0.0
## To samo od pogody (Weather), a obok mgla, upal i tecza, wszystko od 0 do 1.
var cover := 0.0
var mist := 0.0
var heat := 0.0
var rainbow := 0.0
## Ile jest nocy, od 0 do 1. Reszta wsi moze sie tym kierowac.
var night := 0.0
## Kolor, w jakim widac chmury.
var cloud_color := Color.WHITE

var sun: DirectionalLight3D
var environment: Environment

var _sky := ShaderMaterial.new()
var _step_in := 0.0
var _time := 0.0
## Latarnie: { light, halo, head, at }.
var _lamps: Array[Dictionary] = []
## Telewizory: { node, material, window, from, phase }.
var _tvs: Array[Dictionary] = []
var _halos: Array[Sprite3D] = []
var _evening_lights: Array[Light3D] = []
## Swiecace czesci modeli: okna kosciola, klosze lamp.
var _evening_glass: Array[Node3D] = []
var _off_material: StandardMaterial3D


## Slonce i niebo sa dziecmi wsi, bo inne czesci gry szukaja ich po nazwach "Sun" i "Sky".
func build(village: Node) -> void:
	name = "Daylight"
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	village.add_child(sun)
	_sky.shader = SKY
	_sky.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	# Po kawalku, bo kolory zmieniaja sie caly czas.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 0.6
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.name = "Sky"
	world.environment = environment
	village.add_child(world)
	village.add_child(self)
	_show()


## Wolane, gdy cala wies juz stoi.
func light_up(village: Node3D) -> void:
	_off_material = StandardMaterial3D.new()
	_off_material.albedo_color = Color("c9c6b8")
	for marker: Node3D in village.get_tree().get_nodes_in_group("street_lamp"):
		if village.is_ancestor_of(marker):
			_add_lamp(marker)
	for glass: Node3D in village.get_tree().get_nodes_in_group("evening_light"):
		if village.is_ancestor_of(glass):
			_evening_glass.append(glass)
	for window: Node3D in village.get_tree().get_nodes_in_group("house_light"):
		# Nie w kazdym domu ktos ma telewizor na chodzie.
		if village.is_ancestor_of(window) and _tvs.size() % 4 != 3:
			_add_tv(window)
		elif village.is_ancestor_of(window):
			_tvs.append({})
	_show()


## Cieple swiatlo, ktore zapala sie tylko wieczorem, z poswiata w powietrzu.
func add_evening_light(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float, halo := 1.0) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.omni_range = reach
	light.set_meta("energy", energy)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 55.0
	light.distance_fade_length = 15.0
	parent.add_child(light)
	_evening_lights.append(light)
	if halo > 0.0:
		_halos.append(_halo(parent, at, color, halo))


func _process(delta: float) -> void:
	_time += delta
	_step_in -= delta
	if _step_in <= 0.0:
		_step_in = STEP_SECONDS
		_show()
	_flicker()


func _show() -> void:
	var now := _at(hour)
	var cloudy := maxf(gloom, cover)
	var clear := 1.0 - cloudy
	night = smoothstep(20.6, 21.9, hour)
	var elevation: float = now[1]
	var by_moon := elevation < 0.0
	if by_moon:
		# Po zachodzie ta sama lampa udaje ksiezyc.
		sun.look_at_from_position(Vector3.ZERO, -MOON_DIR, Vector3.UP)
		sun.light_color = Color("a9bcf0")
		sun.light_energy = 0.34 * smoothstep(21.1, 21.9, hour) * lerpf(0.3, 1.0, clear)
	else:
		sun.rotation_degrees = Vector3(-maxf(elevation, 1.5), now[2], 0)
		sun.light_color = now[3]
		sun.light_energy = now[4] * lerpf(0.18, 1.0, clear) * (1.0 + 0.16 * heat)
		sun.light_color = sun.light_color.lerp(HOT, 0.35 * heat)
	sun.visible = sun.light_energy > 0.01
	var grey := GREY.lerp(Color("20263c"), night)
	var top := (now[5] as Color).lerp(grey.darkened(0.15), cloudy)
	var horizon := (now[6] as Color).lerp(grey, cloudy).lerp(MIST, mist * 0.75 * (1.0 - night))
	var direction := Basis.from_euler(Vector3(deg_to_rad(-elevation), deg_to_rad(now[2]), 0)).z
	_sky.set_shader_parameter("top", top)
	_sky.set_shader_parameter("horizon", horizon)
	_sky.set_shader_parameter("ground", horizon.lerp(Color("b3bd93"), 0.6 * (1.0 - night)))
	_sky.set_shader_parameter("sun_color", now[3])
	_sky.set_shader_parameter("sun_dir", direction)
	_sky.set_shader_parameter("sun_amount", clear * clear)
	_sky.set_shader_parameter("glow", now[10] * clear)
	_sky.set_shader_parameter("night", night * clear)
	environment.ambient_light_energy = now[7]
	environment.ambient_light_color = now[8]
	environment.fog_light_color = horizon
	environment.fog_density = lerpf(lerpf(now[9], 0.0125, cloudy), MIST_DENSITY, mist)
	# We mgle niebo tez jest z mgly.
	environment.fog_sky_affect = 0.85 * mist
	_sky.set_shader_parameter("rainbow", rainbow)
	Effects.tint_smoke(Color.WHITE.lerp(horizon.lerp(top, 0.5), 0.75 * night + 0.35 * smoothstep(19.0, 20.6, hour) * (1.0 - night)))
	cloud_color = Color.WHITE.lerp(now[3], 0.45).lerp(top, 0.25 + 0.6 * night).lerp(grey, cloudy).lerp(horizon, mist * 0.9)


## Stan nieba o tej godzinie, posredni miedzy dwoma wierszami tabeli.
func _at(when: float) -> Array:
	var next := 1
	while next < HOURS.size() - 1 and when > HOURS[next][0]:
		next += 1
	var from := HOURS[next - 1]
	var to := HOURS[next]
	var part := clampf(inverse_lerp(from[0], to[0], when), 0.0, 1.0)
	var mixed := []
	for i in from.size():
		mixed.append(Color(from[i]).lerp(Color(to[i]), part) if from[i] is String else lerpf(from[i], to[i], part))
	return mixed


# --- Co swieci wieczorem ----------------------------------------------------------

func _add_lamp(marker: Node3D) -> void:
	var model := (load(LAMP) as PackedScene).instantiate() as Node3D
	marker.add_child(model)
	var head := model.find_children("Light*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var at := head.get_aabb().get_center()
	var light := SpotLight3D.new()
	light.position = at
	light.rotation_degrees.x = -90.0
	light.spot_range = 13.0
	light.spot_angle = 62.0
	light.spot_attenuation = 0.6
	light.light_color = LAMP_COLOR
	light.distance_fade_enabled = true
	light.distance_fade_begin = 60.0
	light.distance_fade_length = 20.0
	model.add_child(light)
	# Kazda zapala sie w innej chwili, a jedna od lat mruga.
	_lamps.append({ "light": light, "head": head, "halo": _halo(model, at, LAMP_COLOR, 2.6), "at": LAMPS_ON + fposmod(_lamps.size() * 0.37, 1.0) * 0.25, "broken": _lamps.size() == 4, "on": -1.0 })


func _add_tv(window: Node3D) -> void:
	var source := window as MeshInstance3D
	if source == null:
		source = window.find_children("*", "MeshInstance3D", true, false)[0]
	var screen := MeshInstance3D.new()
	screen.mesh = source.mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.material_override = material
	screen.visible = false
	source.get_parent().add_child(screen)
	screen.global_transform = source.global_transform
	_tvs.append({ "node": screen, "material": material, "window": window, "from": TV_ON + fposmod(_tvs.size() * 0.61, 1.0) * 1.4, "phase": _tvs.size() * 13.7 })


func _halo(parent: Node3D, at: Vector3, color: Color, size: float) -> Sprite3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(0.5, 0.5, 0.5), Color(0.12, 0.12, 0.12), Color.BLACK])
	var round := GradientTexture2D.new()
	round.gradient = gradient
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(0.5, 0.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.disable_fog = true
	material.albedo_texture = round
	material.albedo_color = color
	var sprite := Sprite3D.new()
	sprite.texture = round
	sprite.pixel_size = size / 64.0
	sprite.position = at
	sprite.material_override = material
	sprite.set_meta("color", color)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.visible = false
	parent.add_child(sprite)
	return sprite


func _flicker() -> void:
	# W ulewe robi sie ciemno wczesniej.
	var when := hour + gloom * 1.2
	for lamp: Dictionary in _lamps:
		var since: float = (when - lamp.at) * 40.0
		var on := 1.0
		if since < 0.0:
			on = 0.0
		elif since < 2.0:
			# Rozgrzewa sie i mruga.
			on = 0.35 if fposmod(sin(floorf(_time * 11.0) * 78.2 + lamp.at * 9.0) * 43.7, 1.0) > 0.45 else 0.0
		elif lamp.broken:
			on = 1.0 if fposmod(sin(floorf(_time * 8.0) * 12.9) * 437.5, 1.0) > 0.22 or fposmod(_time, 7.0) > 2.5 else 0.08
		if on == lamp.on:
			continue
		lamp.on = on
		(lamp.light as Light3D).visible = on > 0.0
		(lamp.light as Light3D).light_energy = 9.0 * on
		(lamp.head as MeshInstance3D).material_override = null if on > 0.3 else _off_material
		_set_halo(lamp.halo, on * 0.7)
	var evening := smoothstep(19.6, 20.6, when)
	for light in _evening_lights:
		light.visible = evening > 0.0
		light.light_energy = evening * float(light.get_meta("energy"))
	for glass in _evening_glass:
		glass.visible = evening > 0.25
	for halo in _halos:
		_set_halo(halo, evening * 0.6)
	for tv: Dictionary in _tvs:
		if tv.is_empty():
			continue
		var screen: MeshInstance3D = tv.node
		screen.visible = when > tv.from and not (tv.window as Node3D).visible
		if screen.visible:
			# Kolejne ujecia trwaja od pol sekundy do dwoch, a w srodku obraz lekko drga.
			var shot := int((_time + tv.phase) * 1.3 + sin(_time * 0.7 + tv.phase) * 1.5)
			var color := TV_COLORS[posmod(shot * 7 + int(tv.phase), TV_COLORS.size())]
			(tv.material as StandardMaterial3D).albedo_color = color * (0.72 + 0.06 * sin(_time * 23.0 + tv.phase))


func _set_halo(halo: Sprite3D, strength: float) -> void:
	halo.visible = strength > 0.01
	(halo.material_override as StandardMaterial3D).albedo_color = (halo.get_meta("color") as Color) * strength
