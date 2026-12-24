"""Wiata przystankowa z czasów, gdy każda gmina malowała własną. Napisy kładzie gra: nazwa ma środek w (0, 2.52, 1.02),
a na tylnej ścianie od środka (z = -0.84) jest miejsce na plakat."""

import parts


def build(m):
    m.box((4.5, 0.05, 2.4), (0, 0, 0), "concrete", bevel=0)
    back(m)
    for side in (-1, 1):
        wall(m, side)
    roof(m)
    lamp(m)
    litter(m)


def back(m):
    with m.shade(0, 2.4):
        m.box((4.0, 0.75, 0.12), (0, 0, -0.9), "teal", bevel=0)
        m.box((4.0, 1.65, 0.12), (0, 0.75, -0.9), "cream", bevel=0)
    # Zygzak, który ktoś malował przez całe lato. Z tyłu już mu się nie chciało.
    for color, low in (("orange", 1.0), ("red", 0.8)):
        zigzag = [(-1.88 + i * 0.47, low + 0.3 * (i % 2)) for i in range(9)]
        for (x1, y1), (x2, y2) in zip(zigzag, zigzag[1:]):
            m.flat([(x1, y1), (x2, y2), (x2, y2 + 0.18), (x1, y1 + 0.18)], (0, 0, -0.835), color)
    # Odpadnięty tynk.
    for x, y, size in ((1.72, 0.0, 0.24), (-1.7, 1.75, 0.2)):
        m.flat([(x - size, y), (x + size, y), (x + size * 0.8, y + size * 0.9), (x + 0.02, y + size * 1.3), (x - size * 0.7, y + size * 0.8)], (0, 0, -0.832), "brick")
    with m.at((0, 0, -0.96), (0, 180, 0)):
        for x, y, size in ((-1.2, 0.1, 0.5), (1.1, 1.3, 0.4)):
            m.flat([(x - size, y), (x + size * 0.6, y - 0.05), (x + size, y + size * 0.5), (x, y + size), (x - size * 0.8, y + size * 0.7)], (0, 0, 0.004), "wall_grey")


def wall(m, side):
    """Boczna ściana z okienkiem. Szyba przetrwała tylko z jednej strony."""
    with m.at((side * 1.94, 0, -0.1), (0, 90, 0)):
        parts.wall(m, 1.6, 2.4, 0.12, (0, 0, 0), ((0.75, "teal"), (2.4, "cream")), ((0, 1.1, 0.9, 0.8),))
        parts.frame(m, 0.9, 0.8, (0, 1.1, 0), "metal", thick=0.05, depth=0.15, bevel=0)
        m.box((0.04, 0.8, 0.05), (0, 1.1, 0), "metal", bevel=0)
        for face in (-1, 1):
            m.box((1.6, 0.12, 0.01), (0, 0.72, face * 0.063), "orange", bevel=0)
        if side > 0:
            m.part = "Glass"
            m.box((0.86, 0.76, 0.02), (0, 1.12, 0), "blue_light", bevel=0)
            m.part = "Body"
        else:
            m.prism([(-0.4, 0), (-0.4, 0.3), (-0.3, 0.12), (-0.16, 0.2), (-0.03, 0)], 0.015, (0, 1.15, 0), "sky")


def roof(m):
    m.box((4.5, 0.14, 2.3), (0, 2.4, -0.05), "concrete", bevel=0.02)
    m.box((4.5, 0.06, 2.3), (0, 2.54, -0.05), "roof_grey", bevel=0, top=(0.98, 0.96))
    # Tablica z nazwą.
    m.box((3.5, 0.44, 0.06), (0, 2.3, 1.13), "blue", bevel=0.01)
    m.ring((3.44, 0.38), 0.03, 0.01, (0, 2.33, 1.163), "white")
    # Mech i gniazdo z liści, bo nikt tam nie zagląda.
    for x, z, size in ((-1.5, -0.6, 0.6), (-0.9, -0.85, 0.4), (1.6, 0.3, 0.5)):
        m.ball((size, 0.1, size * 0.7), (x, 2.56, z), "grass", sides=6, rings=3, wobble=0.15)


def lamp(m):
    m.box((0.9, 0.07, 0.16), (0, 2.33, 0.1), "metal", bevel=0)
    m.part = "LightTube"
    m.box((0.8, 0.05, 0.08), (0, 2.285, 0.1), "light_cold", bevel=0)
    m.part = "Body"


def litter(m):
    """Kosz na słupku i to, co do niego nie trafiło."""
    m.rod((1.55, 0.05, 0.6), (1.55, 0.85, 0.6), 0.025, "metal", sides=5)
    m.lathe([(0.13, 0), (0.17, 0.42), (0.15, 0.42), (0.13, 0.3), (0, 0.3)], (1.55, 0.35, 0.8), "orange", sides=8, caps=False)
    m.ball((0.16, 0.1, 0.13), (1.52, 0.66, 0.8), "white", sides=5, rings=3, wobble=0.2)
    for x, z, color in ((0.6, 0.5, "white"), (-1.3, 0.2, "can_yellow"), (-1.0, 0.75, "white")):
        m.box((0.09, 0.012, 0.03), (x, 0.05, z), color, bevel=0, turn=(0, x * 80, 0))
