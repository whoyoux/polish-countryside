class_name DrunkView
extends CanvasLayer
## Promile, kac i trzezwienie na obrazie. Sile ustawia gracz (drunk_effects), a cenowki sa nad ta warstwa.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
## Zmiany sa powolne, bo lyk nie dziala od razu.
const EASE_SECONDS := 2.5
const BEAT_SECONDS := 0.95
const HANGOVER_FROM := 20.0
## Od tej czesci skali opadaja powieki.
const SLEEPY_FROM := 0.75

var life: Life
## Tylko do zrzutow: powieki nie opadaja akurat w tej chwili.
var keep_eyes_open := false

var _rect: ColorRect
var _drunk := 0.0
var _hangover := 0.0
var _panic := 0.0
var _beat := 0.0
var _beat_in := 0.0
var _blink_in := 5.0
var _blink := 0.0


func _ready() -> void:
	layer = 1
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/drunk_view.gdshader")
	_rect.material = material
	_rect.visible = false
	add_child(_rect)


func _process(delta: float) -> void:
	var zul := life.local_zul() if is_instance_valid(life) else null
	if zul == null:
		return
	var step := delta / EASE_SECONDS
	_drunk = move_toward(_drunk, zul.sway(), step)
	_hangover = move_toward(_hangover, clampf((zul.hangover - HANGOVER_FROM) / (ZulState.MAX_STAT - HANGOVER_FROM), 0.0, 1.0), step)
	var danger := clampf(zul.sober_seconds / ZulState.SOBER_LIMIT, 0.0, 1.0) if zul.can_act() else 0.0
	_panic = move_toward(_panic, 0.25 + 0.75 * danger if danger > 0.0 else 0.0, step)
	_pound(delta, danger)
	_blink_slowly(delta)
	var strength := float(Settings.value("drunk_effects"))
	_rect.visible = strength > 0.0 and _drunk + _hangover + _panic > 0.01
	if not _rect.visible:
		return
	var material := _rect.material as ShaderMaterial
	material.set_shader_parameter("drunk", _drunk * strength)
	material.set_shader_parameter("hangover", _hangover * strength)
	material.set_shader_parameter("panic", _panic * strength)
	material.set_shader_parameter("beat", _beat)
	material.set_shader_parameter("lids", _blink * strength)


## Serce bije tym szybciej, im mniej czasu zostalo.
func _pound(delta: float, danger: float) -> void:
	_beat = maxf(_beat - delta * 2.6, 0.0)
	if danger <= 0.0:
		return
	_beat_in -= delta
	if _beat_in <= 0.0:
		_beat_in = BEAT_SECONDS * lerpf(1.25, 0.6, danger)
		_beat = 1.0
		var player := life.world.local_player()
		if player != null and not Player.menu_open:
			GameSound.play(GameSound.Kind.HEARTBEAT, player, player.camera.global_position, lerpf(-12.0, 0.0, danger))


## Mocno pijany przymyka oczy na sekunde, coraz czesciej.
func _blink_slowly(delta: float) -> void:
	var sleepy := smoothstep(SLEEPY_FROM, 1.0, _drunk)
	if sleepy <= 0.0 or keep_eyes_open:
		_blink = move_toward(_blink, 0.0, delta * 2.0)
		return
	_blink_in -= delta
	if _blink_in < -1.1:
		_blink_in = randf_range(3.0, 8.0) * lerpf(1.3, 0.6, sleepy)
	_blink = 0.85 * sin(clampf(-_blink_in / 1.1, 0.0, 1.0) * PI) if _blink_in < 0.0 else 0.0
