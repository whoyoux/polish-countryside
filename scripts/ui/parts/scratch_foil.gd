class_name ScratchFoil
extends Control
## Srebrna farba do zdrapania: schodzi pod kursorem, a z klawiatury i pada pod moneta, ktora gracz przesuwa.
## Lezy na tym, co ma zakrywac. Sama nie wie, co jest pod spodem.

## Zeszlo jeszcze troche farby.
signal scratched

const SHADER := preload("res://assets/shaders/scratch_foil.gdshader")
## Maska jest mniejsza niz ekran, bo i tak ma miekki brzeg.
const SCALE := 0.5
## Samo przejechanie kursorem drapie cienko, a z wcisnietym przyciskiem szeroko.
const THIN := 17.0
const WIDE := 30.0
const COIN_SPEED := 620.0
const STICK_DEAD_ZONE := 0.25
## Tyle sekund po ostatnim ruchu sypia sie jeszcze wiorki.
const FLAKES_AFTER := 0.06

var enabled := true:
	set(value):
		enabled = value
		_show_cursor(not value or not _hovered)
		if has_node("Coin"):
			(get_node("Coin") as Control).queue_redraw()

var _mask: Image
var _texture: ImageTexture
## Szerokosc -> [ksztalt, pusty obrazek tej samej wielkosci do wklejenia].
var _brushes := {}
var _coin := Vector2.INF
var _hovered := false
var _since := 1.0
var _flakes: CPUParticles2D
var _sound: AudioStreamPlayer


func _init(area: Vector2) -> void:
	custom_minimum_size = area
	size = area
	mouse_filter = Control.MOUSE_FILTER_STOP
	var points := Vector2i(area * SCALE)
	_mask = Image.create_empty(points.x, points.y, false, Image.FORMAT_RGBA8)
	_mask.fill(Color.WHITE)
	_texture = ImageTexture.create_from_image(_mask)
	var paint := ColorRect.new()
	paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(paint)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("mask", _texture)
	look.set_shader_parameter("area", area)
	paint.material = look
	add_child(paint)
	for width: float in [THIN, WIDE]:
		var brush := _make_brush(roundi(width * SCALE))
		_brushes[width] = [brush, Image.create_empty(brush.get_width(), brush.get_height(), false, Image.FORMAT_RGBA8)]
	mouse_entered.connect(func():
		_hovered = true
		_show_cursor(not enabled))
	mouse_exited.connect(func():
		_hovered = false
		_coin = Vector2.INF
		_show_cursor(true)
		queue_redraw())


func _ready() -> void:
	_flakes = CPUParticles2D.new()
	_flakes.emitting = false
	_flakes.amount = 34
	_flakes.lifetime = 0.7
	_flakes.direction = Vector2.UP
	_flakes.spread = 70.0
	_flakes.initial_velocity_min = 60.0
	_flakes.initial_velocity_max = 210.0
	_flakes.gravity = Vector2(0, 900)
	_flakes.scale_amount_min = 2.0
	_flakes.scale_amount_max = 6.0
	_flakes.color = Color("aeb6bb")
	_flakes.hue_variation_max = 0.02
	add_child(_flakes)
	# Moneta nad farba i wiorkami.
	var coin := Control.new()
	coin.name = "Coin"
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.draw.connect(_draw_coin.bind(coin))
	add_child(coin)
	if DisplayServer.get_name() != "headless":
		_sound = AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load("res://assets/sounds/ambient/scratch_loop.ogg")
		stream.loop = true
		_sound.stream = stream
		_sound.volume_db = -60.0
		_sound.bus = SettingsOptions.BUS_UI
		_sound.autoplay = true
		add_child(_sound)


func _exit_tree() -> void:
	_show_cursor(true)


## Nad farba zamiast strzalki jest moneta.
func _show_cursor(shown: bool) -> void:
	if not Player.test_control and Player.menu_open and is_inside_tree():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if shown else Input.MOUSE_MODE_HIDDEN


