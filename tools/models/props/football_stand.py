"""Trybuna LZS: trzy rzędy desek na 20 m. Kolizje robi places_east.gd: rzędy po 0.35, 0.7 i 1.05 m w Z = 0, 0.8 i 1.6."""


def build(m):
    colors = ("wood", "wood_light", "wood_grey")
    for row in range(3):
        top, z = 0.35 + row * 0.35, row * 0.8
        for i in range(4):
            x = -7.5 + i * 5.0
            for k in range(2):
                # Jednej deski brakuje, bo poszła na taczkę.
                if (row, i, k) == (1, 3, 1):
                    continue
                m.box((4.94, 0.06, 0.34), (x, top - 0.06, z - 0.19 + k * 0.38), colors[(i * 2 + row + k) % 3], bevel=0)
            m.box((4.96, top - 0.08, 0.05), (x, 0, z - 0.34), "wood_dark", bevel=0)
        for i in range(5):
            m.box((0.14, top - 0.06, 0.7), (-9.9 + i * 4.95, 0, z), "wood_dark", bevel=0)
    for x in (-9.95, 9.95):
        m.box((0.05, 0.98, 0.7), (x, 0, 1.6), "wood", bevel=0)
        m.box((0.05, 0.63, 0.75), (x, 0, 0.82), "wood", bevel=0)
    # Barierka z tyłu, transparent klubowy i termos kibica.
    for i in range(6):
        m.rod((-9.8 + i * 3.92, 0, 2.05), (-9.8 + i * 3.92, 1.95, 2.05), 0.035, "metal", sides=3)
    m.rod((-9.8, 1.93, 2.05), (9.8, 1.93, 2.05), 0.03, "metal", sides=4)
    for x, wide, colors in ((-5.0, 3.4, ("can_red", "white")), (4.2, 2.6, ("can_green", "white"))):
        for i, color in enumerate(colors):
            m.box((wide, 0.34, 0.02), (x, 1.2 + i * 0.34, 2.0), color, bevel=0)
    m.cylinder(0.05, 0.26, (6.4, 1.05, 1.5), "can_red", sides=5, bevel=0)
    m.box((0.5, 0.05, 0.36), (-3.0, 0.7, 0.8), "red", bevel=0, turn=(0, 12, 0))
