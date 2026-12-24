class_name ScratchMenu
extends CanvasLayer
## Zdrapka na caly ekran. Otwiera sie sama, gdy gracz ma niezdrapana, takze po powrocie do gry.
## Wynik zna juz gospodarz, a tu sie go tylko odslania: mysza, klawiszami chodu albo galka pada.

const ScratchCard := preload("res://scripts/gameplay/scratch_card.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")

const PAGE := Vector2(944, 640)
const CELL := Vector2(156, 134)
const GAP := 6.0
## Tyle pola trzeba odslonic, zeby reszta farby zeszla sama.
const ENOUGH := 0.55
const ASK_SECONDS := 2.0
const NAMES := { &"refund": "Zwrot", &"cash": "Gotówka", &"flask": "Flaszka" }

## Gracz odszedl od zdrapki i wraca do sklepu.
signal closed

var life: Life
var is_open := false

var _root: Control
var _leaf: Leaf
var _speech: Label
var _foil: ScratchFoil
var _cells: Array[PanelContainer] = []
var _rows := {}
var _verdict: Label
var _about: Label
var _burst: Burst
var _burst_text: Label
var _finish: Button
var _again: Button
## Gospodarz rozliczyl poprzednia zdrapke, wiec nastepna w stanie gracza jest nowa.
var _settled := true
var _ask_in := 0.0
## Zdrapka na ekranie. Zostaje do obejrzenia, gdy gospodarz juz ja rozliczyl.
var _card := {}
var _open_cells := {}
var _done := false


func _ready() -> void:
	# Jak sklep: pod pauza (6), nad HUD-em.
	layer = 5
	_root = Control.new()
	UiKit.full_rect(_root)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	_root.add_child(UiKit.shade(0.5))
	_leaf = Leaf.centered(_root, "Zdrapka „Wiejski fart”", PAGE)
	_speech = UiKit.wrap(UiKit.label("", 20, UiKit.WHITE))
	_speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_leaf.header.add_child(_speech)
	var columns := UiKit.hbox(0)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_leaf.body.add_child(columns)
	columns.add_child(_build_card())
	columns.add_child(_build_side())
	_leaf.add_foot(UiKit.keycap(Keybinds.label_of("pause")))
	_leaf.add_foot(UiKit.button("Wróć do sklepu", _leave, UiSound.Cue.BACK))
	_leaf.add_foot(UiKit.spacer())
	_leaf.add_foot(UiKit.keycap(Keybinds.label_of("interact")))
	_finish = _leaf.add_main(UiKit.button("Zdrap resztę", reveal_all))
	_again = _leaf.add_main(UiKit.button("", _buy_again))
	_again.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	life.shop_said.connect(func(text: String): _speech.text = "„%s”" % tr(text))
	life.theft.warned.connect(close)


func _exit_tree() -> void:
	if is_open:
		Player.menu_open = false


# --- Budowa ----------------------------------------------------------------------

func _build_card() -> Control:
	var back := UiKit.sheet(UiKit.paper(UiKit.YELLOW, 26))
	var holder := Control.new()
	holder.custom_minimum_size = CELL * 3.0 + Vector2.ONE * GAP * 2.0
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.add_child(holder)
	for i in ScratchCard.CELLS:
		var cell := UiKit.sheet(UiKit.paper(UiKit.WHITE, 6))
		var area := cell_area(i)
		cell.position = area.position
		cell.size = area.size
		cell.pivot_offset = area.size / 2.0
		_cells.append(cell)
		holder.add_child(cell)
	_foil = ScratchFoil.new(holder.custom_minimum_size)
	_foil.scratched.connect(_check_cells)
	holder.add_child(_foil)
	_burst = Burst.new(204.0)
	_burst.position = Vector2(holder.custom_minimum_size.x - 156, holder.custom_minimum_size.y - 158)
	_burst.rotation_degrees = -9.0
	_burst.visible = false
	# Wystaje poza zolty karton na sasiednia kolumne.
	_burst.z_index = 1
	_burst_text = UiKit.head_name("", 58, UiKit.WHITE, true, 0.86)
	_burst_text.uppercase = true
	_burst_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_burst_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.full_rect(_burst_text)
	_burst.add_child(_burst_text)
	holder.add_child(_burst)
	return back


