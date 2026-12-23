class_name PauseMenu
extends CanvasLayer
## Pauza pod klawiszem Esc: powrot, ustawienia, zaproszenia i wyjscie do menu.
## W grze w pojedynke pauza naprawde zatrzymuje swiat i zegar gry (GameClock). Z innymi graczami
## gra toczy sie dalej, a pauza tylko oddaje kursor.

var is_open := false

var _root: Control
var _card: Control
var _about: Label
var _settings: SettingsPanel


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var box := UiKit.centered_panel(_root, 360)
	_card = box.get_parent().get_parent() as Control
	box.add_child(UiKit.label("Pauza", 28, UiKit.INK, true))
	_about = UiKit.label("", 15, UiKit.MUTED)
	box.add_child(_about)
	box.add_child(UiKit.primary(UiKit.button("Wróć do gry", close)))
	box.add_child(UiKit.button("Ustawienia", open_settings))
	if Net.mode == Net.Mode.STEAM:
		box.add_child(UiKit.button("Zaproś znajomych", func(b: Button):
			SteamService.open_invite_overlay()
			UiKit.toast(self, "Otwarto zaproszenia Steam")
			UiKit.cooldown(b)))
	box.add_child(UiKit.button("Wyjdź do menu", func(): LeaveConfirm.ask(_root, _card), UiSound.Cue.BACK))
	Net.players_changed.connect(_update_freeze)


## Koniec sesji przy otwartej pauzie: gra i zegar musza ruszyc dalej.
func _exit_tree() -> void:
	is_open = false
	_update_freeze()
	Player.menu_open = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if is_open:
			close()
		else:
			open()


func open() -> void:
	is_open = true
	_root.visible = true
	Player.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiSound.play(UiSound.Cue.OPEN)
	UiKit.pop_in(_card.get_child(0) as Control)
	_update_freeze()


## Zamyka pauze razem z otwartymi w niej ustawieniami albo pytaniem o wyjscie.
func close() -> void:
	close_settings()
	LeaveConfirm.close(_root, _card)
	is_open = false
	_root.visible = false
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_freeze()


func open_settings() -> void:
	_card.visible = false
	_settings = SettingsPanel.new()
	_settings.closed.connect(close_settings)
	_root.add_child(_settings)


func close_settings() -> void:
	if _settings != null:
		Voice.loopback = false
		_settings.queue_free()
		_settings = null
	_card.visible = true


## Wolane tez przy zmianie listy graczy: gdy ktos dolaczy w trakcie pauzy w pojedynke, gra rusza dalej.
func _update_freeze() -> void:
	var freeze := is_open and Net.is_host() and Net.players.size() <= 1
	_about.text = "Gra jest zatrzymana." if freeze else "Gra toczy się dalej u pozostałych."
	if freeze != GameClock.is_paused():
		GameClock.set_paused(freeze)
		get_tree().paused = freeze