## Nowa, cala zdrapka.
func cover() -> void:
	_mask.fill(Color.WHITE)
	_texture.update(_mask)
	enabled = true


## Zdejmuje farbe z prostokata.
func clear(area: Rect2) -> void:
	_mask.fill_rect(Rect2i(Rect2(area.position * SCALE, area.size * SCALE)), Color.TRANSPARENT)
	_texture.update(_mask)


## Jaka czesc prostokata juz widac, od 0 do 1.
func uncovered(area: Rect2) -> float:
	var bare := 0
	for x in 8:
		for y in 6:
			var at := Vector2i((area.position + area.size * Vector2((x + 0.5) / 8.0, (y + 0.5) / 6.0)) * SCALE)
			bare += 1 if _mask.get_pixelv(at).a < 0.5 else 0
	return bare / 48.0


## Pociagniecie moneta od `from` do `to`.
func scratch(from: Vector2, to: Vector2, width := WIDE) -> void:
	if not enabled:
		return
	var brush: Image = _brushes[width][0]
	var half := brush.get_size() / 2
	var steps := maxi(1, ceili(from.distance_to(to) / (width * 0.4)))
	for i in steps + 1:
		var at := Vector2i(from.lerp(to, float(i) / steps) * SCALE)
		_mask.blit_rect_mask(_brushes[width][1], brush, Rect2i(Vector2i.ZERO, brush.get_size()), at - half)
	_texture.update(_mask)
	_since = 0.0
	scratched.emit()


## Kolko z poszarpanym brzegiem.
static func _make_brush(radius: int) -> Image:
	var brush := Image.create_empty(radius * 2 + 1, radius * 2 + 1, false, Image.FORMAT_RGBA8)
	for x in brush.get_width():
		for y in brush.get_height():
			var away := Vector2(x - radius, y - radius)
			var edge := radius * (0.88 + 0.12 * sin(away.angle() * 7.0))
			if away.length() <= edge:
				brush.set_pixel(x, y, Color.WHITE)
	return brush


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		scratch(motion.position - motion.relative, motion.position, WIDE if motion.button_mask & MOUSE_BUTTON_MASK_LEFT else THIN)
		_move_coin(motion.position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		scratch((event as InputEventMouseButton).position, (event as InputEventMouseButton).position)


func _move_coin(at: Vector2) -> void:
	_coin = at
	(get_node("Coin") as Control).queue_redraw()


func _process(delta: float) -> void:
	_since += delta
	if enabled and is_visible_in_tree():
		_steer(delta)
	_flakes.emitting = _since < FLAKES_AFTER and _coin != Vector2.INF
	if _coin != Vector2.INF:
		_flakes.position = _coin
	if _sound != null:
		_sound.volume_db = move_toward(_sound.volume_db, -7.0 if _since < 0.1 else -60.0, delta * 500.0)


## Klawisze chodu albo lewa galka przesuwaja monete.
func _steer(delta: float) -> void:
	var way := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	for pad in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() > STICK_DEAD_ZONE:
			way = stick.limit_length()
	if way == Vector2.ZERO:
		return
	var from := _coin if _coin != Vector2.INF else size / 2.0
	var to := (from + way * COIN_SPEED * delta).clamp(Vector2.ZERO, size)
	scratch(from, to)
	_move_coin(to)


func _draw_coin(coin: Control) -> void:
	if _coin == Vector2.INF or not enabled:
		return
	coin.draw_circle(_coin, 21.0, Color("8a6516"), true, -1.0, true)
	coin.draw_circle(_coin, 19.0, Color("f0c64a"), true, -1.0, true)
	coin.draw_circle(_coin, 14.5, Color("c9973a"), false, 2.0, true)
	var font := UiKit.head_font(26)
	coin.draw_string(font, _coin + Vector2(-14, 9), "zł", HORIZONTAL_ALIGNMENT_CENTER, 28, 26, Color("8a6516"))