static func cell_area(index: int) -> Rect2:
	@warning_ignore("integer_division")
	return Rect2(Vector2(index % 3, index / 3) * (CELL + Vector2.ONE * GAP), CELL)


func _build_side() -> Control:
	var side := UiKit.sheet(UiKit.paper(UiKit.WHITE, [26, 20]))
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UiKit.vbox(6)
	side.add_child(box)
	var rule := UiKit.wrap(UiKit.head("Trzy takie same i wygrywasz", 42, UiKit.BLACK, false, 0.95))
	rule.uppercase = true
	box.add_child(rule)
	box.add_child(UiKit.line())
	for prize: StringName in ScratchCard.CHANCES:
		box.add_child(_build_row(prize))
	box.add_child(UiKit.spacer())
	_verdict = UiKit.wrap(UiKit.head("", 48, UiKit.RED, true, 0.95))
	_verdict.uppercase = true
	box.add_child(_verdict)
	_about = UiKit.wrap(UiKit.label("", 18, UiKit.TEXT))
	box.add_child(_about)
	return side


func _build_row(prize: StringName) -> Control:
	var panel := UiKit.sheet(UiKit.paper(UiKit.WHITE, [8, 2]))
	var row := UiKit.hbox(12)
	panel.add_child(row)
	var picture := ProductArt.image(prize, 42)
	picture.custom_minimum_size.x = 54
	row.add_child(picture)
	row.add_child(UiKit.label(name_of(prize), 20, UiKit.BLACK, true))
	row.add_child(UiKit.spacer())
	var price := PriceLabel.new(40)
	row.add_child(price)
	_rows[prize] = [panel, price]
	return panel


static func name_of(prize: StringName) -> String:
	return NAMES[prize] if NAMES.has(prize) else Catalog.PRODUCTS[prize]["name"]


# --- Zdrapywanie -----------------------------------------------------------------

func _process(delta: float) -> void:
	var zul := life.local_zul()
	if zul == null or not zul.can_act():
		close()
		return
	var fresh: Dictionary = zul.scratch_card
	if fresh.is_empty():
		_settled = true
	elif _settled and is_open:
		_deal(fresh)
	elif _settled and not Player.menu_open:
		_open(fresh)
	elif _done:
		# Komu urwal sie film w polowie drapania, temu gospodarz odmowil. Prosba wraca, gdy znow moze.
		_ask_in -= delta
		if _ask_in <= 0.0:
			_ask_in = ASK_SECONDS
			life.request({ "a": "scratch_done" })
	if is_open:
		_again.disabled = zul.money < ScratchCard.price(life.day) or not fresh.is_empty()


func _open(card: Dictionary) -> void:
	is_open = true
	_root.visible = true
	Player.menu_open = true
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiSound.play(UiSound.Cue.OPEN)
	_deal(card)
	UiKit.pop_in(_leaf)


func _deal(card: Dictionary) -> void:
	_settled = false
	_card = card.duplicate(true)
	_open_cells = {}
	_done = false
	_foil.cover()
	_burst.visible = false
	_verdict.text = "Drap!"
	_about.text = "Mysz, klawisze chodu albo gałka pada. Ręce mogą się trząść."
	for i in _cells.size():
		_fill_cell(_cells[i], _card.c[i])
	for prize: StringName in _rows:
		_paint(_rows[prize][0], UiKit.WHITE)
		(_rows[prize][1] as PriceLabel).set_money(ScratchCard.worth(prize, life.day))
	_again.text = "%s  %s" % [tr("Jeszcze jedna"), Catalog.format_money(ScratchCard.price(life.day))]
	_show_buttons()


func _show_buttons() -> void:
	_finish.visible = not _done
	_again.visible = _done


