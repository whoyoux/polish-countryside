"""Stół na dożynki: biały obrus, dwie ławy i jedzenie. Dłuższym bokiem leży wzdłuż X."""


def build(m):
    long = 2.9
    for x in (-1.1, 1.1):
        for side in (-1, 1):
            m.rod((x, 0, side * 0.36), (x, 0.72, -side * 0.12), 0.035, "wood", sides=4, caps=False)
        m.box((0.08, 0.05, 0.6), (x, 0.7, 0), "wood", bevel=0)
    m.box((long, 0.05, 0.82), (0, 0.74, 0), "wood_light", bevel=0)
    # Obrus zwisa z boków i ma czerwony haft.
    m.box((long + 0.06, 0.015, 0.88), (0, 0.79, 0), "white", bevel=0)
    for side in (-1, 1):
        m.box((long + 0.06, 0.24, 0.012), (0, 0.555, side * 0.44), "white", bevel=0)
        m.box((long + 0.06, 0.035, 0.016), (0, 0.585, side * 0.44), "red", bevel=0)
    # Ławy.
    for side in (-1, 1):
        m.box((long - 0.2, 0.05, 0.26), (0, 0.42, side * 0.86), "wood", bevel=0)
        for x in (-1.05, 1.05):
            m.box((0.07, 0.42, 0.22), (x, 0, side * 0.86), "wood_dark", bevel=0)
    top = 0.805
    # Bochen, pajdy na desce, kiełbasa, ogórki, dzban i miska jabłek.
    m.ball((0.42, 0.24, 0.32), (-1.05, top - 0.02, 0), "bread", sides=8, rings=5, square=0.2)
    for x in (-0.09, 0, 0.09):
        m.box((0.02, 0.012, 0.22), (-1.05 + x, top + 0.2, 0), "cream", bevel=0, turn=(0, 20, 0))
    m.box((0.5, 0.025, 0.3), (-0.45, top, 0.12), "wood_light", bevel=0)
    for i in range(3):
        m.box((0.13, 0.03, 0.2), (-0.6 + i * 0.15, top + 0.025, 0.12), "bread", bevel=0, turn=(0, 8 * i, 0))
        m.box((0.11, 0.014, 0.17), (-0.6 + i * 0.15, top + 0.055, 0.12), "white", bevel=0, turn=(0, 8 * i, 0))
    m.tube([(-0.05, top + 0.035, -0.12), (0.1, top + 0.035, -0.22), (0.28, top + 0.035, -0.18), (0.3, top + 0.035, -0.03), (0.16, top + 0.035, 0.03)], 0.034, "wine", sides=5)
    m.cylinder(0.085, 0.2, (0.5, top, 0.18), "bottle_clear", sides=8, bevel=0)
    for x, z in ((0.47, 0.17), (0.53, 0.2)):
        m.ball((0.06, 0.13, 0.06), (x, top + 0.1, z), "leaves", sides=4, rings=3)
    m.lathe([(0.07, 0), (0.115, 0.08), (0.1, 0.18), (0.06, 0.24), (0.075, 0.29)], (0.82, top, -0.1), "rust", sides=8)
    m.tube([(0.9, top + 0.25, -0.1), (0.99, top + 0.2, -0.1), (0.92, top + 0.08, -0.1)], 0.014, "rust", sides=3)
    m.lathe([(0.08, 0), (0.18, 0.09), (0.165, 0.09)], (1.16, top, 0.1), "white", sides=8)
    for x, y, z, color in ((1.1, 0.06, 0.08, "red_bright"), (1.22, 0.06, 0.06, "lime"), (1.16, 0.06, 0.18, "red_bright"), (1.16, 0.13, 0.1, "red_bright")):
        m.ball((0.11, 0.1, 0.11), (x, top + y, z), color, sides=5, rings=3)
