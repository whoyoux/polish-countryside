class_name CartShop
extends LifeModule
## Ulepszenia wozka na stojaku w skupie zlomu, dla tego, kto ma juz wozek. Skutki sa w ZulState i Theft:
## - smar: kolko nie piszczy, a ladunek mniej spowalnia,
## - klodka: Mietek wozka nie ruszy, a gracze tylko nieprzytomnemu,
## - wiekszy kosz: miesci sie polowa wiecej.
## Ulepszenie jedzie z wozkiem, takze skradzionym. Prosba: "cart_gear" (ktore "k").

const B := preload("res://scripts/village/builder.gd")

const GEAR := {
	&"grease": { "price": 1500, "name": "smar do kółek", "at": -0.55 },
	&"lock": { "price": 2000, "name": "kłódkę", "at": 0.0 },
	&"basket": { "price": 2500, "name": "większy kosz", "at": 0.55 },
}
const HEIGHT := 0.95

var _stand: Node3D


func _ready() -> void:
	var shop: Node3D = life.in_village("cart_shop")[0]
	_stand = Node3D.new()
	add_child(_stand)
	_stand.global_transform = shop.global_transform * Transform3D(Basis.IDENTITY, Vector3(1.75, 0, 0))
	B.model(_stand, "props/tuning_stand", Vector3.ZERO)
	B.sign_text(_stand, "TUNING WÓZKÓW", Vector3(0, 0.57, 0.29), 0.17, Color("ece7da"))

func point_of(gear: StringName) -> Vector3:
	return _stand.global_transform * Vector3(GEAR[gear]["at"], HEIGHT, 0)


func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var zul := life.local_zul()
	if zul.cart:
		for gear: StringName in GEAR:
			if not zul.cart_gear.has(gear):
				found.append({ "type": "cart_gear", "gear": gear, "point": point_of(gear), "reach": Life.TALK_REACH, "size": 0.3 })
	return found


func hint_for(target: Dictionary) -> String:
	return tr("Kup %s (%s)") % [tr(GEAR[target.gear]["name"]), Catalog.format_money(GEAR[target.gear]["price"])]


func use_target(target: Dictionary) -> void:
	life.request({ "a": "cart_gear", "k": target.gear })


func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) != "cart_gear":
		return false
	var gear := StringName(message.get("k", ""))
	if not GEAR.has(gear) or not zul.cart or zul.cart_gear.has(gear) or not zul.can_act() or not life.near(player, _stand):
		return true
	if zul.money < int(GEAR[gear]["price"]):
		life.tell(peer, { "a": "note", "t": "Za mało grosza. Tuning to drogie hobby." })
		return true
	zul.cart_gear[gear] = true
	zul.add_money(-int(GEAR[gear]["price"]))
	life.tell(peer, { "a": "note", "t": "Wózek po tuningu! Sąsiedzi pękną z zazdrości." })
	return true