func _fill_cell(cell: PanelContainer, prize: StringName) -> void:
	for old in cell.get_children():
		cell.remove_child(old)
		old.queue_free()
	_paint(cell, UiKit.WHITE)
	var box := UiKit.vbox(4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_child(box)
	var picture := ProductArt.image(prize, 88)
	# Bulka i banknot sa niskie, a podpisy maja stac w jednym rzedzie.
	picture.custom_minimum_size.y = 88
	box.add_child(picture)
	var caption := UiKit.head(name_of(prize), 22, UiKit.BLACK, false, 1.0)
	caption.uppercase = true
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(caption)


static func _paint(panel: PanelContainer, color: Color) -> void:
	(panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = color


## Gdy z pola zeszla wiekszosc farby, reszta odpada sama.
func _check_cells() -> void:
	for i in _cells.size():
		if not _open_cells.has(i) and _foil.uncovered(cell_area(i)) >= ENOUGH:
			_reveal(i)
	if _open_cells.size() == _cells.size():
		_finish_card()


func _reveal(index: int) -> void:
	_open_cells[index] = true
	_foil.clear(cell_area(index).grow(GAP / 2.0))
	UiKit.bump(_cells[index], 1.12)
	# Trzeci taki sam znaczek brzmi wyzej: juz wiadomo, ze cos z tego bedzie.
	var same := _open_cells.keys().filter(func(i: int) -> bool: return _card.c[i] == _card.c[index]).size()
	UiSound.play(UiSound.Cue.TOGGLE, 0.9 + same * 0.25)
	if same == ScratchCard.MATCH:
		reveal_all()


func reveal_all() -> void:
	if not is_open or _done:
		return
	_foil.clear(Rect2(Vector2.ZERO, _foil.size))
	for i in _cells.size():
		_open_cells[i] = true
	_finish_card()


func _finish_card() -> void:
	if _done:
		return
	_done = true
	_foil.enabled = false
	var prize: StringName = _card.p
	_ask_in = ASK_SECONDS
	life.request({ "a": "scratch_done" })
	_show_buttons()
	if prize == &"":
		_verdict.text = "Nic z tego"
		_about.text = "Prawie. Jak wszystko w tej wsi."
		UiSound.play(UiSound.Cue.ERROR)
		return
	_verdict.text = "Wygrana!"
	_about.text = "Pani Magda patrzy, jakby to było z jej kieszeni."
	_paint(_rows[prize][0], UiKit.YELLOW)
	for i in _cells.size():
		if _card.c[i] == prize:
			_paint(_cells[i], UiKit.PALE)
			UiKit.bump(_cells[i], 1.25)
	_burst_text.text = tr(name_of(prize)) if prize not in [ScratchCard.REFUND, ScratchCard.CASH] else "+%s" % Catalog.format_money(_card.w)
	var width := UiKit.head_font(58, true).get_string_size(_burst_text.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
	_burst_text.add_theme_font_size_override("font_size", mini(58, floori(58 * 164.0 / width)))
	_burst.visible = true
	UiKit.pop_in(_burst, 0.1, Vector2(0.2, 0.2))
	Music.jingle("reward")


func _buy_again() -> void:
	if not _again.disabled:
		life.request({ "a": "scratch_buy" })


## Przed pauza, zeby Esc wrocil do sklepu. Wygrana i tak trafia do kieszeni.
func _input(event: InputEvent) -> void:
	if not is_open:
		return
	var pad := event as InputEventJoypadButton
	var pressed_a := pad != null and pad.pressed and pad.button_index == JOY_BUTTON_A
	var pressed_b := pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B
	if event.is_action_pressed("pause") or pressed_b:
		get_viewport().set_input_as_handled()
		_leave()
	elif event.is_action_pressed("interact") or pressed_a:
		get_viewport().set_input_as_handled()
		if _done:
			_buy_again()
		else:
			reveal_all()


func close() -> void:
	if not is_open:
		return
	reveal_all()
	is_open = false
	_root.visible = false
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Kto wrocil do gry z niezdrapana zdrapka, moze stac daleko od lady. Wtedy sklep sie nie otwiera.
func _leave() -> void:
	close()
	if life.at_counter(life.world.local_player()):
		closed.emit()
