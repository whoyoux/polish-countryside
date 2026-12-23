class_name MainMenu
extends Control
## Menu glowne, lista publicznych lobby i ekran lobby, na tle polany (MenuBackdrop).
## Ekrany sa budowane w kodzie i przelaczane przez _show(). Stan graczy pochodzi z Net.players.

enum Screen { MAIN, BROWSER, LOBBY, CONNECTING, SETTINGS }

const COLUMN_X := 72.0
const COLUMN_WIDTH := 380.0

var _screen := Screen.MAIN
var _root: Control
var _message := ""
## Zaproszeni znajomi: id -> czas zaproszenia. Ponowne zaproszenie dopiero po INVITE_COOLDOWN.
var _invited := {}
const INVITE_COOLDOWN := 30.0
var _visibility := SteamService.Visibility.FRIENDS
var _ready_pressed := false
var _ip_open := false
var _main_column: VBoxContainer
var _last_player_count := 0
## steam_id -> TextureRecty z jego awatarem. Awatar, ktory dojdzie pozniej, wpisujemy w miejsce,
## zamiast budowac caly ekran od nowa (przy setce znajomych to setka przebudow).
var _avatar_slots := {}
var _friend_query := ""
## peer_id -> napis "mowi" w wierszu lobby.
var _speaking_marks := {}
var _friends_list: VBoxContainer
var _friends_refresh: Timer
## Status znajomych zmienil sie, gdy menu bylo ukryte (w trakcie gry).
var _friends_dirty := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	Net.players_changed.connect(_on_players_changed)
	Net.session_ended.connect(_on_session_ended)
	SteamService.lobby_list_received.connect(_on_lobby_list)
	SteamService.avatar_ready.connect(_on_avatar_ready)
	SteamService.join_requested.connect(_on_join_requested)
	Voice.speaking_changed.connect(func(id: int, speaking: bool):
		var mark: Control = _speaking_marks.get(id)
		if mark != null and is_instance_valid(mark):
			mark.visible = speaking)
	# Zmiany statusu znajomych przychodza seriami, wiec odswiezamy liste najwyzej raz na sekunde.
	_friends_refresh = Timer.new()
	_friends_refresh.one_shot = true
	_friends_refresh.wait_time = 1.0
	_friends_refresh.timeout.connect(_fill_friends)
	add_child(_friends_refresh)
	SteamService.friends_changed.connect(_on_friends_changed)
	# W trakcie gry menu jest ukryte. Lista odswieza sie dopiero, gdy menu wroci na ekran.
	visibility_changed.connect(func():
		if visible and _friends_dirty:
			_friends_dirty = false
			_fill_friends())
	_show(Screen.MAIN)


## Przebudowa listy znajomych (awatary, wiersze) potrafi zajac kilka klatek, wiec w trakcie gry,
## gdy menu jest ukryte, tylko zapamietujemy, ze trzeba ja odswiezyc.
func _on_friends_changed() -> void:
	if _friends_list == null:
		return
	if not is_visible_in_tree():
		_friends_dirty = true
	elif _friends_refresh.is_stopped():
		_friends_refresh.start()


## Awatar gracza, ktory sam sie uzupelni, gdy Steam go dosle.
func _avatar(steam_id: int, size: int, round := false, border := 3) -> Control:
	var frame := UiKit.avatar_rect(SteamService.avatar(steam_id), size, round, border)
	if steam_id != 0:
		if not _avatar_slots.has(steam_id):
			_avatar_slots[steam_id] = []
		_avatar_slots[steam_id].append(frame.get_child(0))
	return frame


func _on_avatar_ready(steam_id: int, texture: Texture2D) -> void:
	for rect: TextureRect in _avatar_slots.get(steam_id, []):
		if is_instance_valid(rect):
			rect.texture = texture


func show_message(message: String) -> void:
	_message = message
	_show(Screen.MAIN)


