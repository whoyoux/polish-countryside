extends SceneTree
## Zrzut modelu z kilku stron, w świetle wsi. Przedmiot ma na ostatnim obrazku obok siebie postać, żeby było widać
## skalę. Postać jest pokazana w pozach z gry. Uruchamia go tools/models/preview.sh.

const B := preload("res://scripts/village/builder.gd")
const PERSON := "zul_waciak"

const PANEL := Vector2i(640, 640)
const COLUMNS := 3
## Skąd patrzy kamera (stopnie: obrót, wysokość), animacja postaci i jej sekunda. Obrót 0 to widok z przodu.
const THING_VIEWS: Array[Array] = [
	[Vector2(30, 18)], [Vector2(-60, 12)], [Vector2(205, 20)], [Vector2(0, 5)], [Vector2(20, 55)], [Vector2(15, 10)],
]
const PERSON_VIEWS: Array[Array] = [
	[Vector2(20, 8), "Idle", 0.3], [Vector2(90, 5), "Idle", 0.3], [Vector2(200, 12), "Idle", 0.3],
	[Vector2(35, 8), "Walking_A", 0.25], [Vector2(-40, 8), "Running_A", 0.15], [Vector2(65, 25), "Lie_Idle", 0.0],
	[Vector2(30, 10), "Sit_Chair_Idle", 0.0], [Vector2(-50, 10), "2H_Melee_Idle", 0.0], [Vector2(150, 12), "Walking_A", 0.7],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var views := _views(args[0])
	@warning_ignore("integer_division")
	var sheet := Image.create_empty(PANEL.x * COLUMNS, PANEL.y * (views.size() / COLUMNS), false, Image.FORMAT_RGB8)
	var stages: Array[SubViewport] = []
	for i in views.size():
		stages.append(_stage(args[0], views[i], i == views.size() - 1))
	for frame in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	for i in views.size():
		var picture := stages[i].get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		@warning_ignore("integer_division")
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, PANEL), Vector2i(i % COLUMNS, i / COLUMNS) * PANEL)
	quit(sheet.save_png(args[1]))


## Zwierzę ma własne animacje, inne niż ludzie: każda jest na dwóch obrazkach, w różnych chwilach.
func _views(path: String) -> Array[Array]:
	if not path.begins_with("characters/"):
		return THING_VIEWS
	var animal := (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate()
	var player := animal.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if player == null:
		animal.free()
		return PERSON_VIEWS
	var views: Array[Array] = [[Vector2(20, 10), "Idle", 0.0], [Vector2(-90, 5), "Idle", 0.0], [Vector2(200, 15), "Idle", 0.0]]
	for animation in player.get_animation_list():
		for part: float in [0.3, 0.55]:
			views.append([Vector2(55, 10), animation, player.get_animation(animation).length * part])
	while views.size() % COLUMNS != 0:
		views.append([Vector2(0, 5), "Idle", 0.0])
	animal.free()
	return views


func _stage(path: String, shot: Array, last: bool) -> SubViewport:
	var view := SubViewport.new()
	view.size = PANEL
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	# Światło i niebo prosto z wsi, bez budowania całej wsi. Skrypty gry wczytujemy dopiero tutaj,
	# bo przy starcie programu nie ma jeszcze autoloadów, z których korzystają.
	var village: Node3D = load("res://scripts/village/village.gd").new()
	village._build_sky()
	for node in village.get_children():
		village.remove_child(node)
		view.add_child(node)
	village.free()
	var ground := Node3D.new()
	view.add_child(ground)
	B.box(ground, Vector3(80, 1, 80), Vector3(0, -1, 0), Color("6f8f45"), false)

	var seen: AABB
	if shot.size() > 1:
		var person: Node3D = load("res://scripts/characters/character_model.gd").make(path.get_file())
		view.add_child(person)
		_pose(person, shot[1], shot[2])
		seen = AABB(Vector3(-0.75, 0, -0.75), Vector3(1.5, 2.3, 1.5))
		if person.get_node("Rig/Skeleton3D").find_bone("upperarm.l") < 0:
			seen = bounds(person)
		elif shot[1] == "Lie_Idle":
			seen = AABB(Vector3(-0.9, 0, -1.9), Vector3(1.8, 0.8, 2.4))
	else:
		var model := (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate() as Node3D
		view.add_child(model)
		seen = bounds(model)
		if last:
			seen = seen.merge(_add_person(view, seen.position.x - 0.8))

	var camera := Camera3D.new()
	camera.fov = 30
	view.add_child(camera)
	var angle: Vector2 = shot[0]
	var from := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(angle.y)).rotated(Vector3.UP, deg_to_rad(angle.x))
	camera.look_at_from_position(seen.get_center() + from * seen.size.length() * 1.75, seen.get_center())
	return view


func _add_person(view: SubViewport, x: float) -> AABB:
	var characters: GDScript = load("res://scripts/characters/character_model.gd")
	var person: Node3D = characters.make(PERSON)
	person.scale = Vector3.ONE * characters.SCALE
	person.position.x = x
	view.add_child(person)
	_pose(person, "Idle", 0.0)
	return AABB(person.position - Vector3(0.5, 0, 0.4), Vector3(1.0, 1.8, 0.8))


func _pose(person: Node3D, animation: String, second: float) -> void:
	var player := person.find_child("AnimationPlayer", true, false) as AnimationPlayer
	player.play(animation)
	player.seek(second, true)
	player.pause()


## Wymiary modelu, który stoi już w scenie.
static func bounds(model: Node3D) -> AABB:
	var whole := AABB()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var box := (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	return whole
