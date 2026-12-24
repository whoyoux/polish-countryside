class_name Allotments
extends PropertyGuard
## Ogrodki dzialkowe: sloiki z ogorkami przy altankach (ratuja na kaca) i pan Henio z grabiami.
## Chodzic wolno, ale kto na jego oczach cos wezmie, ten dostaje grabiami i traci ogorki z polowa puszek.
## Wiadomosci: prosba "pickle" (sloik "i"), stan "pickles" (ktore sloiki stoja).

const B := preload("res://scripts/village/builder.gd")
const West := preload("res://scripts/village/places_west.gd")

const HANGOVER_CURE := 45.0

var jars: Array[bool] = []

var _nodes: Array[Node3D] = []
var _models: Array[Node3D] = []
## Gracz -> ile mial rzeczy w poprzednim kroku. Tylko u gospodarza.
var _had := {}


func _setup() -> void:
	id = &"gardener"
	area = West.ALLOTMENTS
	var middle := area.get_center().x
	for z: float in [-15.0, -24.0, -33.0, -39.0, -28.0]:
		route.append(Vector3(middle, 0, z))
	gate = Vector3(middle, 0.05, area.end.y + 5.0)


func _ready() -> void:
	super()
	var rake := B.group(_npc, "Rake", Vector3(0.42, 0, 0.12))
	B.box(rake, Vector3(0.04, 1.75, 0.04), Vector3.ZERO, Color("a88a5e"), false)
	B.box(rake, Vector3(0.46, 0.05, 0.05), Vector3(0, 1.75, 0), Color("8a4b2c"), false)
	for i in 6:
		B.box(rake, Vector3(0.025, 0.14, 0.025), Vector3(-0.2 + i * 0.08, 1.78, 0), Color("8d959a"), false)
	for node: Node3D in life.in_village("pickle_spot"):
		var jar := B.group(self, "Jar", Vector3.ZERO)
		B.cylinder(jar, 0.12, 0.26, Vector3.ZERO, Color("8fa65a"), false)
		B.cylinder(jar, 0.125, 0.05, Vector3.UP * 0.26, Color("b3282d"), false)
		jar.global_position = node.global_position
		_nodes.append(node)
		_models.append(jar)
		jars.append(true)


func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in jars.size():
		if jars[i]:
			found.append({ "type": "pickle", "index": i, "point": _nodes[i].global_position + Vector3.UP * 0.18, "reach": Life.REACH, "size": 0.35 })
	return found


func hint_for(_target: Dictionary) -> String:
	return tr("Zwiń słoik ogórków")


func use_target(target: Dictionary) -> void:
	life.request({ "a": "pickle", "i": target.index })


func handle(_peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"pickle":
			var i := int(message.get("i", -1))
			if i >= 0 and i < jars.size() and jars[i] and zul.can_act() and life.near(player, _nodes[i]):
				zul.add_product(&"pickles")
				var left := jars.duplicate()
				left[i] = false
				life.broadcast({ "a": "pickles", "s": left })
			return true
		"consume":
			# Tylko podglada: samo jedzenie obsluguje Life.
			if StringName(message.get("p", "")) == &"pickles" and zul.can_act() and zul.products.get(&"pickles", 0) > 0:
				zul.hangover = maxf(zul.hangover - HANGOVER_CURE, 0.0)
	return false


## Podejrzany jest ten, komu na terenie dzialek wlasnie przybylo rzeczy.
func _is_suspect(player: Player, zul: ZulState) -> bool:
	var has: int = zul.empties_count() + zul.scrap_weight() + int(zul.products.get(&"pickles", 0))
	var more: bool = has > int(_had.get(player.peer_id, has))
	_had[player.peer_id] = has
	return more and contains(player.global_position)


func _punish(_peer: int, zul: ZulState) -> void:
	zul.take_products({ &"pickles": int(zul.products.get(&"pickles", 0)) })
	zul.remove_empties(ceili(zul.empties_count() / 2.0))


func sync_messages() -> Array[Dictionary]:
	return [{ "a": "pickles", "s": jars.duplicate() }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"pickles":
			for i in mini(jars.size(), message.s.size()):
				jars[i] = bool(message.s[i])
				_models[i].visible = jars[i]
		"night":
			for i in jars.size():
				jars[i] = true
				_models[i].visible = true
