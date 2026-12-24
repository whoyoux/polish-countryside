extends RefCounted
## Podworka: kazdy dom ma za soba i obok siebie cos innego, wiec po wsi latwiej sie orientowac i jest gdzie sie schowac.
## Przyczepa do Ursusa (tractor.gd) i sznury z praniem (village.gd) stoja osobno.

const B := preload("res://scripts/village/builder.gd")

## Bryly kolizji kazdej rzeczy: wymiar i srodek podstawy. Altanka ma otwarty przod (+Z), a na grzadke da sie wskoczyc.
const SOLIDS := {
	"well": [[Vector3(1.3, 0.9, 1.3), Vector3.ZERO], [Vector3(1.5, 0.8, 1.2), Vector3(0, 1.7, 0)]],
	"woodshed": [[Vector3(2.8, 1.95, 1.3), Vector3.ZERO]],
	"outhouse": [[Vector3(1.2, 2.2, 1.25), Vector3.ZERO]],
	"shed": [[Vector3(3.05, 2.5, 2.35), Vector3.ZERO]],
	"veg_bed": [[Vector3(2.55, 0.25, 1.35), Vector3.ZERO]],
	"gazebo": [
		[Vector3(0.45, 0.95, 2.8), Vector3(-1.15, 0, 0)], [Vector3(0.45, 0.95, 2.8), Vector3(1.15, 0, 0)],
		[Vector3(2.8, 0.95, 0.45), Vector3(0, 0, -1.15)], [Vector3(0.8, 0.75, 0.8), Vector3.ZERO],
		[Vector3(3.2, 0.9, 3.2), Vector3(0, 2.15, 0)],
	],
	"gnome": [[Vector3(0.26, 0.6, 0.26), Vector3.ZERO]],
	"sedan": [[Vector3(1.6, 0.9, 3.85), Vector3.ZERO], [Vector3(1.3, 0.5, 1.6), Vector3(0, 0.88, -0.2)]],
	"bicycle": [[Vector3(0.35, 1.0, 1.5), Vector3.ZERO]],
	"trailer": [[Vector3(1.9, 1.25, 3.0), Vector3.ZERO]],
}

## Do kazdego domu z Village.HOUSES, po kolei: co, gdzie wzgledem domu (przod to +Z), obrot i ewentualnie kolor lakieru.
const YARDS: Array[Array] = [
	[["well", Vector3(5.4, 0, -7.4), 15.0], ["veg_bed", Vector3(-5.4, 0, -7.6), 4.0], ["gnome", Vector3(3.2, 0, 6.6), 10.0]],
	[["sedan", Vector3(-6.4, 0, 2.6), 3.0, Color("d8b23c")], ["shed", Vector3(-5.6, 0, -8.0), 6.0], ["bicycle", Vector3(4.9, 0, 2.4), 6.0]],
	[["gazebo", Vector3(-5.4, 0, -7.6), 20.0], ["veg_bed", Vector3(4.6, 0, -7.4), -5.0], ["gnome", Vector3(-3.0, 0, 6.8), -15.0]],
	[["woodshed", Vector3(5.2, 0, -7.4), -6.0], ["outhouse", Vector3(-5.2, 0, -8.2), 25.0], ["well", Vector3(-6.4, 0, 1.6), 0.0]],
	[["sedan", Vector3(-6.4, 0, 2.4), -4.0, Color("2f5fa8")], ["bicycle", Vector3(4.9, 0, 2.2), 175.0], ["gnome", Vector3(-2.6, 0, 6.6), 0.0], ["gnome", Vector3(-3.1, 0, 6.3), 40.0]],
	[["trailer", Vector3(6.6, 0, 2.6), 4.0], ["outhouse", Vector3(-5.2, 0, -7.8), -20.0], ["veg_bed", Vector3(4.8, 0, -7.4), 0.0]],
	[["gazebo", Vector3(-5.2, 0, -7.6), 15.0], ["well", Vector3(5.6, 0, -7.0), 30.0], ["bicycle", Vector3(-4.9, 0, 2.0), -5.0]],
	[["woodshed", Vector3(-5.0, 0, -7.4), 8.0], ["veg_bed", Vector3(5.0, 0, -7.4), 6.0], ["gnome", Vector3(3.4, 0, 6.6), -20.0]],
	[["shed", Vector3(-5.6, 0, -7.6), 12.0], ["bicycle", Vector3(-4.9, 0, 1.8), 178.0], ["gnome", Vector3(-2.8, 0, 6.7), 15.0]],
	[["sedan", Vector3(-6.4, 0, 2.4), 176.0, Color("8c3f2c")], ["well", Vector3(5.4, 0, -7.4), 0.0], ["outhouse", Vector3(-5.2, 0, -7.8), 18.0]],
	[["veg_bed", Vector3(-5.2, 0, -7.0), 0.0], ["woodshed", Vector3(4.8, 0, -7.2), -4.0], ["gnome", Vector3(3.0, 0, 6.6), 5.0]],
	[["outhouse", Vector3(-5.6, 0, -7.4), 15.0], ["bicycle", Vector3(4.9, 0, 1.6), 0.0], ["gnome", Vector3(-3.2, 0, 6.6), -10.0]],
]


static func build(village: Node3D) -> void:
	for i in YARDS.size():
		var yard := B.group(village.get_node("House%d" % (i + 1)), "Yard", Vector3.ZERO)
		for item: Array in YARDS[i]:
			var thing := B.model(yard, "props/%s" % item[0], item[1], item[2])
			if item.size() > 3:
				B.tint(thing, "Paint", item[3])
			for part: Array in SOLIDS[item[0]]:
				B.solid(thing, part[0], part[1])
