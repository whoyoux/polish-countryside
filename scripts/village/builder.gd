extends RefCounted
## Proste klocki, z których składa się wieś. Pozycja to zawsze środek podstawy.

static var _materials := {}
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
	var mesh := BoxMesh.new()
	mesh.size = size
	var center := pos + Vector3.UP * size.y * 0.5
	_mesh(parent, mesh, center, color)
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
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh(parent, mesh, pos + Vector3.UP * size.y * 0.5, color).material_override = mat


static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, solid := true) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var center := pos + Vector3.UP * height * 0.5
	_mesh(parent, mesh, center, color)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collider(parent, shape, center)


## Dach dwuspadowy z kalenicą wzdłuż osi X.
static func roof(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := PrismMesh.new()
	mesh.size = Vector3(size.z, size.y, size.x)
	var node := _mesh(parent, mesh, pos + Vector3.UP * size.y * 0.5, color)
	node.rotation_degrees.y = 90.0


static func spire(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 4
	var node := _mesh(parent, mesh, pos + Vector3.UP * height * 0.5, color)
	node.rotation_degrees.y = 45.0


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
static func many(parent: Node3D, mesh: Mesh, transforms: Array[Transform3D], color := Color.TRANSPARENT) -> void:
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
	parent.add_child(node)


## Wiele kopii jednego modelu, rysowanych razem: puszki na polce, sztachety, drzewa.
static func many_models(parent: Node3D, path: String, transforms: Array[Transform3D]) -> void:
	var sample := (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate() as Node3D
	for node: Node in sample.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		var placed: Array[Transform3D] = []
		for place in transforms:
			placed.append(place * part.transform)
		many(parent, part.mesh, placed)
	sample.free()


## Maluje czesc modelu na podany kolor. W modelu musi byc zrobiona z koloru "tint", wtedy gradient zostaje.
static func tint(model: Node3D, part: String, color: Color) -> void:
	for node: Node in model.find_children(part + "*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if not _tints.has(color):
			var mat := piece.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			mat.albedo_color = color
			_tints[color] = mat
		piece.material_override = _tints[color]


static func _mesh(parent: Node3D, mesh: Mesh, center: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = center
	node.material_override = material(color)
	parent.add_child(node)
	return node
