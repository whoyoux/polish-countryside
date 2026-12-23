"""Sołtys Bogdan, trzecia kadencja: marynarka na brzuchu, zaczeska, sumiasty wąs, plakat w kieszeni i nowe buty."""

import people

BUILD = "stout"


def build(m):
    people.body(m, top="white", legs="trousers", shoes="orange", build=BUILD, sleeves="khaki")
    people.tie(m, "red", build=BUILD)
    people.jacket(m, "khaki", build=BUILD, lapels="khaki", buttons="wood_dark", open_to=0.8)
    people.head(m, brows="hair_brown", mood=8, nose=(0.2, 0.17, 0.19), lift=(0.02, 0.02))
    people.comb_over(m, "hair_brown")
    people.big_mustache(m, "hair_brown")
    _rosette(m)
    _poster(m)


def _rosette(m):
    """Kotylion z dożynek."""
    m.bone("chest")
    surface = people.on_torso(BUILD, 0.075)
    (x, y, z), turn = people.spot(surface, 0.99, 42)
    for side in (1, -1):
        m.box((0.05, 0.16, 0.02), (x + side * 0.03, y - 0.17, z + 0.01), "red" if side > 0 else "white", bevel=0, turn=(0, turn[1], 12 * side))
    people.stud(m, surface, 0.99, 42, (0.17, 0.17, 0.05), "red", sides=10)
    people.stud(m, people.on_torso(BUILD, 0.095), 0.99, 42, (0.1, 0.1, 0.05), "yellow")


def _poster(m):
    m.bone("hips")
    surface = people.on_torso(BUILD, 0.05)
    m.shell([people.torso(BUILD, y, 0.06) for y in (0.44, 0.6)], (0, 0, 0), "khaki", arc=(-68, -38), sides=4, square=people.SQUARE)
    x, _, z = people.spot(surface, 0.6, -53)[0]
    m.rod((x, 0.52, z), (x - 0.05, 0.86, z + 0.06), 0.05, "white", sides=8)
    m.rod((x - 0.022, 0.67, z + 0.027), (x - 0.029, 0.72, z + 0.035), 0.055, "red", sides=8)
