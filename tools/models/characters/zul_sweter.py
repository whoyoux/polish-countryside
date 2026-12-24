"""Gracz 3, sweter: norweski wzór po wujku, okulary na plaster, czapka z daszkiem i sandały na skarpetach."""

import people


def build(m):
    people.body(m, top="red_bright", legs="denim_dark", shoes="wood", footwear="sandals")
    _pattern(m)
    people.head(m, brows="hair_red", mood=-10, nose=(0.15, 0.15, 0.26), lift=(-0.01, -0.01))
    people.hair(m, "hair_red", hat=True)
    # Osobna część, bo gra zdejmuje ją, gdy gracz ma na głowie coś innego (Wardrobe).
    m.part = "Hat"
    people.cap(m, "blue_bright", front="yellow_bright")
    m.part = "Body"
    m.part = "Glasses"
    people.glasses(m, "black", radius=0.13)
    m.bone("head")
    m.box((0.075, 0.075, 0.05), (0, 1.62, 0.462), "white", bevel=0.01)
    m.part = "Body"
    _goatee(m)


def _pattern(m):
    m.chain("y", people.HEM + people.SPINE[1:])
    m.loft([people.torso("slim", y, out) for y, out in ((0.355, 0.0), (0.36, 0.045), (0.42, 0.045), (0.44, 0.02))], (0, 0, 0), "white", sides=14, square=people.SQUARE)
    # Dół swetra jest luźny, żeby uda nie wychodziły przez niego bokami.
    m.loft([people.torso("slim", y, out) for y, out in ((0.43, 0.035), (0.55, 0.03), (0.66, 0.018), (0.68, 0.0))], (0, 0, 0), "red_bright", sides=14, square=people.SQUARE)
    m.loft([people.torso("slim", y, out) for y, out in ((0.72, 0.0), (0.725, 0.014), (0.955, 0.014), (0.96, 0.0))], (0, 0, 0), "white", sides=14, square=people.SQUARE)
    ring = people.on_torso("slim", 0.02)
    m.tube([people.spot(ring, 0.785 if i % 2 else 0.89, i * 18)[0] for i in range(20)], 0.024, "blue", sides=4, closed=True)
    m.loft([people.torso("slim", y, out) for y, out in ((1.13, 0.01), (1.15, 0.05), (1.22, 0.06), (1.27, 0.03))], (0, 0, 0), "red_bright", sides=12, square=people.SQUARE)
    for side, name in ((1, "l"), (-1, "r")):
        m.bone(f"lowerarm.{name}")
        m.cylinder(0.147, 0.07, (side * 0.53, 1.107, 0), "white", sides=10, bevel=0, turn=(0, 0, -90 * side))


def _goatee(m):
    m.bone("head")
    m.tube([(-0.07, 1.335, 0.355), (0, 1.325, 0.365), (0.07, 1.345, 0.352)], [0.012, 0.022, 0.012], "skin_red", sides=6)
    m.lathe([(0.0, 0), (0.08, 0.09), (0.115, 0.19), (0.07, 0.27)], (0, 1.06, 0.29), "hair_red", sides=8, turn=(4, 0, 0))
    for side in (1, -1):
        m.ball((0.17, 0.065, 0.08), (side * 0.07, 1.372, 0.385), "hair_red", sides=7, rings=4, turn=(0, 12 * side, -10 * side))