func _show(screen: Screen) -> void:
	# Animujemy tylko wejscie na nowy ekran, a nie kazda przebudowe (np. gdy ktos zaznaczy gotowosc).
	var entering := screen != _screen or _root == null
	_screen = screen
	_avatar_slots.clear()
	_speaking_marks.clear()
	_friends_list = null
	var fading: Control = null
	if _root != null:
		# Zamykane ustawienia znikaja szybko na wierzchu, a menu pod nimi stoi juz gotowe.
		if entering and _root.has_meta("fade_out"):
			fading = _root
		else:
			_root.queue_free()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	if fading != null:
		move_child(fading, -1)
		_fade_out(fading)
	match screen:
		Screen.MAIN: _build_main()
		Screen.BROWSER: _build_browser()
		Screen.LOBBY: _build_lobby()
		Screen.CONNECTING: _build_connecting()
		Screen.SETTINGS:
			_dim()
			var settings := SettingsPanel.new()
			settings.closed.connect(func(): _show(Screen.MAIN))
			_root.add_child(settings)
			_root.set_meta("fade_out", true)
	if entering:
		UiSound.quiet()
		_animate_entry(screen)


## Wejscie ekranu. Menu glowne pokazuje sie od razu, na pozostalych ekranach karty tylko krotko sie pojawiaja.
func _animate_entry(screen: Screen) -> void:
	if screen == Screen.MAIN:
		return
	UiSound.play(UiSound.Cue.OPEN)
	for card: Node in _root.find_children("*", "PanelContainer", true, false):
		var parent := card.get_parent()
		if parent is CenterContainer or parent.get_parent() is CenterContainer:
			UiKit.pop_in(card as Control)


func _fade_out(old: Control) -> void:
	old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in old.find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := old.create_tween()
	tween.tween_property(old, "modulate:a", 0.0, 0.12)
	tween.tween_callback(old.queue_free)


# --- Wspolne elementy ---------------------------------------------------------

## Przyciemnienie od lewej, zeby tytul i przyciski byly czytelne na tle sceny.
func _left_shade() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.09, 0.05, 0.03, 0.82))
	gradient.set_color(1, Color(0.09, 0.05, 0.03, 0.0))
	gradient.set_offset(1, 1.0)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(1, 0)
	var shade := TextureRect.new()
	shade.texture = texture
	shade.anchor_bottom = 1.0
	shade.offset_right = 760
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_root.add_child(shade)


func _dim() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.04, 0.02, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)


func _account_chip() -> void:
	const AVATAR := 36
	var chip := PanelContainer.new()
	var style := UiKit.chip(AVATAR)
	if not SteamService.active:
		style.content_margin_left = style.content_margin_right
	chip.add_theme_stylebox_override("panel", style)
	chip.anchor_left = 1.0
	chip.anchor_right = 1.0
	chip.offset_top = 24
	chip.offset_right = -24
	chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var row := UiKit.hbox(10)
	if SteamService.active:
		# Okragly awatar bez obrysu: jego luk jest wspolsrodkowy z lukiem pigulki.
		row.add_child(_avatar(SteamService.steam_id, AVATAR, true, 0))
		row.add_child(UiKit.name_label(SteamService.persona_name, 18, UiKit.CREAM, true))
	else:
		var off := UiKit.label("Steam wyłączony", 16, UiKit.CREAM_DARK)
		off.custom_minimum_size.y = AVATAR
		off.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(off)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	chip.add_child(row)
	_root.add_child(chip)


