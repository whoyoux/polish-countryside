"""Altanka z ławkami. Miała być na grilla, jest na sprawy, o których się nie mówi. Wejście od +Z."""


def build(m):
    m.box((2.8, 0.1, 2.8), (0, 0, 0), "concrete", bevel=0)
    for x in (-1.25, 1.25):
        for z in (-1.25, 1.25):
            m.box((0.12, 2.1, 0.12), (x, 0.1, z), "wood_light", bevel=0.01)
    for z in (-1.25, 1.25):
        m.box((2.7, 0.12, 0.12), (0, 2.1, z), "wood", bevel=0)
        m.box((0.12, 0.12, 2.7), (z, 2.1, 0), "wood", bevel=0)
    m.loft([(0, 2.3, 2.3, 0), (0.95, 0.12, 0.12, 0)], (0, 2.2, 0), "roof_red", sides=4, turn=(0, 45, 0))
    m.ball((0.2, 0.2, 0.2), (0, 3.1, 0), "gold", sides=6, rings=4)
    # Barierki z krzyżakiem na trzech bokach i ławki pod nimi.
    for turn in (90, 180, 270):
        with m.at((0, 0, 0), (0, turn, 0)):
            m.box((2.4, 0.07, 0.07), (0, 0.9, 1.25), "wood", bevel=0)
            for side in (-1, 1):
                m.rod((side * 1.15, 0.2, 1.25), (0, 0.9, 1.25), 0.025, "wood", sides=4)
                m.rod((0, 0.2, 1.25), (side * 1.15, 0.9, 1.25), 0.025, "wood", sides=4)
            m.box((2.0, 0.06, 0.38), (0, 0.48, 0.98), "wood_grey", bevel=0)
            for side in (-1, 1):
                m.box((0.08, 0.38, 0.3), (side * 0.8, 0.1, 0.98), "wood_dark", bevel=0)
    m.cylinder(0.42, 0.05, (0, 0.72, 0), "wood_grey", sides=10, bevel=0)
    m.cylinder(0.07, 0.62, (0, 0.1, 0), "wood_dark", sides=6, bevel=0)
