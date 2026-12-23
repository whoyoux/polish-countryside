extends SceneTree
## Zrzut modelu z czterech stron, w świetle wsi. Na ostatnim obrazku obok stoi postać, żeby było widać skalę.
## Uruchamia go tools/models/preview.sh.

const B := preload("res://scripts/village/builder.gd")
const PERSON := "res://assets/characters/Barbarian.glb"

const PANEL := Vector2i(800, 600)
## Skąd patrzy kamera (stopnie: obrót, wysokość) na kolejnych obrazkach. Obrót 0 to widok z przodu.
const ANGLES: Array[Vector2] = [Vector2(30, 18), Vector2(-60, 12), Vector2(205, 20), Vector2(15, 10)]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var scene := load("res://assets/models/%s.glb" % args[0]) as PackedScene
	if scene == null:
		quit(1)
		return
	var sheet := Image.create_empty(PANEL.x * 2, PANEL.y * 2, false, Image.FORMAT_RGB8)
	for i in ANGLES.size():
		var view := _stage(scene, ANGLES[i], i == ANGLES.size() - 1)
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		@warning_ignore("integer_division")
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, PANEL), Vector2i(i % 2, i / 2) * PANEL)
		view.queue_free()
	quit(sheet.save_png(args[1]))


func _stage(scene: PackedScene, angle: Vector2, with_person: bool) -> SubViewport:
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

	var model := scene.instantiate() as Node3D
	view.add_child(model)
	var seen := bounds(model)
	if with_person:
		# Świat i gracz odwołują się do siebie nawzajem. Bez świata wczytanego najpierw Godot zgłasza błąd.
		load("res://scripts/world/world.gd")
		var player: GDScript = load("res://scripts/player/player.gd")
		var person := (load(PERSON) as PackedScene).instantiate() as Node3D
		player.hide_gear(person)
		person.scale = Vector3.ONE * player.CHARACTER_SCALE
		person.position.x = seen.position.x - 0.8
		view.add_child(person)
		(person.find_child("AnimationPlayer") as AnimationPlayer).play("Idle")
		seen = seen.merge(AABB(person.position - Vector3(0.5, 0, 0.4), Vector3(1.0, 1.8, 0.8)))

	var camera := Camera3D.new()
	camera.fov = 30
	view.add_child(camera)
	var from := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(angle.y)).rotated(Vector3.UP, deg_to_rad(angle.x))
	camera.look_at_from_position(seen.get_center() + from * seen.size.length() * 1.8, seen.get_center())
	return view


## Wymiary modelu, który stoi już w scenie.
static func bounds(model: Node3D) -> AABB:
	var whole := AABB()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var box := (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	return whole
