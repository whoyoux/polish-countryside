class_name EmoteWheel
extends CanvasLayer
## Kolko z gestami: przytrzymany klawisz pokazuje piec kawalkow wycinanki, ruch mysza albo prawa galka
## wskazuje jeden z nich, a puszczenie klawisza go wybiera. Gracz moze w tym czasie chodzic.

## O tyle pikseli od srodka trzeba przesunac mysz, zeby cos wskazac. Dalej niz MOUSE_MAX kursor nie ucieka,
## wiec zmiana zdania nie wymaga wielkiego ruchu.
const MOUSE_PICK := 26.0
const MOUSE_MAX := 80.0
const PAD_PICK := 0.4
const SIZE := Vector2(520, 490)

var life: Life
## Do zrzutow: kolko zawsze otwarte, z wybranym tym kawalkiem. -1 wylacza.
var force_pick := -1

var _root: Control
var _wheel: Wheel
var _about: Label
var _about_card: Control
var _pointer := Vector2.ZERO
var _open := false


## Sama wycinanka. Kawalki maja proste krawedzie, jak wszystko w gazetce.
class Wheel:
	extends Control
	const OUTER := 236.0
	const INNER := 74.0
	const LIFT := 14.0

	var picked := -1:
		set(value):
			if picked != value:
				picked = value
				queue_redraw()
				for i in _labels.size():
					_labels[i].position = _label_place(i)
	var _labels: Array[Label] = []

	func _init() -> void:
		custom_minimum_size = EmoteWheel.SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in Gestures.LIST.size():
			var label := UiKit.head(String(Gestures.LIST[i].label), 27, UiKit.BLACK, false, 1.0)
			label.uppercase = true
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.size = Vector2(170, 32)
			label.position = _label_place(i)
			add_child(label)
			_labels.append(label)

	static func way(index: int) -> Vector2:
		return Vector2.UP.rotated(TAU * index / Gestures.LIST.size())

	func _middle(index: int) -> Vector2:
		# Ku srodkowi kawalek jest wezszy, a na zewnatrz scieta krawedz zabiera rogi.
		return EmoteWheel.SIZE / 2.0 + way(index) * (128.0 + (LIFT if index == picked else 0.0))

	func _label_place(index: int) -> Vector2:
		return _middle(index) + Vector2(-85, 20)

	func _draw() -> void:
		var half := PI / Gestures.LIST.size()
		var order := range(Gestures.LIST.size())
		# Wybrany na wierzchu.
		if picked >= 0:
			order.erase(picked)
			order.append(picked)
		for i: int in order:
			var at := EmoteWheel.SIZE / 2.0 + way(i) * (LIFT if i == picked else 0.0)
			var left := way(i).rotated(-half)
			var right := way(i).rotated(half)
			var shape := PackedVector2Array([at + left * INNER, at + left * OUTER, at + right * OUTER, at + right * INNER])
			draw_colored_polygon(shape, UiKit.YELLOW if i == picked else UiKit.WHITE)
			shape.append(shape[0])
			shape.append(shape[1])
			draw_polyline(shape, UiKit.BLACK, 6.0 if i == picked else 4.0, true)
			_draw_figure(i, _middle(i) + Vector2(0, -18))

	## Ludzik z kreski. Uklad: srodek w zerze, okolo 60 na 70 pikseli.
	func _draw_figure(index: int, at: Vector2) -> void:
		draw_set_transform(at)
		match StringName(Gestures.LIST[index].id):
			&"wave":
				_person(Vector2(0, -25), [[0, -14, 0, 10], [0, 10, -10, 32], [0, 10, 10, 32], [0, -8, 14, 6], [0, -8, -15, -14, -20, -32]])
				_lines([[-31, -34, -27, -26], [-11, -40, -13, -32]], 3.0)
			&"dance":
				_person(Vector2(4, -24), [[3, -13, -3, 10], [-3, 10, -16, 17, -12, 32], [-3, 10, 12, 18, 24, 12], [2, -8, 18, -14, 22, -32], [2, -8, -14, -4, -22, 8]])
				_note(Vector2(-27, -16))
				_note(Vector2(34, -4))
			&"sit":
				_person(Vector2(-8, -16), [[-9, -5, -9, 22], [-9, 22, 8, 10, 20, 24], [-9, 2, 4, 10]])
				_lines([[-28, 28, 30, 28]], 4.0)
			&"point":
				_person(Vector2(-12, -25), [[-12, -14, -12, 10], [-12, 10, -21, 32], [-12, 10, -3, 32], [-12, -8, -24, 6], [-12, -8, 14, -10]])
				_lines([[14, -10, 24, -10]], 4.0)
				_lines([[30, -18, 34, -22], [32, -10, 38, -10], [30, -2, 34, 2]], 3.0)
			&"toast":
				_can(Vector2(-15, 4), 0.22)
				_can(Vector2(15, 4), -0.22)
				_lines([[0, -24, 0, -34], [-10, -24, -16, -32], [10, -24, 16, -32]], 3.0)
			&"guitar":
				_person(Vector2(0, -26), [[0, -15, 0, 10], [0, 10, -10, 32], [0, 10, 10, 32], [0, -10, -13, -2, -6, 4], [0, -10, 14, -8, 22, -12]])
				_lines([[-8, 6, 28, -15]], 5.0)
				draw_circle(Vector2(-6, 5), 9.0, UiKit.BLACK, true, -1.0, true)
				_note(Vector2(-29, -14))
		draw_set_transform(Vector2.ZERO)

	func _person(head: Vector2, limbs: Array) -> void:
		draw_circle(head, 8.0, UiKit.BLACK, true, -1.0, true)
		_lines(limbs, 6.0)

	func _lines(lines: Array, width: float) -> void:
		for line: Array in lines:
			var points := PackedVector2Array()
			@warning_ignore("integer_division")
			for i in line.size() / 2:
				points.append(Vector2(line[i * 2], line[i * 2 + 1]))
			draw_polyline(points, UiKit.BLACK, width, true)
			# Zaokraglone zgiecia i konce, bo to rysunek, a nie ramka.
			for point in points:
				draw_circle(point, width / 2.0, UiKit.BLACK, true, -1.0, true)

	func _note(at: Vector2) -> void:
		draw_circle(at, 4.0, UiKit.RED, true, -1.0, true)
		draw_polyline(PackedVector2Array([at + Vector2(3, 0), at + Vector2(3, -15), at + Vector2(10, -11)]), UiKit.RED, 3.0, true)

	func _can(at: Vector2, tilt: float) -> void:
		var turn := Transform2D(tilt, at)
		var body := turn * PackedVector2Array([Vector2(-10, -18), Vector2(10, -18), Vector2(12, -13), Vector2(12, 16), Vector2(9, 20), Vector2(-9, 20), Vector2(-12, 16), Vector2(-12, -13)])
		draw_colored_polygon(body, UiKit.RED)
		body.append(body[0])
		draw_polyline(body, UiKit.BLACK, 3.0, true)
		draw_colored_polygon(turn * PackedVector2Array([Vector2(-10, -3), Vector2(10, -3), Vector2(10, 7), Vector2(-10, 7)]), UiKit.WHITE)


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.theme = UiKit.theme()
	UiKit.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	var column := UiKit.vbox(0)
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(column)
	_wheel = Wheel.new()
	_wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_wheel)
	var title := UiKit.head("Gesty", 34, UiKit.WHITE, true, 1.0)
	title.uppercase = true
	var middle := UiKit.badge(title, UiKit.RED, [12, 5])
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.add_child(UiKit.full_rect(center))
	center.add_child(middle)
	# Waska kartka, zeby nie nachodzila na kieszenie w rogu.
	_about = UiKit.wrap(UiKit.label("", 18, UiKit.BLACK, true), 370.0)
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_about.custom_minimum_size.y = 46
	_about_card = UiKit.badge(_about, UiKit.YELLOW, [14, 6])
	_about_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_about_card)


