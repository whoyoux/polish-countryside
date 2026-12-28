extends RefCounted
## Klocki, z których składa się wieś: modele, kolizje, napisy i proste bryły. Pozycja to zawsze środek podstawy.

static var _materials := {}
static var _box: BoxMesh
static var _cylinder: CylinderMesh
static var _tints := {}
static var _sign_font: FontVariation


static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 1.0
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[color] = mat
	return _materials[color]


static func group(parent: Node3D, name: String, pos: Vector3, turn_deg := 0.0) -> Node3D:
	var node := Node3D.new()
	node.name = name
	node.position = pos
	node.rotation_degrees.y = turn_deg
	parent.add_child(node, true)
	return node


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, solid := true) -> void:
	var center := pos + Vector3.UP * size.y * 0.5
	_mesh(parent, _unit_box(), center, color).scale = size
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		collider(parent, shape, center)


## Model z assets/models, np. "props/bench", bez kolizji. Kolizje daje osobno collider().
static func model(parent: Node3D, path: String, pos: Vector3, turn_deg := 0.0) -> Node3D:
	var node := (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate() as Node3D
	node.position = pos
	node.rotation_degrees.y = turn_deg
	parent.add_child(node, true)
	return node


## Swiecaca bryla bez kolizji, np. okno, w ktorym pali sie swiatlo.
static func glow(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := _mesh(parent, _unit_box(), pos + Vector3.UP * size.y * 0.5, color)
	node.scale = size
	node.material_override = mat


static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, solid := true) -> void:
	var center := pos + Vector3.UP * height * 0.5
	_mesh(parent, _unit_cylinder(), center, color).scale = Vector3(radius, height, radius)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collider(parent, shape, center)


## Napis namalowany na tablicy, tym samym krojem co reszta gry.
static func sign_text(parent: Node3D, text: String, pos: Vector3, height: float, color: Color) -> Label3D:
	if _sign_font == null:
		_sign_font = FontVariation.new()
		_sign_font.base_font = load("res://assets/fonts/SofiaSansExtraCondensed.ttf")
		_sign_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 850}
	var label := Label3D.new()
	label.text = text
	label.font = _sign_font
	label.font_size = 96
	label.pixel_size = height / 96.0
	label.modulate = color
	label.outline_size = 0
	label.position = pos
	parent.add_child(label)
	return label


## Zawija napis, zeby nie wystawal poza tablice tej szerokosci (w metrach), takze po angielsku.
static func wrap_text(label: Label3D, width: float) -> void:
	label.width = width / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -14.0


## Droga z dwumetrowych kawalkow polnej drogi (nature/dirt_track), od `from` w strone +Z w ukladzie rodzica.
static func dirt_road(parent: Node3D, from: Vector3, length: float, width := 3.0, turn_deg := 0.0) -> void:
	var pieces := maxi(roundi(length / 2.0), 1)
	var step := length / pieces
	var line := Transform3D(Basis(Vector3.UP, deg_to_rad(turn_deg)), from)
	var places: Array[Transform3D] = []
	for i in pieces:
		# Co ktorys kawalek jest obrocony, zeby kepki trawy sie nie powtarzaly.
		var turned := Basis(Vector3.UP, PI * (i * i % 3 % 2)).scaled(Vector3(width / 3.0, 1.0, step / 2.0))
		places.append(line * Transform3D(turned, Vector3(0, 0, (i + 0.5) * step)))
	many_models(parent, "nature/dirt_track", places, false)


## Sama kolizja, gdy wyglad daje model. Pozycja jak w box(): srodek podstawy.
static func solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	collider(parent, shape, pos + Vector3.UP * size.y * 0.5)


static func collider(parent: Node3D, shape: Shape3D, center: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	parent.add_child(body)


## Wiele kopii jednej siatki w jednym wywołaniu rysowania. Bez koloru zostaje materiał siatki.
static func many(parent: Node3D, mesh: Mesh, transforms: Array[Transform3D], color := Color.TRANSPARENT, shadow := true) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	if color != Color.TRANSPARENT:
		node.material_override = material(color)
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Wiele kopii jednego modelu, rysowanych razem: puszki na polce, sztachety, drzewa.
## Rzeczom plaskim jak ziemia wylacz cien, bo i tak go nie widac. Kazda czesc modelu to osobny wezel, a te
## o nazwie "Leaves..." trafiaja do grupy "leaves", zeby dalo sie nimi ruszac na wietrze.
static func many_models(parent: Node3D, path: String, transforms: Array[Transform3D], shadow := true) -> Array[MultiMeshInstance3D]:
	var made: Array[MultiMeshInstance3D] = []
	var sample := (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate() as Node3D
	for node: Node in sample.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		var placed: Array[Transform3D] = []
		for place in transforms:
			placed.append(place * part.transform)
		var drawn := many(parent, part.mesh, placed, Color.TRANSPARENT, shadow)
		if part.name.begins_with("Leaves"):
			drawn.add_to_group("leaves")
		made.append(drawn)
	sample.free()
	return made


## Maluje czesc modelu na podany kolor. W modelu musi byc zrobiona z koloru "tint", wtedy gradient zostaje.
static func tint(model: Node3D, part: String, color: Color) -> void:
	for node: Node in model.find_children(part + "*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if not _tints.has(color):
			var mat := piece.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			mat.albedo_color = color
			_tints[color] = mat
		piece.material_override = _tints[color]


## Jedna siatka na wszystkie pudelka i jedna na walce, rozciagane skala wezla. Dzieki temu karta graficzna
## rysuje takie same bryly w jednym kolorze za jednym razem.
static func _unit_box() -> Mesh:
	if _box == null:
		_box = BoxMesh.new()
	return _box


static func _unit_cylinder() -> Mesh:
	if _cylinder == null:
		_cylinder = CylinderMesh.new()
		_cylinder.top_radius = 1.0
		_cylinder.bottom_radius = 1.0
		_cylinder.height = 1.0
		_cylinder.radial_segments = 24
		_cylinder.rings = 0
	return _cylinder


static func _mesh(parent: Node3D, mesh: Mesh, center: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = center
	node.material_override = material(color)
	parent.add_child(node)
	return node
