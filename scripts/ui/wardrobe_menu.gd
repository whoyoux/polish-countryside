class_name WardrobeMenu
extends CanvasLayer
## Szafa otwierana w grze przy lustrze w melinie. Sama strona to WardrobePage, ta sama co w menu.

var life: Life
var page: WardrobePage


func _ready() -> void:
	# Jak sklep: pod pauza (6), nad HUD-em.
	layer = 5
	life.wardrobe.mirror_opened.connect(open)
	life.theft.warned.connect(close)


func _exit_tree() -> void:
	if page != null:
		Player.menu_open = false


func open() -> void:
	if page != null or Player.menu_open:
		return
	Player.menu_open = true
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(UiKit.shade(0.5))
	page = WardrobePage.new()
	page.life = life
	page.can_switch = false
	page.slot = life.world.local_player().slot % Player.CHARACTERS.size()
	page.changed.connect(life.wardrobe.send_now)
	page.closed.connect(close)
	add_child(page)
	UiSound.play(UiSound.Cue.OPEN)


func _process(_delta: float) -> void:
	if page == null:
		return
	var zul := life.local_zul()
	if zul == null or not zul.can_act():
		close()
	elif page.shown != Wear.owned():
		page.refresh()


## Przed pauza, zeby Esc tylko odszedl od lustra.
func _input(event: InputEvent) -> void:
	if page != null and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if page == null:
		return
	page = null
	for child in get_children():
		child.queue_free()
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
