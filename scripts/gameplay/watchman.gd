class_name Watchman
extends PropertyGuard
## Stroz w opuszczonym PGR. Widzi tylko to, na co swieci latarka, wiec trzeba chodzic za snopem swiatla.
## Zlapanemu zabiera caly zlom i wyrzuca go za brame.

const East := preload("res://scripts/village/places_east.gd")

const BEAM := 11.0
const BEAM_ANGLE := deg_to_rad(24.0)


func _setup() -> void:
	id = &"watchman"
	area = East.PGR
	sight = BEAM
	view_angle = BEAM_ANGLE
	chase_speed = 5.3
	var center := area.get_center()
	var north := area.position.y + 8.0
	var south := area.end.y - 8.0
	route = [
		Vector3(area.position.x + 5.0, 0, center.y - 2.0), Vector3(center.x - 3.5, 0, north + 8.0), Vector3(center.x - 3.5, 0, north), Vector3(center.x + 3.5, 0, north),
		Vector3(center.x + 3.5, 0, north + 8.0), Vector3(center.x + 8.0, 0, center.y), Vector3(center.x + 3.5, 0, south - 8.0), Vector3(center.x + 3.5, 0, south),
		Vector3(center.x - 3.5, 0, south), Vector3(center.x - 3.5, 0, south - 8.0),
	]
	gate = Vector3(area.position.x - 5.0, 0.05, center.y)


func _ready() -> void:
	super()
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0.3, 1.25, 0.35)
	# Swiatlo swieci wzdluz -Z, a postac stoi przodem do +Z.
	lamp.rotation.y = PI
	lamp.spot_range = BEAM + 2.0
	lamp.spot_angle = rad_to_deg(BEAM_ANGLE)
	lamp.light_energy = 6.0
	lamp.light_color = Color("ffe9a8")
	_npc.add_child(lamp)
	# Za dnia swiatla prawie nie widac, wiec snop jest tez bryla.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = BEAM * tan(BEAM_ANGLE) * 0.8
	cone.height = BEAM
	cone.cap_bottom = false
	cone.radial_segments = 24
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.9, 0.55, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	beam.mesh = cone
	beam.material_override = glass
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0.3, 1.25, 0.35 + BEAM / 2.0)
	# Czubek stozka jest na gorze (+Y), a ma byc przy latarce.
	beam.rotation.x = -PI / 2.0
	_npc.add_child(beam)


func _is_suspect(player: Player, _zul: ZulState) -> bool:
	return contains(player.global_position)


func _punish(peer: int, zul: ZulState) -> void:
	life.night_shift.caught(peer)
	if zul.scrap_weight() > 0:
		for kind: StringName in zul.scrap.keys():
			while zul.scrap.has(kind):
				zul.remove_scrap(kind)
		life.tell(peer, { "a": "note", "t": "Złom został w PGR-ze. Razem z twoją godnością." })
