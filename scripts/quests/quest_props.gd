class_name QuestProps
extends Node3D
## Rekwizyty do fuch: pieniek z drewnem, plakaty, znaczki nad miejscami pracy i nad zleceniodawcami.
## Pokazuja tylko stan z QuestLog, niczego nie zmieniaja.

const B := preload("res://scripts/village/builder.gd")
const Data := preload("res://scripts/quests/quest_data.gd")
const QuestLog := preload("res://scripts/quests/quest_log.gd")

const BARK := Color("6b4a2f")
const CUT := Color("d8b27a")
const PAPER := Color("f6efdc")
const PIN_COLOR := Color("f5b54a")
const PIN_EDGE := Color("2b1a10")
## Znaczek nad zleceniodawca widac z takiej odleglosci.
const SIGN_RANGE := 45.0

var _raw: Array[Node3D] = []
var _split: Array[Node3D] = []
var _posters: Array[Node3D] = []
var _outlines: Array[Node3D] = []
var _wood_pin: Sprite3D
var _poster_pins: Array[Sprite3D] = []
## Id fuchy -> znaczek nad glowa zleceniodawcy.
var _signs := {}
var _time := 0.0
static var _pin_texture: ImageTexture


func _ready() -> void:
	_build_wood()
	for data: Array in Data.POSTERS:
		_build_poster(data)


## `npcs`: id postaci -> wezel.
func add_signs(npcs: Dictionary) -> void:
	for id: StringName in Data.QUESTS:
		var giver: Node3D = npcs[Data.QUESTS[id]["giver"]]
		var sign_label := Label3D.new()
		sign_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_label.font_size = 128
		sign_label.pixel_size = 0.005
		sign_label.outline_size = 32
		sign_label.visibility_range_end = SIGN_RANGE
		giver.add_child(sign_label)
		_signs[id] = sign_label


func show_state(book: QuestLog, payable: Array[StringName]) -> void:
	var goal: int = Data.QUESTS[&"wood"]["goal"]
	var chopped := book.progress_of(&"wood")
	for i in goal:
		_raw[i].visible = i < goal - chopped
		_split[i].visible = i < chopped
	_wood_pin.visible = book.stage_of(&"wood") == QuestLog.Stage.ACTIVE
	var hanging := book.stage_of(&"posters") == QuestLog.Stage.ACTIVE
	for i in _posters.size():
		var done := book.is_step_done(&"posters", i)
		_posters[i].visible = done
		_outlines[i].visible = hanging and not done
		_poster_pins[i].visible = hanging and not done
	for id: StringName in _signs:
		var sign_label: Label3D = _signs[id]
		var free := book.stage_of(id) == QuestLog.Stage.FREE
		sign_label.visible = free or payable.has(id)
		sign_label.text = "!" if free else "?"
		sign_label.modulate = PIN_COLOR if free else Color("8fe07a")


func _process(delta: float) -> void:
	_time += delta
	var bob := sin(_time * 3.0) * 0.08
	for sign_label: Label3D in _signs.values():
		sign_label.position.y = 2.75 + bob
	_wood_pin.offset.y = 40.0 + bob * 60.0
	for pin in _poster_pins:
		pin.offset.y = 40.0 + bob * 60.0


