class_name PauseMenu
extends CanvasLayer
## Pauza pod klawiszem Esc: powrot, ustawienia, zaproszenia i wyjscie do menu.
## W grze w pojedynke pauza naprawde zatrzymuje swiat i zegar gry (GameClock). Z innymi graczami
## gra toczy sie dalej, a pauza tylko oddaje kursor.

## Statyczne, bo pyta o to tez ekran miasta (TownMenu), ktory lezy pod pauza.
static var is_open := false

var _root: Control
var _card: Control
var _about: Label
var _title: Control
var _settings: SettingsPanel


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	_root.add_child(UiKit.shade(0.45))
	_card = Control.new()
	UiKit.full_rect(_card)
	_root.add_child(_card)
	_title = UiKit.sheet(UiKit.tilted_paper(UiKit.RED, [22, 22, 36, 20]))
	_title.position = Vector2(48, 60)
	_title.rotation_degrees = -3
	var name_text := UiKit.head("Pauza", 136, UiKit.WHITE, true)
	name_text.uppercase = true
	_title.add_child(name_text)
	_card.add_child(_title)
	_about = UiKit.label("", 22, UiKit.BLACK, true)
	var note := UiKit.badge(_about, UiKit.YELLOW, [16, 9])
	note.position = Vector2(67, 226)
	_card.add_child(note)
	var column := UiKit.vbox(8)
	column.position = Vector2(48, 302)
	column.custom_minimum_size.x = 448
	_card.add_child(column)
	column.add_child(_offer("Wróć do gry", close, true))
	column.add_child(_offer("Ustawienia", open_settings))
	if Net.mode == Net.Mode.STEAM:
		var invite := _offer("Zaproś znajomych", Callable())
		invite.pressed.connect(func():
			SteamService.open_invite_overlay()
			UiKit.toast(self, "Otwarto zaproszenia Steam")
			UiKit.cooldown(invite))
		column.add_child(invite)
	column.add_child(_offer("Wyjdź do menu", func(): LeaveConfirm.ask(_root, _card)))
	Net.players_changed.connect(_update_freeze)


func _offer(text: String, action: Callable, main := false) -> OfferCard:
	var card := OfferCard.new(text, "", 74 if main else 51, main)
	card.custom_minimum_size.y = 112 if main else 76
	if action.is_valid():
		card.pressed.connect(action)
	return card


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
	UiKit.pop_in(_title, 0.0, Vector2(0.7, 0.7))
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
