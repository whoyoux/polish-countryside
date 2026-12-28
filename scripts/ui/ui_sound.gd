extends Node
## Dzwieki interfejsu (Kenney, CC0). Glosnosc zalezy od tego, jak czesto dzwiek pada: najechanie
## jest ciche, potwierdzenie wyrazne. Kazde odtworzenie ma lekko inna wysokosc, zeby nie brzmialo jak automat.

enum Cue { HOVER, PRESS, CONFIRM, BACK, TOGGLE, SLIDER, OPEN, CLOSE, ERROR, JOIN, LEAVE }

const FILES := {
	Cue.HOVER: "hover.ogg", Cue.PRESS: "press.ogg", Cue.CONFIRM: "confirm.ogg", Cue.BACK: "back.ogg",
	Cue.TOGGLE: "press.ogg", Cue.SLIDER: "slider.ogg", Cue.OPEN: "open.ogg", Cue.CLOSE: "close.ogg",
	Cue.ERROR: "error.ogg", Cue.JOIN: "join.ogg", Cue.LEAVE: "leave.ogg",
}
const LEVELS_DB := {
	Cue.HOVER: -16.0, Cue.PRESS: -8.0, Cue.CONFIRM: -10.0, Cue.BACK: -8.0, Cue.TOGGLE: -12.0,
	Cue.SLIDER: -16.0, Cue.OPEN: -10.0, Cue.CLOSE: -10.0, Cue.ERROR: -7.0, Cue.JOIN: -6.0, Cue.LEAVE: -8.0,
}
const PITCH_SPREAD := 0.06
## Szybkie przejechanie kursorem po liscie nie moze dac terkotu.
const HOVER_GAP_MS := 45
const SLIDER_GAP_MS := 50
## Zaraz po starcie i po zmianie ekranu kursor sam "najezdza" na nowe przyciski. To nie gest gracza.
const QUIET_AFTER_SCREEN_MS := 200

var _players := {}
var _next_hover := 0
var _next_slider := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	for cue: Cue in FILES:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/sounds/ui/" + String(FILES[cue]))
		player.volume_db = LEVELS_DB[cue]
		player.max_polyphony = 4
		player.bus = SettingsOptions.BUS_UI
		add_child(player)
		_players[cue] = player
	quiet()


func play(cue: Cue, pitch := 1.0) -> void:
	var player: AudioStreamPlayer = _players.get(cue)
	if player == null:
		return
	var now := Time.get_ticks_msec()
	if cue == Cue.HOVER:
		if now < _next_hover:
			return
		_next_hover = now + HOVER_GAP_MS
	elif cue == Cue.SLIDER:
		if now < _next_slider:
			return
		_next_slider = now + SLIDER_GAP_MS
	player.pitch_scale = pitch * randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	player.play()


## Wycisza najechania na chwile, np. po otwarciu nowego ekranu.
func quiet() -> void:
	_next_hover = Time.get_ticks_msec() + QUIET_AFTER_SCREEN_MS
