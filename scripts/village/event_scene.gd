class_name EventScene
extends Node3D
## Jak zdarzenie dnia wyglada we wsi: dmuchana puszka na dachu sklepu, worki przy smietnikach, dozynki przy drodze,
## ciemny sklep, deszcz, czapeczka Mietka. Powstaje i znika razem ze zdarzeniem, a po sobie sprzata.

const B := preload("res://scripts/village/builder.gd")
const DayEvent := preload("res://scripts/gameplay/day_event.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const Rain := preload("res://scripts/village/rain.gd")
const Npc := preload("res://scripts/npc/npc.gd")

const SHOP := Vector3(-14, 0, -12)
## Lada z poczestunkiem na dozynkach, przodem do drogi do stodoly.
const STALL := Vector3(-2.6, 0, 14)
const CAN_SCALE := 16.0
const GREY_SKY := Color("7d8790")

## Ustawiane przed dodaniem do drzewa.
var life: Life
var event: DayEvent

## Rzeczy przyczepione poza ta scena, np. parasole postaci.
var _attached: Array[Node] = []
## Zmienione rzeczy we wsi: [obiekt, wlasnosc, stara wartosc].
var _undo: Array[Array] = []
var _can: Node3D
var _candle: OmniLight3D
var _time := 0.0


func _ready() -> void:
	_show_prices()
	match event.id:
		DayEvent.PROMO:
			_build_promo()
		DayEvent.STRIKE:
			_build_strike()
		DayEvent.BLACKOUT:
			_build_blackout()
		DayEvent.HARVEST:
			_build_harvest()
		DayEvent.RAIN:
			_build_rain()
		DayEvent.BIRTHDAY:
			_build_birthday()
	life.refresh_nav()


func _exit_tree() -> void:
	for node in _attached:
		if is_instance_valid(node):
			node.queue_free()
	for step in _undo:
		if is_instance_valid(step[0]):
			step[0].set(step[1], step[2])
	life.refresh_nav()


func _process(delta: float) -> void:
	_time += delta
	if _can != null:
		_can.rotation = Vector3(sin(_time * 1.1) * 0.03, 0, sin(_time * 0.8) * 0.05)
	if _candle != null:
		_candle.light_energy = 1.6 + sin(_time * 11.0) * 0.08 + sin(_time * 17.3) * 0.08


## Zmienia wlasnosc i zapamietuje stara wartosc na koniec.
func _change(object: Object, property: String, value: Variant) -> void:
	_undo.append([object, property, object.get(property)])
	object.set(property, value)


func _show_prices() -> void:
	for label: Label3D in life.in_village("price_text"):
		var product: StringName = label.get_meta("product")
		if event.is_cheaper(product):
			_change(label, "text", Catalog.format_money(event.price_of(product)))
			# Na czarnej tablicy cena jest biala, a na zoltej karteczce i tak czerwona.
			if label.modulate.g > 0.5:
				_change(label, "modulate", UiKit.YELLOW)


# --- Zdarzenia ------------------------------------------------------------------

## Dmuchana reklama kolysze sie na dachu i widac ja z polowy wsi.
func _build_promo() -> void:
	_can = B.group(self, "GiantCan", SHOP + Vector3(3.6, 3.9, 2.4))
	B.model(_can, "props/can_%s" % event.product, Vector3.ZERO).scale = Vector3.ONE * CAN_SCALE
	for side: float in [-1.0, 1.0]:
		B.box(_can, Vector3(0.05, 0.5, 0.05), Vector3(side * 1.25, 0, 0.6), Color.WHITE, false)
	var board := B.group(self, "PromoSign", SHOP + Vector3(-2.2, 5.15, 4.3))
	board.rotation_degrees.z = 4.0
	B.box(board, Vector3(4.4, 1.35, 0.08), Vector3.ZERO, UiKit.YELLOW, false)
	B.sign_text(board, "HIT DNIA", Vector3(0, 1.1, 0.05), 0.34, UiKit.BLACK)
	var text := B.sign_text(board, event.title(), Vector3(0, 0.5, 0.05), 0.82, UiKit.RED)
	text.uppercase = true


func _build_strike() -> void:
	for i in life.in_village("trash_bin").size():
		var bin: Node3D = life.in_village("trash_bin")[i]
		var side := -1.0 if i % 2 else 1.0
		var pile := B.group(self, "Pile", bin.global_transform * Vector3(side * 1.45, 0, 0.05), rad_to_deg(bin.global_rotation.y) + i * 25.0 - 60.0)
		B.model(pile, "props/garbage_pile", Vector3.ZERO)
		B.solid(pile, Vector3(1.5, 0.7, 0.8), Vector3.ZERO)
		# Transparent z kartonu, wetkniety za smietnikiem.
		var sign := B.group(self, "Sign", bin.global_transform * Vector3(-side * 0.55, 0, -0.3), rad_to_deg(bin.global_rotation.y))
		sign.rotation_degrees.z = 5.0 * side
		B.box(sign, Vector3(0.05, 1.9, 0.04), Vector3.ZERO, Color("7a5a3a"), false)
		B.box(sign, Vector3(0.95, 0.5, 0.03), Vector3(0, 1.45, 0.03), Color("d8c39a"), false)
		B.sign_text(sign, "STRAJK", Vector3(0, 1.78, 0.05), 0.26, UiKit.RED)
		B.sign_text(sign, "SPRZĄTAJCIE SE SAMI", Vector3(0, 1.56, 0.05), 0.11, UiKit.BLACK)


func _build_blackout() -> void:
	for lamp: Light3D in life.in_village("shop_light"):
		_change(lamp, "visible", false)
	for part: Node in life.village.get_node("ShopMagda").find_children("Light*", "MeshInstance3D", true, false):
		_change(part, "material_override", B.material(Color("3b3d42")))
	for sign: Label3D in life.in_village("fridge_sign"):
		_change(sign, "text", "CIEPŁE PIWO")
		_change(sign, "modulate", Color("9aa3ad"))
	# Lampy to nie wszystko: niebo doswietla nawet pokoj bez okien, wiec sonda przyciemnia samo wnetrze.
	var gloom := ReflectionProbe.new()
	gloom.position = SHOP + Vector3(0, 1.5, 0)
	# Troche wieksza niz pokoj, bo przy brzegach slabnie.
	gloom.size = Vector3(11.2, 5.0, 8.2)
	gloom.blend_distance = 0.3
	gloom.interior = true
	gloom.intensity = 0.0
	gloom.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	gloom.ambient_color = Color("5a6a86")
	gloom.ambient_color_energy = 0.35
	add_child(gloom)
	var candle := B.group(self, "Candle", SHOP + Vector3(2.9, 1.06, -0.95))
	B.model(candle, "props/candle", Vector3.ZERO).scale = Vector3.ONE * 1.3
	B.model(self, "props/candle", SHOP + Vector3(0.35, 1.06, -1.35))
	_candle = OmniLight3D.new()
	_candle.position.y = 0.45
	_candle.light_color = Color("ffab52")
	_candle.omni_range = 5.5
	candle.add_child(_candle)
	var note := B.group(self, "Note", SHOP + Vector3(-0.95, 2.12, 4.05))
	note.rotation_degrees.z = -3.0
	B.box(note, Vector3(0.95, 0.72, 0.02), Vector3.ZERO, UiKit.WHITE, false)
	B.sign_text(note, "NIE MA PRĄDU", Vector3(0, 0.54, 0.02), 0.19, UiKit.RED)
	B.sign_text(note, "PIWO CIEPŁE", Vector3(0, 0.33, 0.02), 0.17, UiKit.BLACK)
	B.sign_text(note, "KIEŁBASA ODWAŻNYM", Vector3(0, 0.15, 0.02), 0.11, UiKit.BLACK)


## Po obu stronach drogi do stodoly, a sama droga zostaje wolna.
func _build_harvest() -> void:
	var stall := B.group(self, "Stall", STALL, 90.0)
	B.model(stall, "props/feast_stall", Vector3.ZERO)
	B.solid(stall, Vector3(2.8, 1.0, 0.7), Vector3(0, 0, 0.45))
	B.solid(stall, Vector3(2.6, 2.5, 0.15), Vector3(0, 0, -0.6))
	B.sign_text(stall, "DOŻYNKI", Vector3(0, 2.77, 0.7), 0.4, UiKit.RED)
	for spot: Vector3 in [Vector3(6.4, 0, 12.2), Vector3(6.4, 0, 16.6)]:
		var table := B.group(self, "Table", spot, 90.0)
		B.model(table, "props/feast_table", Vector3.ZERO)
		B.solid(table, Vector3(2.9, 0.8, 0.85), Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			B.solid(table, Vector3(2.7, 0.46, 0.26), Vector3(0, 0, side * 0.86))
	B.model(self, "props/harvest_wreath", Vector3(-1.4, 0, 17.6), 100.0).scale = Vector3.ONE * 1.15
	B.solid(self, Vector3(0.9, 1.6, 0.9), Vector3(-1.4, 0, 17.6))
	for bale: Array in [[Vector3(-1.7, 0, 9.8), 20.0], [Vector3(-1.75, 0.46, 9.85), 65.0], [Vector3(-2.7, 0, 9.5), 100.0], [Vector3(5.4, 0, 20.4), -15.0], [Vector3(6.5, 0, 20.6), 8.0]]:
		B.model(self, "props/hay_bale", bale[0], bale[1])
	B.solid(self, Vector3(1.8, 0.9, 0.8), Vector3(-2.1, 0, 9.7))
	B.solid(self, Vector3(2.1, 0.46, 0.6), Vector3(5.95, 0, 20.5))
	for z: float in [9.0, 13.5, 18.0, 22.5]:
		B.model(self, "props/bunting", Vector3(2, 0, z))


func _build_rain() -> void:
	add_child(Rain.new())
	_change(life.day_cycle, "gloom", 0.85)
	var environment := (life.village.get_node("Sky") as WorldEnvironment).environment
	_change(environment, "fog_density", 0.011)
	_change(environment, "fog_light_color", GREY_SKY)
	var sky := environment.sky.sky_material as ProceduralSkyMaterial
	for property: String in ["sky_top_color", "sky_horizon_color", "ground_horizon_color"]:
		_change(sky, property, GREY_SKY.darkened(0.15) if property == "sky_top_color" else GREY_SKY)
	for npc: Npc in life.in_village("npc"):
		# Pies sie nie skarzy, a pani Magda siedzi pod dachem.
		if npc.npc_id not in [&"dog", &"magda"]:
			var umbrella := B.model(npc, "props/umbrella", Vector3(0.4, 0.84, 0.1), npc.position.x * 40.0)
			umbrella.rotation_degrees.z = 9.0
			_attached.append(umbrella)


func _build_birthday() -> void:
	var rival := life.rival.npc_body()
	var skeleton := rival.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head := BoneAttachment3D.new()
	head.bone_name = "head"
	skeleton.add_child(head)
	var hat := B.model(head, "props/party_hat", Vector3(0.12, 0.98, 0.05))
	hat.scale = Vector3.ONE * 1.6
	hat.rotation_degrees.z = -12.0
	_attached.append(head)
	_attached.append(B.model(rival, "props/balloons", Vector3(-0.35, 0.75, -0.1)))