func _build_wood() -> void:
	var site := B.group(self, "WoodSite", Data.WOOD_BLOCK, 20.0)
	B.cylinder(site, 0.36, 0.5, Vector3.ZERO, BARK)
	B.cylinder(site, 0.33, 0.015, Vector3(0, 0.5, 0), CUT, false)
	# Siekiera wbita z boku pienka.
	var axe := B.group(site, "Axe", Vector3(0.24, 0.52, -0.1), 30.0)
	axe.rotation_degrees.z = -38.0
	B.box(axe, Vector3(0.05, 0.75, 0.04), Vector3.ZERO, Color("a8814f"), false)
	B.box(axe, Vector3(0.24, 0.13, 0.05), Vector3(-0.06, 0.02, 0), Color("8d959b"), false)
	for i: int in Data.QUESTS[&"wood"]["goal"]:
		# Dwa stosy: 4 + 3 + 2 + 1 klocki.
		var row := 0
		var column := i
		while column >= 4 - row:
			column -= 4 - row
			row += 1
		var at := Vector3((column + row * 0.5) * 0.27 - 0.4, 0.13 + row * 0.23, 0)
		var log_node := B.group(site, "Log", at + Vector3(-0.6, 0, 1.3))
		_lying_log(log_node, 0.13, BARK)
		_raw.append(log_node)
		var piece := B.group(site, "Split", at + Vector3(1.5, 0, 0.7))
		B.box(piece, Vector3(0.2, 0.09, 0.45), Vector3(0, -0.12, 0), CUT, false)
		B.box(piece, Vector3(0.17, 0.08, 0.45), Vector3(0.02, -0.01, 0), BARK, false)
		_split.append(piece)
	_wood_pin = _pin(Data.WOOD_BLOCK + Vector3.UP * 1.3)


func _lying_log(parent: Node3D, radius: float, color: Color) -> void:
	var holder := Node3D.new()
	holder.rotation.x = PI / 2.0
	parent.add_child(holder)
	B.cylinder(holder, radius, 0.5, Vector3(0, -0.25, 0), color, false)
	B.cylinder(holder, radius * 0.88, 0.52, Vector3(0, -0.26, 0), CUT, false)


func _build_poster(data: Array) -> void:
	var poster := B.group(self, "Poster", data[0], data[1])
	B.box(poster, Vector3(0.8, 1.1, 0.02), Vector3(0, -0.55, 0), PAPER, false)
	B.box(poster, Vector3(0.8, 0.2, 0.022), Vector3(0, 0.35, 0), Color("b3282d"), false)
	B.sign_text(poster, "DOŻYNKI", Vector3(0, 0.45, 0.02), 0.15, Color.WHITE)
	B.sign_text(poster, "w tym roku", Vector3(0, 0.15, 0.02), 0.085, Color("2b1a10"))
	B.sign_text(poster, "bez incydentów", Vector3(0, 0.04, 0.02), 0.085, Color("2b1a10"))
	# Snopek.
	B.box(poster, Vector3(0.1, 0.3, 0.024), Vector3(0, -0.45, 0), Color("d3b257"), false)
	B.box(poster, Vector3(0.26, 0.12, 0.024), Vector3(0, -0.25, 0), Color("d3b257"), false)
	B.box(poster, Vector3(0.14, 0.04, 0.026), Vector3(0, -0.34, 0), Color("b3282d"), false)
	_posters.append(poster)
	var outline := B.group(self, "PosterOutline", data[0], data[1])
	B.box(outline, Vector3(0.8, 1.1, 0.02), Vector3(0, -0.55, 0), Color(PIN_COLOR, 0.35), false)
	_outlines.append(outline)
	_poster_pins.append(_pin(data[0] + Vector3.UP * 0.75))


## Strzalka w dol, tej samej wielkosci z kazdej odleglosci i widoczna przez sciany.
func _pin(point: Vector3) -> Sprite3D:
	if _pin_texture == null:
		var image := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				# Trojkat z ciemnym obrysem.
				var inside := (46.0 - y) * 0.5 - absf(x - 23.5)
				if y >= 4 and inside > 0.0:
					image.set_pixel(x, y, PIN_EDGE if inside < 5.0 or y < 9 else PIN_COLOR)
		_pin_texture = ImageTexture.create_from_image(image)
	var pin := Sprite3D.new()
	pin.texture = _pin_texture
	pin.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pin.fixed_size = true
	pin.no_depth_test = true
	pin.shaded = false
	pin.pixel_size = 0.0008
	pin.position = point
	add_child(pin)
	return pin
