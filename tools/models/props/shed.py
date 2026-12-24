"""Szopa na wszystko, co się jeszcze przyda. Drzwi są od +Z i nie domykają się od lat."""


def build(m):
    with m.shade(0, 2.2):
        for i in range(10):
            color = ("wood_grey", "wood", "wood_grey", "wood_dark", "wood")[i % 5]
            x = -1.35 + i * 0.3
            for z in (-1.1, 1.1):
                if z < 0 or not 3 <= i <= 6:
                    m.box((0.29, 2.0, 0.05), (x, 0, z), color, bevel=0)
        for i in range(8):
            color = ("wood", "wood_grey", "wood_dark", "wood_grey")[i % 4]
            for side in (-1, 1):
                m.box((0.05, 2.0, 0.27), (side * 1.48, 0, -0.96 + i * 0.275), color, bevel=0)
    m.box((1.2, 1.95, 0.02), (0, 0, 0.95), "black", bevel=0)
    with m.at((-0.6, 0, 1.12), (0, -18, 0)):
        for i in range(4):
            m.box((0.29, 1.85, 0.05), (0.15 + i * 0.3, 0.06, 0), "green" if i != 1 else "teal", bevel=0.008)
        m.box((1.15, 0.1, 0.03), (0.6, 0.35, 0.04), "wood_dark", bevel=0)
        m.box((1.15, 0.1, 0.03), (0.6, 1.5, 0.04), "wood_dark", bevel=0)
    m.box((1.4, 0.12, 0.08), (0, 1.94, 1.13), "wood_dark", bevel=0)
    for z in (-1.1, 1.1):
        m.prism([(-1.5, 0), (1.5, 0), (0, 0.6)], 0.05, (0, 2.0, z), "wood")
    for side in (-1, 1):
        with m.at((0, 2.64, 0), (0, 0, side * -21.8)):
            m.box((1.85, 0.06, 2.6), (side * 0.9, -0.03, 0), "roof_grey" if side < 0 else "rust", bevel=0)
    # Opona i grabie oparte o ścianę, na oko od zawsze.
    m.lathe([(0.2, 0), (0.33, 0.02), (0.33, 0.16), (0.2, 0.18)], (1.02, 0.33, 1.16), "black", sides=10, turn=(80, 0, 0), caps=False)
    m.rod((1.75, 0, 0.5), (1.53, 1.75, 0.3), 0.02, "wood_light", sides=4)
    m.box((0.05, 0.05, 0.42), (1.53, 1.75, 0.3), "metal_dark", bevel=0)
