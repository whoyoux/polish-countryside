"""Wychodek z serduszkiem. Zasięg najlepszy w całej wsi. Drzwi są od +Z."""


def build(m):
    m.box((1.2, 0.12, 1.2), (0, 0, 0), "concrete", bevel=0)
    for i in range(5):
        color = ("wood", "wood_light", "wood", "wood_grey", "wood_light")[i]
        for side in (-1, 1):
            m.box((0.05, 1.95, 0.22), (side * 0.53, 0.12, -0.44 + i * 0.22), color, bevel=0)
        m.box((0.22, 1.8, 0.05), (-0.44 + i * 0.22, 0.12, -0.55), color, bevel=0)
    m.box((1.1, 2.05, 0.04), (0, 0.12, 0.5), "wood_dark", bevel=0)
    # Drzwi z desek i serce.
    for i in range(4):
        m.box((0.2, 1.75, 0.05), (-0.3 + i * 0.2, 0.18, 0.55), "mint" if i != 2 else "teal", bevel=0.008)
    for y in (0.4, 1.55):
        m.box((0.8, 0.09, 0.03), (0, y, 0.585), "wood", bevel=0)
    m.flat([(0, -0.12), (0.12, 0.03), (0.1, 0.1), (0.04, 0.11), (0, 0.06), (-0.04, 0.11), (-0.1, 0.1), (-0.12, 0.03)], (0, 1.38, 0.59), "black")
    m.box((0.04, 0.16, 0.06), (0.33, 0.95, 0.6), "metal_dark", bevel=0)
    m.box((1.5, 0.06, 1.6), (0, 2.1, 0.02), "roof_grey", bevel=0.01, turn=(8, 0, 0))
    m.rod((-0.4, 1.9, -0.65), (-0.4, 2.75, -0.65), 0.05, "metal", sides=6)
    m.cylinder(0.1, 0.08, (-0.4, 2.75, -0.65), "metal_dark", top=0.02, sides=6, bevel=0)
