class_name BrowserScreen
extends Control
## Lista publicznych gier.

const PAGE := Vector2(880, 666)

var _menu: MainMenu
var _list: VBoxContainer
var _status: Label


func _init(menu: MainMenu) -> void:
	_menu = menu


func _ready() -> void:
	var leaf := Leaf.centered(self, "Publiczne gry", PAGE)
	_status = UiKit.label("Szukam gier…", 19)
	var bar := UiKit.sheet(UiKit.paper(UiKit.WHITE, [27, 15]))
	bar.add_child(_status)
	leaf.body.add_child(bar)
	leaf.body.add_child(UiKit.line())
	_list = UiKit.vbox(0)
	leaf.body.add_child(UiKit.scroll_list(_list))
	leaf.add_foot(UiKit.button("Wróć", func(): _menu._show(MainMenu.Screen.MAIN), UiSound.Cue.BACK))
	leaf.add_foot(UiKit.spacer())
	var refresh := UiKit.button("Odśwież", func(b: Button):
		_status.text = "Szukam gier…"
		SteamService.request_public_lobbies()
		UiKit.cooldown(b, 1.0))
	leaf.add_foot(refresh)
	leaf.footer.get_parent().add_theme_constant_override("margin_right", 19)
	SteamService.request_public_lobbies()


func fill(lobbies: Array) -> void:
	for child in _list.get_children():
		child.queue_free()
	_status.text = "Nikt teraz nie gra publicznie. Stwórz własną grę albo odśwież za chwilę." if lobbies.is_empty() \
		else tr("Znalezione gry: %d") % lobbies.size()
	if lobbies.is_empty():
		_list.add_child(_empty())
	for lobby: Dictionary in lobbies:
		var row := UiKit.hbox(30)
		row.custom_minimum_size.y = 76
		var title := String(lobby.name) if not String(lobby.name).is_empty() else tr("Gra bez nazwy")
		row.add_child(UiKit.ellipsis(UiKit.head_name(title, 40, UiKit.BLACK, false, 1.0)))
		row.add_child(UiKit.head_name("%d/%d" % [lobby.members, lobby.max], 40, UiKit.BLACK, false, 1.0))
		var id := int(lobby.id)
		var join := UiKit.primary(UiKit.button("Dołącz", func(): _menu.join_steam(id)))
		join.disabled = int(lobby.members) >= int(lobby.max)
		join.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(join)
		var holder := UiKit.scroll_padding(row, 0)
		holder.add_theme_constant_override("margin_left", 27)
		holder.add_theme_constant_override("margin_right", 27)
		_list.add_child(holder)
		_list.add_child(UiKit.line(UiKit.LINE))


func _empty() -> Control:
	var center := CenterContainer.new()
	center.custom_minimum_size.y = 330
	var coupon := Coupon.new()
	coupon.dash_color = UiKit.GREY
	coupon.add_child(UiKit.head("PUSTKI JAK W PONIEDZIAŁEK", 44, UiKit.GREY, false, 1.0))
	center.add_child(coupon)
	return center
