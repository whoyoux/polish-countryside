"""Ksiądz Marian: sutanna, koloratka, biret z pomponem, a z kieszeni wystaje wino mszalne. Policzone."""

import people

BUILD = "stout"
# Długi dół ledwo idzie za nogami, bo inaczej podnosiłby się przy każdym kroku. Nogi mieszczą się pod szerokim dzwonem.
FOLLOW = [(-0.9, "upperleg.*"), (0.52, "hips")]


def build(m):
    people.body(m, top="black", legs="black", shoes="wood_dark", build=BUILD)
    cassock = people.skirt(m, "black", build=BUILD, bottom=0.09, flare=0.15, follow=FOLLOW, split=0.6)
    for height in (0.24, 0.36, 0.48):
        people.stud(m, cassock, height, 0, (0.06, 0.06, 0.03), "purple")
    m.chain("y", people.SPINE)
    for height in (0.84, 0.94, 1.04):
        people.stud(m, people.on_torso(BUILD, 0.004), height, 0, (0.06, 0.06, 0.03), "purple")
    m.shell([people.torso(BUILD, height, 0.03) for height in (1.1, 1.13, 1.25)], (0, 0, 0), "white", arc=(-19, 19), sides=4, square=people.SQUARE)
    _sash(m, cassock)
    people.head(m, brows="hair_grey", mood=-8, nose=(0.2, 0.17, 0.18), nose_color="skin_red", lift=(0.02, 0.02))
    people.smile(m, "skin_red", width=0.22)
    people.hair(m, "hair_grey", hat=True)
    people.biretta(m, "black", pompom="purple")
    _cross(m)
    _wine(m)


def _sash(m, cassock):
    people.belt(m, "purple", build=BUILD, height=0.72, width=0.12, out=0.04)
    m.chain("y", FOLLOW)
    ring, square = cassock
    for start, end, bottom, out in ((20, 34, 0.26, 0.03), (30, 43, 0.33, 0.045)):
        rings = [(height, wide + out, deep + out, shift) for height, wide, deep, shift in map(ring, (bottom, 0.44, 0.56, 0.68))]
        m.shell(rings, (0, 0, 0), "purple", arc=(start, end), sides=3, square=square)


def _cross(m):
    m.chain("y", people.SPINE)
    surface = people.on_torso(BUILD, 0.03)
    for side in (1, -1):
        m.tube([people.spot(surface, height, side * angle)[0] for height, angle in ((0.93, 4), (1.04, 17), (1.14, 30), (1.24, 50))], 0.014, "gold", sides=5)
    x, y, z = people.spot(surface, 0.84, 0)[0]
    m.box((0.05, 0.22, 0.04), (0, y - 0.06, z + 0.02), "gold", bevel=0.01)
    m.box((0.15, 0.05, 0.04), (0, y + 0.05, z + 0.022), "gold", bevel=0.01)


def _wine(m):
    m.bone("hips")
    m.shell([people.torso(BUILD, height, 0.075) for height in (0.42, 0.58)], (0, 0, 0), "black", arc=(-66, -38), sides=4, square=people.SQUARE)
    x, _, z = people.spot(people.on_torso(BUILD, 0.04), 0.6, -52)[0]
    m.lathe([(0.075, 0), (0.075, 0.2), (0.03, 0.29), (0.028, 0.37), (0.036, 0.375), (0.036, 0.4)], (x, 0.48, z), "bottle_green", sides=8, turn=(6, 0, 6))
    m.cylinder(0.026, 0.05, (x - 0.042, 0.875, z + 0.04), "bread", sides=6, bevel=0, turn=(6, 0, 6))