func _exit_tree() -> void:
	_close()


func is_open() -> bool:
	return _open


func _input(event: InputEvent) -> void:
	# Dopoki kolko jest otwarte, mysz nie obraca widoku.
	if _open and event is InputEventMouseMotion:
		_pointer = (_pointer + (event as InputEventMouseMotion).relative).limit_length(MOUSE_MAX)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not is_instance_valid(life):
		return
	var player := life.world.local_player()
	var zul := life.local_zul()
	var allowed := player != null and zul != null and player.has_control() and zul.can_act() and not life.is_busy(player.peer_id) \
		and not life.haul.rides.has(player.peer_id)
	var held := allowed and (force_pick >= 0 or Input.is_action_pressed("gesture"))
	if held and not _open:
		# Klawisz trzymany od czasu, gdy nie bylo wolno, nie otwiera kolka sam.
		if force_pick >= 0 or Input.is_action_just_pressed("gesture"):
			_show(player)
	elif _open and not held:
		var picked := _wheel.picked
		_close()
		if allowed and picked >= 0:
			life.request({ "a": "gesture", "g": Gestures.LIST[picked].id })
	if _open:
		_update_pick()


func _show(player: Player) -> void:
	_open = true
	_pointer = Vector2.ZERO
	_wheel.picked = -1
	player.look_locked = true
	_root.visible = true
	_wheel.pivot_offset = SIZE / 2.0
	UiKit.pop_in(_wheel, 0.0, Vector2(0.7, 0.7))
	UiSound.play(UiSound.Cue.OPEN)


func _close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	var player := life.world.local_player() if is_instance_valid(life) else null
	if player != null:
		player.look_locked = false


func _update_pick() -> void:
	var pads := Input.get_connected_joypads()
	var aim := _pointer / MOUSE_PICK
	if not pads.is_empty():
		var stick := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
		if stick.length() > PAD_PICK:
			aim = stick / PAD_PICK
			# Galka wraca do srodka sama, a wybor ma zostac do puszczenia klawisza.
			_pointer = stick.normalized() * MOUSE_MAX
	var picked := force_pick
	if force_pick < 0 and aim.length() >= 1.0:
		picked = wrapi(roundi(Vector2.UP.angle_to(aim) / (TAU / Gestures.LIST.size())), 0, Gestures.LIST.size())
	if picked != _wheel.picked:
		_wheel.picked = picked
		UiSound.play(UiSound.Cue.HOVER)
	_about.text = String(Gestures.LIST[picked].about) if picked >= 0 else "Wskaż myszą i puść klawisz"
