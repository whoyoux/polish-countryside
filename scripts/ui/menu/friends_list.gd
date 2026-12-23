class_name FriendsList
extends Node
## Lista znajomych ze Steama w lobby: szukanie po nicku, status i zapraszanie. Zyje razem z menu, wiec
## pamieta zaproszonych i wpisany nick, gdy lobby buduje sie od nowa.

## Ponowne zaproszenie tej samej osoby dopiero po tylu sekundach.
const INVITE_COOLDOWN := 30.0

var _menu: MainMenu
var _query := ""
var _list: VBoxContainer
var _refresh: Timer
## id -> czas zaproszenia.
var _invited := {}
## Status znajomych zmienil sie, gdy menu bylo ukryte (w trakcie gry).
var _dirty := false


func _init(menu: MainMenu) -> void:
	_menu = menu


func _ready() -> void:
	# Zmiany statusu przychodza seriami, wiec odswiezamy liste najwyzej raz na sekunde.
	_refresh = Timer.new()
	_refresh.one_shot = true
	_refresh.wait_time = 1.0
	_refresh.timeout.connect(fill)
	add_child(_refresh)
	SteamService.friends_changed.connect(_on_friends_changed)
	_menu.visibility_changed.connect(func():
		if _menu.visible and _dirty:
			_dirty = false
			fill())


func _on_friends_changed() -> void:
	if not is_instance_valid(_list):
		return
	# Przebudowa listy potrafi zajac kilka klatek, wiec w trakcie gry tylko zapamietujemy, ze jest potrzebna.
	if not _menu.is_visible_in_tree():
		_dirty = true
	elif _refresh.is_stopped():
		_refresh.start()


func build() -> Control:
	var side := UiKit.sheet(UiKit.paper(UiKit.WHITE, [22, 18, 12, 0]))
	side.custom_minimum_size.x = 346
	var box := UiKit.vbox(10)
	side.add_child(box)
	box.add_child(UiKit.head("ZNAJOMI", 37, UiKit.BLACK, false, 1.0))
	var search := LineEdit.new()
	search.placeholder_text = "Szukaj po nicku…"
	search.text = _query
	search.clear_button_enabled = true
	search.text_changed.connect(func(text: String):
		_query = text
		fill())
	box.add_child(search)
	_list = UiKit.vbox(0)
	box.add_child(UiKit.scroll_list(UiKit.scroll_padding(_list, 0)))
	fill()
	return side


## Wypelnia liste od nowa (po wpisaniu nicku albo zmianie statusow).
func fill() -> void:
	if not is_instance_valid(_list):
		return
	for child in _list.get_children():
		child.queue_free()
	var query := _query.strip_edges().to_lower()
	var last_status := -1
	for friend: Dictionary in SteamService.friends():
		if not query.is_empty() and not String(friend.name).to_lower().contains(query):
			continue
		var status: int = friend.status
		if status != last_status:
			last_status = status
			var header := UiKit.label(SteamService.FRIEND_STATUS_TEXT[status], 15, UiKit.RED_DARK, true)
			header.uppercase = true
			_list.add_child(header)
		_list.add_child(_row(friend))
		_list.add_child(UiKit.line(UiKit.LINE))
	if last_status < 0:
		_list.add_child(UiKit.wrap(UiKit.label("Nikogo nie znaleziono." if not query.is_empty() else "Brak znajomych na Steamie.", 18, UiKit.TEXT)))


func _row(friend: Dictionary) -> Control:
	var id := int(friend.id)
	var nick := String(friend.name)
	var row := UiKit.hbox(11)
	row.custom_minimum_size.y = 50
	row.add_child(_menu.avatar(id, 35, nick))
	row.add_child(UiKit.ellipsis(UiKit.name_label(nick, 20)))
	if friend.status == SteamService.FriendStatus.OFFLINE:
		row.modulate.a = 0.6
		return row
	var invite := UiKit.button("Zaproś", func(b: Button):
		if SteamService.invite_friend(id):
			_invited[id] = Time.get_ticks_msec() / 1000.0
			b.text = "Wysłano"
			b.disabled = true
			UiKit.toast(_menu, tr("Zaproszenie wysłane: %s") % nick)
		else:
			UiKit.toast(_menu, "Nie udało się wysłać zaproszenia", false), UiSound.Cue.PRESS, 22)
	# Zaproszony niedawno: przycisk zostaje wylaczony, nawet gdy lista sie odswiezy.
	if Time.get_ticks_msec() / 1000.0 - float(_invited.get(id, -1000.0)) < INVITE_COOLDOWN:
		invite.text = "Wysłano"
		invite.disabled = true
	invite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(invite)
	return row