func _message_pill(parent: Control) -> void:
	if _message.is_empty():
		return
	UiSound.play(UiSound.Cue.ERROR)
	var pill := PanelContainer.new()
	var box := UiKit.chip()
	box.bg_color = Color(UiKit.BAD, 0.92)
	box.content_margin_left = 16
	pill.add_theme_stylebox_override("panel", box)
	var text := UiKit.label(_message, 16, UiKit.CREAM, true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pill.add_child(text)
	parent.add_child(pill)


## Dwa przyciski do wyboru widocznosci lobby. Zwraca wiersz do wstawienia.
func _visibility_toggle(on_change: Callable) -> Control:
	return UiKit.segmented([[SteamService.Visibility.FRIENDS, "Tylko znajomi"], [SteamService.Visibility.PUBLIC, "Publiczna"]],
		_visibility, func(value):
			_visibility = value
			on_change.call())


# --- Menu glowne ------------------------------------------------------------

func _build_main() -> void:
	_left_shade()
	_account_chip()

	var column := UiKit.vbox(14)
	column.position = Vector2(COLUMN_X, 0)
	column.anchor_top = 0.5
	column.anchor_bottom = 0.5
	column.offset_left = COLUMN_X
	column.offset_right = COLUMN_X + COLUMN_WIDTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(column)

	_main_column = column
	var logo := UiKit.vbox(-26)
	for word in String(ProjectSettings.get_setting("application/config/name")).to_upper().split(" ", false):
		var line := UiKit.title(word, 76)
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		logo.add_child(line)
	column.add_child(logo)
	_sway(logo)
	column.add_child(_spacer(18))

	if SteamService.active:
		# Najpierw wybor, kto moze dolaczyc, potem przycisk, ktory tworzy gre z tym wyborem.
		var choice := UiKit.vbox(6)
		var caption := UiKit.label("Kto może dołączyć do nowej gry", 15, UiKit.CREAM, true)
		caption.add_theme_color_override("font_outline_color", UiKit.INK)
		caption.add_theme_constant_override("outline_size", 5)
		choice.add_child(caption)
		choice.add_child(_visibility_toggle(func(): _show(Screen.MAIN)))
		column.add_child(choice)
		column.add_child(UiKit.primary(UiKit.button("Stwórz grę", func():
			_message = ""
			Net.host_steam(_visibility)
			_show(Screen.CONNECTING))))
		column.add_child(UiKit.button("Dołącz do publicznej gry", func():
			_message = ""
			_show(Screen.BROWSER)))
	else:
		column.add_child(_ip_card(true))
	var more := UiKit.hbox(10)
	for button: Button in [UiKit.button("Ustawienia", show_settings), UiKit.button("Twórcy", show_credits)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.add_child(button)
	column.add_child(more)
	column.add_child(UiKit.button("Wyjdź", func(): get_tree().quit(), UiSound.Cue.BACK))
	_message_pill(column)

	var version := UiKit.label(tr("wersja %s") % ProjectSettings.get_setting("application/config/version", "dev"), 14, Color(UiKit.CREAM, 0.7))
	version.anchor_top = 1.0
	version.anchor_bottom = 1.0
	version.offset_left = 24
	version.offset_top = -40
	_root.add_child(version)

	if SteamService.active and OS.is_debug_build():
		var corner := UiKit.vbox(10)
		corner.anchor_left = 1.0
		corner.anchor_right = 1.0
		corner.anchor_top = 1.0
		corner.anchor_bottom = 1.0
		corner.offset_right = -24
		corner.offset_bottom = -24
		corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
		corner.alignment = BoxContainer.ALIGNMENT_END
		if _ip_open:
			corner.add_child(_ip_card(false))
		var toggle := UiKit.button("Gra po IP (testy)" if not _ip_open else "Schowaj", func():
			_ip_open = not _ip_open
			_show(Screen.MAIN))
		toggle.add_theme_font_size_override("font_size", 15)
		toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
		corner.add_child(toggle)
		_root.add_child(corner)


## Tytul delikatnie sie kolysze.
func _sway(logo: Control) -> void:
	logo.resized.connect(func(): logo.pivot_offset = Vector2(logo.size.x * 0.3, 0))
	var tween := logo.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(logo, "rotation_degrees", 1.6, 1.8).from(-1.6)
	tween.tween_property(logo, "rotation_degrees", -1.6, 1.8)


## Karta gry po IP. Bez Steama to jedyna droga, wiec pokazuje tez nick.
func _ip_card(with_name: bool) -> Control:
	var panel := PanelContainer.new()
	var box := UiKit.vbox(10)
	panel.add_child(box)
	panel.custom_minimum_size.x = COLUMN_WIDTH
	box.add_child(UiKit.label("Gra po IP", 22, UiKit.INK, true))
	box.add_child(UiKit.label("Do testów na jednym komputerze albo w sieci lokalnej.", 15, UiKit.MUTED))
	if with_name:
		var name_edit := LineEdit.new()
		name_edit.placeholder_text = "Twój nick"
		name_edit.text = Settings.player_value("name", tr("Gracz"))
		name_edit.max_length = 24
		name_edit.text_changed.connect(func(text: String): Settings.set_player_value("name", text.strip_edges()))
		box.add_child(name_edit)
	var address := LineEdit.new()
	address.text = "127.0.0.1"
	box.add_child(address)
	var row := UiKit.hbox(10)
	var host := UiKit.primary(UiKit.button("Hostuj", func(): host_ip()))
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(host)
	var join := UiKit.button("Dołącz", func(): join_ip(address.text.strip_edges()))
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(join)
	box.add_child(row)
	return panel


func host_ip(port := Net.DEFAULT_PORT) -> void:
	_message = ""
	if Net.host_enet(port) == OK:
		_show(Screen.LOBBY)


func join_ip(address: String, port := Net.DEFAULT_PORT) -> void:
	_message = ""
	if Net.join_enet(address, port) == OK:
		_show(Screen.CONNECTING)


func _spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	return c


# --- Lista publicznych lobby ------------------------------------------------

var _browser_list: VBoxContainer
var _browser_status: Label


func _build_browser() -> void:
	_dim()
	var box := UiKit.centered_panel(_root, 600)
	box.add_child(UiKit.label("Publiczne gry", 30, UiKit.INK, true))
	_browser_status = UiKit.label("Szukam gier…", 16, UiKit.MUTED)
	box.add_child(_browser_status)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 300
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_browser_list = UiKit.vbox(10)
	_browser_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(UiKit.scroll_padding(_browser_list))
	box.add_child(scroll)
	var buttons := UiKit.hbox()
	buttons.add_child(UiKit.button("Wróć", func(): _show(Screen.MAIN), UiSound.Cue.BACK))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	buttons.add_child(UiKit.button("Odśwież", func():
		_browser_status.text = "Szukam gier…"
		SteamService.request_public_lobbies()))
	box.add_child(buttons)
	SteamService.request_public_lobbies()


func _on_lobby_list(lobbies: Array) -> void:
	if _screen != Screen.BROWSER or _browser_list == null:
		return
	for child in _browser_list.get_children():
		child.queue_free()
	_browser_status.text = "Nikt teraz nie gra publicznie. Stwórz własną grę albo odśwież za chwilę." if lobbies.is_empty() else tr("Znalezione gry: %d") % lobbies.size()
	for lobby: Dictionary in lobbies:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UiKit.row_box())
		var line := UiKit.hbox(12)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		var title := UiKit.name_label(String(lobby.name) if not String(lobby.name).is_empty() else tr("Gra bez nazwy"), 19, UiKit.INK, true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.add_child(title)
		line.add_child(UiKit.label("%d / %d" % [lobby.members, lobby.max], 17, UiKit.MUTED))
		var join := UiKit.primary(UiKit.button("Dołącz", func():
			Net.join_steam(int(lobby.id))
			_show(Screen.CONNECTING)))
		join.disabled = int(lobby.members) >= int(lobby.max)
		line.add_child(join)
		row.add_child(line)
		_browser_list.add_child(row)


# --- Laczenie ------------------------------------------------------------

func _build_connecting() -> void:
	_dim()
	var box := UiKit.centered_panel(_root, 380)
	box.add_child(UiKit.label("Łączenie…", 28, UiKit.INK, true))
	box.add_child(UiKit.label("To potrwa chwilę.", 16, UiKit.MUTED))
	box.add_child(UiKit.button("Anuluj", func():
		Net.leave()
		_show(Screen.MAIN), UiSound.Cue.BACK))


# --- Lobby -----------------------------------------------------------------

func _build_lobby() -> void:
	_dim()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var row := UiKit.hbox(20)
	center.add_child(row)

	var main := PanelContainer.new()
	main.custom_minimum_size.x = 520
	row.add_child(main)
	var box := UiKit.vbox(12)
	main.add_child(box)
	box.add_child(UiKit.label("Lobby", 32, UiKit.INK, true))
	var hint := "Zaproś znajomych i zacznij, gdy wszyscy będą gotowi." if Net.is_host() else "Zaznacz gotowość. Gospodarz zaczyna grę."
	box.add_child(UiKit.label(hint, 16, UiKit.MUTED))

	var ids := Net.players.keys()
	ids.sort_custom(func(a, b): return Net.players[a].slot < Net.players[b].slot)
	for id: int in ids:
		box.add_child(_player_row(id, Net.players[id]))
	for i in Net.MAX_PLAYERS - ids.size():
		var empty := PanelContainer.new()
		var style := UiKit.row_box()
		style.bg_color = Color(UiKit.CREAM_DARK, 0.5)
		style.border_color = Color(UiKit.INK, 0.25)
		style.content_margin_top = 18
		style.content_margin_bottom = 18
		empty.add_theme_stylebox_override("panel", style)
		empty.add_child(UiKit.label("Wolne miejsce", 16, Color(UiKit.MUTED, 0.8)))
		box.add_child(empty)

	if Net.is_host() and Net.mode == Net.Mode.STEAM:
		box.add_child(UiKit.label("Kto może dołączyć", 16, UiKit.MUTED, true))
		box.add_child(_visibility_toggle(func():
			SteamService.set_visibility(_visibility)
			_show(Screen.LOBBY)))

	var buttons := UiKit.hbox(10)
	# "Wyjdź" z lobby to po angielsku "Leave", a nie "Quit" jak w menu glownym: osobny kontekst tlumaczenia.
	var leave := UiKit.button(tr("Wyjdź", "lobby"), func():
		Net.leave()
		_show(Screen.MAIN), UiSound.Cue.BACK)
	leave.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	buttons.add_child(leave)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	if Net.mode == Net.Mode.STEAM:
		buttons.add_child(UiKit.button("Zaproś", func(b: Button):
			SteamService.open_invite_overlay()
			UiKit.toast(self, "Otwarto zaproszenia Steam")
			UiKit.cooldown(b)))
	if Net.is_host():
		var start := UiKit.primary(UiKit.button("Start", func(): Net.start_game()))
		start.disabled = not Net.can_start()
		buttons.add_child(start)
	else:
		var ready := UiKit.button("Nie jestem gotowy" if _ready_pressed else "Gotowy", func():
			_ready_pressed = not _ready_pressed
			Net.set_ready(_ready_pressed)
			UiKit.toast(self, "Gotowe, czekamy na gospodarza" if _ready_pressed else "Już nie jesteś gotowy"))
		if not _ready_pressed:
			UiKit.primary(ready)
		buttons.add_child(ready)
	box.add_child(buttons)

	if Net.mode == Net.Mode.STEAM:
		row.add_child(_friends_panel())


func _player_row(id: int, info: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_box(id == Net.local_id()))
	var line := UiKit.hbox(12)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(_avatar(int(info.steam_id), 40))
	var title := UiKit.name_label(String(info.name), 19, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(title)
	var talking := UiKit.label("mówi", 15, UiKit.GOOD, true)
	talking.visible = Voice.is_speaking(id)
	_speaking_marks[id] = talking
	line.add_child(talking)
	var state := "Gospodarz" if id == 1 else ("Gotowy" if info.ready else "Czeka")
	var color := UiKit.AMBER_DARK if id == 1 else (UiKit.GOOD if info.ready else UiKit.MUTED)
	line.add_child(UiKit.label(state, 16, color, true))
	panel.add_child(line)
	return panel


func _friends_panel() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	var box := UiKit.vbox(10)
	panel.add_child(box)
	box.add_child(UiKit.label("Znajomi", 30, UiKit.INK, true))
	var search := LineEdit.new()
	search.placeholder_text = "Szukaj po nicku…"
	search.text = _friend_query
	search.clear_button_enabled = true
	search.text_changed.connect(func(text: String):
		_friend_query = text
		_fill_friends())
	box.add_child(search)
	# Lista zajmuje cala wysokosc karty, ktora wyrownuje sie do karty lobby obok.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 200
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_friends_list = UiKit.vbox(6)
	_friends_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(UiKit.scroll_padding(_friends_list, 8))
	box.add_child(scroll)
	_fill_friends()
	return panel


## Wypelnia liste znajomych od nowa (po wpisaniu nicku albo zmianie statusow).
func _fill_friends() -> void:
	if _friends_list == null or not is_instance_valid(_friends_list):
		return
	for child in _friends_list.get_children():
		child.queue_free()
	var query := _friend_query.strip_edges().to_lower()
	var shown := 0
	var last_status := -1
	for friend: Dictionary in SteamService.friends():
		if not query.is_empty() and not String(friend.name).to_lower().contains(query):
			continue
		var status: int = friend.status
		if status != last_status:
			last_status = status
			var header := UiKit.label(SteamService.FRIEND_STATUS_TEXT[status], 14, UiKit.MUTED, true)
			header.uppercase = true
			_friends_list.add_child(header)
		_friends_list.add_child(_friend_row(friend))
		shown += 1
	if shown == 0:
		var none := UiKit.label("Nikogo nie znaleziono." if not query.is_empty() else "Brak znajomych na Steamie.", 16, UiKit.MUTED)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_friends_list.add_child(none)


const STATUS_COLORS: Array[Color] = [Color("4f9a3a"), Color("3d7dd8"), Color("4f9a3a"), Color("9a8a78")]


func _friend_row(friend: Dictionary) -> Control:
	var status: int = friend.status
	var offline := status == SteamService.FriendStatus.OFFLINE
	var line := UiKit.hbox(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var avatar := _avatar(int(friend.id), 36)
	# Kolorowa kropka statusu w rogu awatara.
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(40, 40)
	holder.add_child(avatar)
	avatar.position = Vector2(0, 2)
	var dot := Panel.new()
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = STATUS_COLORS[status]
	dot_style.set_corner_radius_all(7)
	dot_style.set_border_width_all(2)
	dot_style.border_color = UiKit.CREAM
	dot.add_theme_stylebox_override("panel", dot_style)
	dot.size = Vector2(14, 14)
	dot.position = Vector2(28, 28)
	holder.add_child(dot)
	line.add_child(holder)
	var texts := UiKit.vbox(-2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := UiKit.name_label(String(friend.name), 17, UiKit.INK, true)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(title)
	texts.add_child(UiKit.label(SteamService.FRIEND_STATUS_TEXT[status], 13, STATUS_COLORS[status]))
	line.add_child(texts)
	if not offline:
		var friend_id := int(friend.id)
		var friend_name := String(friend.name)
		var invite := UiKit.button("Zaproś", func(b: Button):
			if SteamService.invite_friend(friend_id):
				_invited[friend_id] = Time.get_ticks_msec() / 1000.0
				b.text = "Wysłano"
				b.disabled = true
				UiKit.toast(self, tr("Zaproszenie wysłane: %s") % friend_name)
			else:
				UiKit.toast(self, "Nie udało się wysłać zaproszenia", false))
		# Zaproszony niedawno: przycisk zostaje wylaczony, nawet gdy lista sie odswiezy.
		if Time.get_ticks_msec() / 1000.0 - float(_invited.get(friend_id, -1000.0)) < INVITE_COOLDOWN:
			invite.text = "Wysłano"
			invite.disabled = true
		invite.add_theme_font_size_override("font_size", 15)
		line.add_child(invite)
	else:
		line.modulate.a = 0.6
	return line


# --- Zdarzenia ---------------------------------------------------------------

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
			_ready_pressed = false
		_show(Screen.LOBBY)


func _on_session_ended(message: String) -> void:
	_ready_pressed = false
	show_message(message)


## Zaproszenie ze Steama. W trakcie gry nie przerywamy jej sami, tylko mowimy, co zrobic.
func _on_join_requested(lobby_id: int) -> void:
	if Net.in_game:
		UiKit.toast(self, "Najpierw wyjdź z tej gry, a potem przyjmij zaproszenie.", false)
		return
	_message = ""
	Net.join_steam(lobby_id)
	_show(Screen.CONNECTING)


func show_settings() -> void:
	_show(Screen.SETTINGS)


## Ekran "Twórcy i licencje" nad menu glownym. Zwraca panel.
func show_credits() -> CreditsPanel:
	_show(Screen.MAIN)
	_dim()
	var credits := CreditsPanel.new()
	credits.closed.connect(func(): _show(Screen.MAIN))
	_root.add_child(credits)
	UiSound.play(UiSound.Cue.OPEN)
	UiKit.pop_in(credits.get_child(0) as Control)
	return credits
