class_name LobbyScreen
extends Control
## Lobby: cztery miejsca na graczy, znajomi do zaproszenia i start.

const PAGE := Vector2(1168, 666)
const SEAT_AVATAR := 134

var _menu: MainMenu
## peer_id -> napis "mówi".
var _speaking := {}


func _init(menu: MainMenu) -> void:
	_menu = menu


func _ready() -> void:
	var leaf := Leaf.centered(self, "Lobby", PAGE)
	var count := UiKit.head_name(tr("%d z %d") % [Net.players.size(), Net.MAX_PLAYERS], 35, UiKit.BLACK, false, 1.0)
	count.uppercase = true
	leaf.header.add_child(UiKit.badge(count, UiKit.YELLOW, [13, 2]))
	leaf.header.add_child(UiKit.spacer())
	leaf.header.add_child(UiKit.label("Zaproś znajomych i zacznij, gdy wszyscy będą gotowi." if Net.is_host()
		else "Zaznacz gotowość. Gospodarz zaczyna grę.", 21, UiKit.WHITE))

	var columns := UiKit.hbox(0)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaf.body.add_child(columns)
	columns.add_child(_seats())
	if Net.mode == Net.Mode.STEAM:
		columns.add_child(UiKit.line(UiKit.BLACK, 2, true))
		columns.add_child(_menu.friends.build())
	if Net.is_host():
		_build_saves(leaf)
	_build_foot(leaf)
	Voice.speaking_changed.connect(_on_speaking)


func _on_speaking(id: int, speaking: bool) -> void:
	if _speaking.has(id):
		(_speaking[id] as Control).visible = speaking


func _seats() -> Control:
	var ids := Net.players.keys()
	ids.sort_custom(func(a, b): return Net.players[a].slot < Net.players[b].slot)
	# Siatka lezy na czarnym tle, a szpary miedzy polami robia linie.
	var back := UiKit.sheet(UiKit.paper(UiKit.BLACK))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.size_flags_stretch_ratio = 2.3
	var rows := UiKit.vbox(2)
	back.add_child(rows)
	@warning_ignore("integer_division")
	for y in Net.MAX_PLAYERS / 2:
		var row := UiKit.hbox(2)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rows.add_child(row)
		for x in 2:
			var i := y * 2 + x
			var seat := _seat(ids[i], Net.players[ids[i]]) if i < ids.size() else _free_seat()
			seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(seat)
	return back


func _seat(id: int, info: Dictionary) -> Control:
	var seat := UiKit.sheet(UiKit.paper(UiKit.PALE if id == Net.local_id() else UiKit.WHITE, 22))
	var row := UiKit.hbox(20)
	seat.add_child(row)
	var left := UiKit.vbox(12)
	left.add_child(_menu.avatar(int(info.steam_id), SEAT_AVATAR, String(info.name)))
	var talking := UiKit.badge(UiKit.label("mówi", 18, UiKit.BLACK, true), UiKit.YELLOW)
	talking.size_flags_horizontal = Control.SIZE_FILL
	(talking.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	talking.visible = Voice.is_speaking(id)
	_speaking[id] = talking
	left.add_child(talking)
	row.add_child(left)
	var texts := UiKit.vbox(12)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(UiKit.ellipsis(UiKit.head_name(String(info.name), 48, UiKit.BLACK, false, 1.0)))
	var state := ["Gospodarz", UiKit.BLACK, UiKit.WHITE] if id == 1 else (["Gotowy", UiKit.GREEN_DARK, UiKit.WHITE] if info.ready
		else ["Czeka", Color("e8e8e8"), UiKit.BLACK])
	texts.add_child(UiKit.badge(UiKit.label(state[0], 18, state[2], true), state[1]))
	row.add_child(texts)
	return seat


func _free_seat() -> Control:
	var seat := Coupon.new(UiKit.WHITE, 24, 18)
	seat.dash_color = Color("999999")
	var text := UiKit.head("WOLNE MIEJSCE", 37, UiKit.GREY, false, 1.0)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seat.add_child(text)
	return seat


## Wybor miedzy ostatnimi zapisami a nowa gra. Bez zapisow nie ma czego wybierac.
func _build_saves(leaf: Leaf) -> void:
	var saves := SaveGame.latest()
	if saves.is_empty():
		return
	var options: Array = []
	var about := tr("Nowa gra ma osobny zapis, więc stary zostaje.")
	for entry in saves:
		options.append([entry.path, tr("Dzień %d") % entry.day])
		if entry.path == SaveGame.chosen:
			about = "%s  •  %s" % [_when(entry.when), ", ".join(PackedStringArray(entry.names))]
	options.append(["", tr("Nowa gra")])
	leaf.body.add_child(UiKit.line(UiKit.BLACK, 2))
	var strip := UiKit.sheet(UiKit.paper(UiKit.PALE, [22, 10]))
	leaf.body.add_child(strip)
	var row := UiKit.hbox(16)
	strip.add_child(row)
	row.add_child(UiKit.label("Gracie dalej?", 18, UiKit.BLACK, true))
	row.add_child(UiKit.segmented(options, SaveGame.chosen, func(value: String):
		SaveGame.chosen = value
		_menu._show(MainMenu.Screen.LOBBY)))
	var text := UiKit.ellipsis(UiKit.name_label(about, 18, UiKit.TEXT))
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)


static func _when(unix: int) -> String:
	var zone := int(Time.get_time_zone_from_system().bias) * 60
	var date := Time.get_datetime_dict_from_unix_time(unix + zone)
	return "%d.%02d, %d:%02d" % [date.day, date.month, date.hour, date.minute]


func _build_foot(leaf: Leaf) -> void:
	# "Wyjdź" z lobby to po angielsku "Leave", a nie "Quit" jak w menu glownym: osobny kontekst tlumaczenia.
	var leave := UiKit.button(tr("Wyjdź", "lobby"), _menu.leave, UiSound.Cue.BACK)
	leave.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	leaf.add_foot(leave)
	leaf.add_foot(UiKit.spacer())
	if Net.mode == Net.Mode.STEAM:
		if Net.is_host():
			leaf.add_foot(UiKit.label("Kto może dołączyć", 18, UiKit.BLACK, true))
			leaf.add_foot(UiKit.segmented([[SteamService.Visibility.FRIENDS, "Tylko znajomi"], [SteamService.Visibility.PUBLIC, "Publiczna"]],
				_menu.visibility, func(value):
					_menu.visibility = value
					SteamService.set_visibility(value)
					_menu._show(MainMenu.Screen.LOBBY)))
		else:
			leaf.add_foot(UiKit.button("Zaproś", func(b: Button):
				SteamService.open_invite_overlay()
				UiKit.toast(self, "Otwarto zaproszenia Steam")
				UiKit.cooldown(b)))
	if Net.is_host():
		var start := leaf.add_main(UiKit.button("Start", func(): Net.launch(), UiSound.Cue.CONFIRM, 56))
		start.disabled = not Net.can_start()
		return
	var pressed := _menu.ready_pressed
	var ready := UiKit.button("Nie jestem gotowy" if pressed else "Gotowy", func():
		_menu.ready_pressed = not pressed
		Net.set_ready(_menu.ready_pressed)
		UiKit.toast(self, "Gotowe, czekamy na gospodarza" if _menu.ready_pressed else "Już nie jesteś gotowy"), UiSound.Cue.CONFIRM, 30 if pressed else 56)
	if pressed:
		leaf.add_foot(ready)
		leaf.footer.get_parent().add_theme_constant_override("margin_right", 19)
	else:
		leaf.add_main(ready)
