class_name MainMenu
extends Control
## Menu na tle wsi (MenuBackdrop): przelacza ekrany i odbiera zdarzenia z Net i Steama. Same ekrany sa
## w scripts/ui/menu/ i przy kazdej zmianie buduja sie od nowa. Stan graczy pochodzi z Net.players.

enum Screen { MAIN, BROWSER, LOBBY, CONNECTING, SETTINGS, WARDROBE, RECORDS }

## Ekran zakrywa tlo kartka, wiec tlo ma sie rozmyc.
signal covered(yes: bool)

var visibility := SteamService.Visibility.FRIENDS
var message := ""
var ready_pressed := false
var friends: FriendsList

var _screen := Screen.MAIN
var _root: Control
var _last_player_count := 0
## steam_id -> TextureRecty z jego awatarem. Awatar, ktory dojdzie pozniej, wpisujemy w miejsce,
## zamiast budowac caly ekran od nowa (przy setce znajomych to setka przebudow).
var _avatar_slots := {}


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	# Lista znajomych zyje dluzej niz ekran lobby: pamieta zaproszonych i wpisany nick.
	friends = FriendsList.new(self)
	add_child(friends)
	Net.players_changed.connect(_on_players_changed)
	Net.session_ended.connect(_on_session_ended)
	SteamService.lobby_list_received.connect(_on_lobby_list)
	SteamService.avatar_ready.connect(_on_avatar_ready)
	SteamService.join_requested.connect(_on_join_requested)
	_show(Screen.MAIN)


## Awatar gracza, ktory sam sie uzupelni, gdy Steam go dosle.
func avatar(steam_id: int, avatar_size: int, nick: String) -> Control:
	var frame := UiKit.avatar_rect(SteamService.avatar(steam_id) if steam_id != 0 else null, avatar_size, nick)
	if steam_id != 0:
		if not _avatar_slots.has(steam_id):
			_avatar_slots[steam_id] = []
		_avatar_slots[steam_id].append(frame.get_child(0))
	return frame


func _on_avatar_ready(steam_id: int, texture: Texture2D) -> void:
	for rect in _avatar_slots.get(steam_id, []):
		if is_instance_valid(rect):
			(rect as TextureRect).texture = texture


func show_message(text: String) -> void:
	message = text
	_show(Screen.MAIN)


func _show(screen: Screen) -> void:
	# Animujemy tylko wejscie na nowy ekran, a nie kazda przebudowe (np. gdy ktos zaznaczy gotowosc).
	var entering := screen != _screen or _root == null
	_screen = screen
	_avatar_slots.clear()
	if _root != null:
		_root.queue_free()
	match screen:
		Screen.MAIN: _root = MainScreen.new(self)
		Screen.BROWSER: _root = BrowserScreen.new(self)
		Screen.LOBBY: _root = LobbyScreen.new(self)
		Screen.CONNECTING: _root = ConnectingScreen.new(self)
		Screen.SETTINGS:
			var settings := SettingsPanel.new()
			settings.closed.connect(func(): _show(Screen.MAIN))
			_root = settings
		Screen.WARDROBE:
			var wardrobe := WardrobePage.new()
			wardrobe.closed.connect(func(): _show(Screen.MAIN))
			_root = wardrobe
		Screen.RECORDS:
			var records := RecordsPanel.new()
			records.closed.connect(func(): _show(Screen.MAIN))
			_root = records
	UiKit.full_rect(_root)
	add_child(_root)
	covered.emit(screen != Screen.MAIN)
	if entering:
		UiSound.quiet()
		if screen != Screen.MAIN:
			UiSound.play(UiSound.Cue.OPEN)
			for leaf in _root.find_children("*", "PanelContainer", true, false):
				if leaf is Leaf:
					UiKit.pop_in(leaf as Control)


func host_steam() -> void:
	message = ""
	SaveGame.choose_latest()
	Net.host_steam(visibility)
	_show(Screen.CONNECTING)


func host_ip(port := Net.DEFAULT_PORT) -> void:
	message = ""
	SaveGame.choose_latest()
	if Net.host_enet(port) == OK:
		_show(Screen.LOBBY)


func join_ip(address: String, port := Net.DEFAULT_PORT) -> void:
	message = ""
	if Net.join_enet(address, port) == OK:
		_show(Screen.CONNECTING)


func join_steam(lobby_id: int) -> void:
	message = ""
	Net.join_steam(lobby_id)
	_show(Screen.CONNECTING)


func leave() -> void:
	Net.leave()
	_show(Screen.MAIN)


# --- Zdarzenia ---------------------------------------------------------------

func _on_lobby_list(lobbies: Array) -> void:
	if _root is BrowserScreen:
		(_root as BrowserScreen).fill(lobbies)


func _on_players_changed() -> void:
	var count := Net.players.size()
	if _screen == Screen.LOBBY and count != _last_player_count and _last_player_count > 0:
		UiSound.play(UiSound.Cue.JOIN if count > _last_player_count else UiSound.Cue.LEAVE)
	_last_player_count = count
	if Net.in_game:
		return
	if _screen == Screen.CONNECTING or _screen == Screen.LOBBY:
		if not Net.players.has(Net.local_id()):
			return
		if _screen == Screen.CONNECTING:
			ready_pressed = false
		_show(Screen.LOBBY)


func _on_session_ended(text: String) -> void:
	ready_pressed = false
	# Nowa gra zaczyna jako "Tylko znajomi", zeby nikt obcy nie wszedl przypadkiem.
	visibility = SteamService.Visibility.FRIENDS
	show_message(text)


## Zaproszenie ze Steama. W trakcie gry nie przerywamy jej sami, tylko mowimy, co zrobic.
func _on_join_requested(lobby_id: int) -> void:
	if Net.in_game:
		UiKit.toast(self, "Najpierw wyjdź z tej gry, a potem przyjmij zaproszenie.", false)
		return
	join_steam(lobby_id)


func show_settings() -> void:
	_show(Screen.SETTINGS)


func show_records() -> void:
	_show(Screen.RECORDS)


## Ekran "Twórcy i licencje" zamiast menu glownego. Zwraca panel.
func show_credits() -> CreditsPanel:
	_show(Screen.MAIN)
	_root.queue_free()
	var credits := CreditsPanel.new()
	credits.closed.connect(func(): _show(Screen.MAIN))
	_root = credits
	add_child(credits)
	covered.emit(true)
	UiSound.play(UiSound.Cue.OPEN)
	return credits
