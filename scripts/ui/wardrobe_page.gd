class_name WardrobePage
extends CenterContainer
## Szafa: po lewej postac w ciuchach, po prawej wszystko, co da sie zdobyc. Uzywana w menu i przy lustrze w melinie.

const PAGE := Vector2(1080, 666)
const STAGE := Vector2i(400, 500)

## Gracz skonczyl. Kto pokazal strone, ten ja zamyka.
signal closed
## Zmienilo sie to, co gracz ma na sobie.
signal changed

## Przy lustrze gracz widzi swoja postac, a w menu moze obejrzec wszystkie.
var slot := 0
var can_switch := true
## Przy lustrze jest tez paczka z lumpeksu.
var life: Life

## Ciuchy widoczne teraz na liscie.
var shown: Array[StringName] = []

var _list: VBoxContainer
var _turn: Node3D
var _model: Node3D
var _parcel: Button
var _count: Label


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var leaf := Leaf.new("Szafa", PAGE)
	add_child(leaf)
	_count = UiKit.head_name("", 35, UiKit.BLACK, false, 1.0)
	leaf.header.add_child(UiKit.badge(_count, UiKit.YELLOW, [13, 2]))
	leaf.header.add_child(UiKit.spacer())
	leaf.header.add_child(UiKit.label("Śmietniki, lodówka na wysypisku i wyścigi. Moda sama się nie znajdzie.", 20, UiKit.WHITE))
	var columns := UiKit.hbox(0)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaf.body.add_child(columns)
	columns.add_child(_build_stage())
	columns.add_child(UiKit.line(UiKit.BLACK, 2, true))
	_list = UiKit.vbox(14)
	var scroll := UiKit.scroll_list(UiKit.scroll_padding(_list, 18))
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(scroll)
	if can_switch:
		leaf.add_foot(UiKit.button("Inna postać", func():
			slot = (slot + 1) % Player.CHARACTERS.size()
			_show_model()))
	if life != null:
		_parcel = UiKit.button("", func(): life.request({ "a": "wear_parcel" }))
		_parcel.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		leaf.add_foot(_parcel)
	leaf.add_foot(UiKit.spacer())
	leaf.add_main(UiKit.button("Gotowe", func(): closed.emit(), UiSound.Cue.CONFIRM, 56))
	_show_model()
	refresh()


func _build_stage() -> Control:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = STAGE
	holder.stretch = true
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	holder.add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = UiKit.PALE
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("dfe8f0")
	world.environment.ambient_light_energy = 0.65
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_energy = 1.1
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 30
	camera.position = Vector3(0, 1.25, 4.3)
	camera.rotation_degrees.x = -5.0
	view.add_child(camera)
	_turn = Node3D.new()
	view.add_child(_turn)
	return holder


func _process(delta: float) -> void:
	_turn.rotation.y += delta * 0.6
	if _parcel != null:
		var zul := life.local_zul()
		_parcel.text = "%s  %s" % [tr("Paczka z lumpeksu"), Wardrobe.Catalog.format_money(Wardrobe.PARCEL_PRICE)]
		_parcel.disabled = zul == null or zul.money < Wardrobe.PARCEL_PRICE or Wear.random_new() == &""


func _show_model() -> void:
	if _model != null:
		_model.queue_free()
	_model = CharacterModel.make(Player.CHARACTERS[slot])
	_model.scale = Vector3.ONE * CharacterModel.SCALE
	_turn.add_child(_model)
	(_model.get_node("AnimationPlayer") as AnimationPlayer).play("Idle")
	Wear.dress(_model, Wear.worn())


## Takze po znalezieniu czegos nowego, gdy strona jest otwarta.
func refresh() -> void:
	var mine := Wear.owned()
	var on := Wear.worn()
	shown = mine
	if _model != null:
		Wear.dress(_model, on)
	_count.text = tr("%d z %d") % [mine.size(), Wear.ITEMS.size()]
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for place: StringName in Wear.SLOTS:
		_list.add_child(UiKit.head(Wear.SLOTS[place]["name"], 32, UiKit.BLACK, false, 1.0))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		_list.add_child(grid)
		for id: StringName in Wear.ITEMS:
			if Wear.ITEMS[id]["slot"] == place:
				grid.add_child(_entry(id, mine.has(id), on.has(id)))


func _entry(id: StringName, has_it: bool, is_on: bool) -> Button:
	var b := UiKit.button(Wear.ITEMS[id]["name"] if has_it else "???", func():
		Wear.toggle(id)
		changed.emit()
		refresh(), UiSound.Cue.TOGGLE, 26)
	b.custom_minimum_size = Vector2(296, 50)
	b.disabled = not has_it
	return UiKit.primary(b) if is_on else b
