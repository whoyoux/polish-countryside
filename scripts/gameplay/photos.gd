class_name Photos
extends LifeModule
## Zdjecia do porannej gazetki. O tym, ktora chwila jest smieszna, decyduje gospodarz, a zdjecie kazdy komputer
## robi sam, bo i tak ma u siebie cala scene. Dzieki temu przez siec idzie tylko krotka wiadomosc.
## Wiadomosc "photo": rodzaj "k", bohater "o", podpisani kumple "f", liczba do losowania podpisu "n".
## Obraz wraca z karty graficznej asynchronicznie, a plik zapisuje watek w tle, wiec gra sie nie przycina.

const Rules := preload("res://scripts/gameplay/photo_rules.gd")

const DEFAULT_FOLDER := "user://photos"
const SIZE := Vector2i(900, 600)
const FOV := 48.0
const FRIEND_DISTANCE := 5.0
const OFFICER_DISTANCE := 12.0
## Kto lezy co chwile, nie zajmuje calego dnia.
const MAX_PER_DAY := 10
const GAP_SECONDS := 4.0
## Warstwy tylko na czas zdjecia: wlasne cialo widzi sam aparat, a rece i tabliczki tylko gracz.
const BODY_LAYER := 1 << 19
const HANDS_LAYER := 1 << 18
const ALL_LAYERS := (1 << 20) - 1

## Testy i zrzuty nie zostawiaja plikow. Ustawia to main.gd.
static var keeps_files := true

## Najlepsze zdjecie dnia: dzien -> { "kind", "score", "text", "texture" }.
var best := {}

## U gospodarza: chwile, ktore zaraz beda najlepsze, { "k", "o", "t" }.
var _due: Array[Dictionary] = []
## U gospodarza: co juz dzis bylo, "rodzaj:gracz".
var _taken := {}
var _next_at := 0.0
var _was_out := {}
var _viewport: SubViewport
var _camera: Camera3D
var _busy := false
var _saving := -1


## Obok ustawien, tak jak zapisy gry.
static func folder() -> String:
	return DEFAULT_FOLDER if Settings.path == Settings.DEFAULT_PATH else Settings.path.get_basename() + "-photos"


## Otwiera folder ze zdjeciami w systemie, takze gdy jeszcze zadnego nie ma.
static func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(folder())
	OS.shell_open(ProjectSettings.globalize_path(folder()))


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Tak jak ekran gry, zeby karta nie musiala przygotowywac osobnych shaderow.
	_viewport.msaa_3d = get_viewport().msaa_3d
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.cull_mask = ALL_LAYERS & ~HANDS_LAYER
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_viewport.add_child(_camera)
	_camera.current = true
	# Pierwsza klatka z drugiej kamery trwa kilka razy dluzej, wiec niech przepadnie przy wczytywaniu swiata.
	_camera.look_at_from_position(Vector3(0, 5, 24), Vector3(0, 1, 0))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _exit_tree() -> void:
	_finish_saving()


## Najlepsze zdjecie z tego dnia albo pusty slownik.
func best_of(day: int) -> Dictionary:
	return best.get(day, {})


# --- Gospodarz ----------------------------------------------------------------

func host_tick(_delta: float) -> void:
	for peer: int in life.zuls:
		var out := life.zul_of(peer).is_passed_out()
		if out and not _was_out.get(peer, false):
			_expect(&"blackout", peer)
		_was_out[peer] = out
	for entry: Dictionary in _due.duplicate():
		if GameClock.now() >= float(entry.t):
			_due.erase(entry)
			host_take(entry.k, entry.o)


func _expect(kind: StringName, peer: int) -> void:
	_due.append({ "k": kind, "o": peer, "t": GameClock.now() + float(Rules.KINDS[kind].wait) })


## Kopniak i potracenie przychodza zaraz po samej wywrotce i sa od niej ciekawsze.
func _upgrade(kind: StringName, peer: int) -> void:
	for entry in _due:
		if int(entry.o) == peer and entry.k in [&"fall", &"kicked"]:
			entry.k = kind


func host_take(kind: StringName, peer: int) -> void:
	var hero := life.world.player_of(peer)
	var key := "%s:%d" % [kind, peer]
	if hero == null or life.trip.is_away(peer) or _taken.has(key) or _taken.size() >= MAX_PER_DAY or GameClock.now() < _next_at:
		return
	# Komu uciekl albo kogo zlapal, tego juz nie goni.
	if kind == &"chase" and (life.officer.state != Officer.State.CHASE or life.officer.target != peer):
		return
	_taken[key] = true
	_next_at = GameClock.now() + GAP_SECONDS
	var friends: Array[int] = []
	for player: Player in life.world.players():
		if player != hero and not life.trip.is_away(player.peer_id) and player.global_position.distance_to(hero.global_position) < FRIEND_DISTANCE:
			friends.append(player.peer_id)
	life.broadcast({ "a": "photo", "k": kind, "o": peer, "f": friends.slice(0, Rules.MAX_FRIENDS), "n": randi() % 1000 })


# --- U wszystkich -------------------------------------------------------------

