"""Stoisko z poczęstunkiem na dożynkach: buda z desek z markizą, garnek smalcu, chleb i snopy po bokach.
Deska na napis jest na wysokości 2.55, z = 0.72."""

import parts


def build(m):
    for x in (-1.25, 1.25):
        for z in (-0.6, 0.5):
            m.box((0.1, 2.5, 0.1), (x, 0, z), "wood", bevel=0)
    # Lada z desek i ścianka z tyłu.
    parts.planks(m, 2.4, 0.95, 0.08, (0, 0, 0.5), ("wood_light", "wood"), 7)
    m.box((2.7, 0.07, 0.62), (0, 0.95, 0.42), "wood_light", bevel=0)
    m.box((2.4, 1.0, 0.05), (0, 0, -0.6), "wood_light", bevel=0)
    m.box((2.9, 0.06, 1.35), (0, 2.5, -0.05), "wood_dark", bevel=0)
    parts.awning(m, (0, 2.5, 0.6), 2.9, 0.32, 0.62, stripes=5, arms=False)
    m.box((2.1, 0.42, 0.06), (0, 2.56, 0.66), "yellow_bright", bevel=0)
    top = 1.02
    # Kamionka ze smalcem, bochny i pajdy na desce.
    m.lathe([(0.17, 0), (0.2, 0.1), (0.19, 0.27)], (-0.75, top, 0.4), "rust", sides=8)
    m.cylinder(0.17, 0.02, (-0.75, top + 0.265, 0.4), "white", sides=8, bevel=0)
    m.rod((-0.72, top + 0.2, 0.42), (-0.55, top + 0.52, 0.5), 0.018, "wood_light", sides=5)
    for x, turn in ((-0.22, 20), (0.12, -14)):
        m.ball((0.36, 0.22, 0.27), (x, top - 0.02, 0.32), "bread", sides=7, rings=4, turn=(0, turn, 0), square=0.2)
    m.box((0.62, 0.025, 0.3), (0.72, top, 0.45), "wood", bevel=0)
    for i in range(3):
        m.box((0.12, 0.03, 0.2), (0.5 + i * 0.145, top + 0.025, 0.45), "bread", bevel=0)
        m.box((0.1, 0.014, 0.17), (0.5 + i * 0.145, top + 0.055, 0.45), "white", bevel=0)
    # Snopy.
    for side in (-1, 1):
        x = side * 1.52
        m.lathe([(0.2, 0), (0.09, 0.5), (0.24, 1.05), (0.16, 1.15)], (x, 0, 0.52), "straw", sides=8, turn=(0, 0, -5 * side))
        m.cylinder(0.115, 0.07, (x + 0.04 * side, 0.47, 0.52), "red", sides=8, bevel=0)