func apply(message: Dictionary) -> void:
	match String(message.a):
		"photo":
			_take(StringName(message.k), int(message.o), message.f, int(message.n))
		"night":
			_due.clear()
			_taken.clear()
			for day: int in best.keys():
				if day < int(message.d) - 1:
					best.erase(day)
		"fall":
			if life.is_authority():
				_expect(&"fall", int(message.o))
		"kicked", "hurl":
			if life.is_authority():
				_upgrade(StringName(message.a), int(message.o))
		"officer":
			if life.is_authority() and int(message.s) == Officer.State.CHASE:
				_expect(&"chase", int(message.t))


func _take(kind: StringName, peer: int, friends: Array, roll: int) -> void:
	var hero := life.world.player_of(peer)
	if hero == null:
		return
	var names := []
	var points: Array[Vector3] = [_chest(hero)]
	for id: int in friends:
		var friend := life.world.player_of(id)
		if friend != null:
			names.append(friend.display_name)
			points.append(_chest(friend))
	var officer := life.officer.npc_body().global_position + Vector3.UP
	if kind == &"chase" and officer.distance_to(points[0]) < OFFICER_DISTANCE:
		points.append(officer)
	var entry := { "kind": kind, "score": Rules.score_of(kind, names.size()), "text": Rules.caption(kind, hero.display_name, names, roll), "day": life.day }
	if _viewport == null:
		# Bez okna nie ma obrazu, ale reszta dziala tak samo.
		_develop(Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8), entry)
		return
	if _busy:
		return
	var spot := Rules.camera_spot(points, -Basis(Vector3.UP, hero.yaw).z, _is_free)
	if spot == Vector3.INF:
		return
	_camera.look_at_from_position(spot, Rules.middle_of(points))
	_shoot(entry)


static func _chest(player: Player) -> Vector3:
	return player.head_place() + Vector3.UP * 0.2 if player.lying or player.is_fallen() else player.global_position + Vector3.UP


## Nic nie stoi miedzy aparatem a punktem, a sam aparat nie tkwi w scianie.
func _is_free(spot: Vector3, point: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(point, spot, Item.LAYER_WORLD)
	if not space.intersect_ray(ray).is_empty():
		return false
	var room := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	room.shape = ball
	room.transform.origin = spot
	room.collision_mask = Item.LAYER_WORLD
	return space.intersect_shape(room, 1).is_empty()


## Jedna klatka z drugiej kamery. Wlasne cialo gracz ma ukryte, wiec na te klatke dostaje je tylko aparat.
func _shoot(entry: Dictionary) -> void:
	_busy = true
	var changed: Array[Array] = []
	for player: Player in life.world.players():
		if player.is_local:
			for mesh: GeometryInstance3D in player.model_root.find_children("*", "GeometryInstance3D", true, false):
				changed.append([mesh, mesh.layers, mesh.cast_shadow])
				mesh.layers = BODY_LAYER
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if player.hands != null:
				for mesh: GeometryInstance3D in player.hands.find_children("*", "GeometryInstance3D", true, false):
					changed.append([mesh, mesh.layers, mesh.cast_shadow])
					mesh.layers = HANDS_LAYER
		changed.append([player.name_label, player.name_label.layers, player.name_label.cast_shadow])
		player.name_label.layers = HANDS_LAYER
	var eye := get_viewport().get_camera_3d()
	var eye_mask := eye.cull_mask if eye != null else 0
	if eye != null:
		eye.cull_mask = eye_mask & ~BODY_LAYER
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	for entry_before in changed:
		if is_instance_valid(entry_before[0]):
			entry_before[0].layers = entry_before[1]
			entry_before[0].cast_shadow = entry_before[2]
	if is_instance_valid(eye):
		eye.cull_mask = eye_mask
	_read_back(entry)


func _read_back(entry: Dictionary) -> void:
	var device := RenderingServer.get_rendering_device()
	if device != null:
		var texture := RenderingServer.texture_get_rd_texture(_viewport.get_texture().get_rid())
		if device.texture_get_data_async(texture, 0, _on_pixels.bind(entry)) == OK:
			return
	_busy = false
	_develop(_viewport.get_texture().get_image(), entry)


func _on_pixels(pixels: PackedByteArray, entry: Dictionary) -> void:
	_busy = false
	if pixels.size() == SIZE.x * SIZE.y * 4:
		_develop(Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8, pixels), entry)


## Na pierwsza strone trafia najlepsze, a do folderu wszystkie. Przy remisie wygrywa wczesniejsze.
func _develop(image: Image, entry: Dictionary) -> void:
	# Niebo ma w tym obrazie zerowe krycie, a na papierze nic nie moze przeswitywac.
	image.convert(Image.FORMAT_RGB8)
	var before := best_of(entry.day)
	if before.is_empty() or int(entry.score) > int(before.score):
		entry.texture = ImageTexture.create_from_image(image)
		best[entry.day] = entry
	if keeps_files:
		_finish_saving()
		var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "-")
		var path := folder().path_join("%s-%s.jpg" % [stamp, entry.kind])
		_saving = WorkerThreadPool.add_task(_save.bind(image, path))


static func _save(image: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if image.save_jpg(path, 0.9) != OK:
		push_warning("Nie mozna zapisac zdjecia: %s" % path)


func _finish_saving() -> void:
	if _saving >= 0:
		WorkerThreadPool.wait_for_task_completion(_saving)
		_saving = -1
