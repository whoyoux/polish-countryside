"""Remiza OSP z zewnątrz: luksfery, wieża do suszenia węży i drzwi zablokowane cegłami. Środek to firehouse_inside.
Otwory i drzwi muszą pasować do kolizji w _build_firehouse() w places_east.gd."""

import parts

WIDE, DEEP, TALL = 14, 9, 3.4
DOOR = (4.0, 0, 2.8, 2.5)
GATE = (-4.4, 0, 3.6, 2.8)
WINDOW = (0.2, 1.1, 1.8, 1.2)
OUTSIDE = [(0.5, "concrete"), (0.62, "red"), (3.4, "plaster")]
BACK = [(-4.4, 1.35, 2.0, 1.2), (0.0, 1.35, 2.0, 1.2), (4.4, 1.35, 2.0, 1.2)]


def build(m):
    walls(m)
    roof(m)
    front(m)
    gate(m)
    tower(m)


def walls(m):
    for z, turn, holes in ((DEEP / 2, 0, [DOOR, GATE, WINDOW]), (-DEEP / 2, 180, [(-x, y, w, h) for x, y, w, h in BACK])):
        with m.at((0, 0, z), (0, turn, 0)):
            parts.wall(m, WIDE + 0.2, TALL, 0.1, (0, 0, 0.05), OUTSIDE, holes)
    for side in (-1, 1):
        with m.at((side * WIDE / 2, 0, 0), (0, 90 * side, 0)):
            parts.wall(m, DEEP, TALL, 0.1, (0, 0, 0.05), OUTSIDE)
    # Luksfery z tyłu: krata z betonu i szkło, przez które nic nie widać.
    for x, y, wide, tall in BACK:
        for i in range(1, 5):
            m.box((0.04, tall, 0.12), (x - wide / 2 + i * wide / 5, y, -DEEP / 2), "concrete", bevel=0)
        for i in range(1, 3):
            m.box((wide, 0.04, 0.12), (x, y + i * tall / 3, -DEEP / 2), "concrete", bevel=0)
        m.part = "Glass"
        m.tile((wide, tall), (x, y + tall / 2, -DEEP / 2 + 0.02), "sky", turn=(90, 0, 0))
        m.tile((wide, tall), (x, y + tall / 2, -DEEP / 2 - 0.02), "sky", turn=(90, 180, 0))
        m.part = "Body"
    with m.at((WIDE / 2 + 0.1, 0, 0), (0, 90, 0)):
        parts.bare_brick(m, (2.6, 1.4, 0.0), (1.1, 0.9))
        parts.downpipe(m, -4.1, 0.0, 3.35)
        # Skrzynka na hydrant, w środku żyje pająk.
        m.box((0.7, 0.8, 0.14), (-1.2, 0.9, 0.06), "red_bright", bevel=0.01)
        m.tile((0.4, 0.4), (-1.2, 1.3, 0.135), "white", turn=(90, 0, 0))


def roof(m):
    m.box((WIDE - 0.1, 0.05, DEEP - 0.1), (0, TALL - 0.06, 0), "white", bevel=0)
    m.box((WIDE + 0.6, 0.12, DEEP + 0.6), (0, TALL, 0), "white", bevel=0)
    m.box((WIDE + 0.8, 0.2, DEEP + 0.8), (0, TALL + 0.1, 0), "roof_brown", bevel=0.02)
    m.box((WIDE + 0.3, 0.02, DEEP + 0.3), (0, TALL + 0.29, 0), "roof_grey", bevel=0)
    parts.chimney(m, (4.6, TALL + 0.28, -2.8), 0.9)
    # Szyld: środek napisu (-1.0, 4.05, half.y + 0.27).
    z = DEEP / 2 + 0.2
    m.box((6.2, 0.86, 0.1), (-1.0, 3.62, z - 0.01), "red", bevel=0.02)
    for y in (3.56, 4.44):
        m.box((6.34, 0.08, 0.16), (-1.0, y, z), "white", bevel=0)
    for x in (-3.4, 1.4):
        m.rod((x, 4.3, z - 0.06), (x, 3.68, z - 1.0), 0.03, "metal_dark", sides=4, caps=False)
    # Godło: hełm nad skrzyżowanymi toporkami.
    with m.at((2.75, 4.0, z)):
        m.lathe([(0.5, 0), (0.5, 0.08), (0.43, 0.1)], (0, 0, -0.04), "gold", sides=12, turn=(90, 0, 0))
        for side in (-1, 1):
            m.box((0.05, 0.72, 0.03), (side * 0.22, -0.3, 0.09), "wood_dark", bevel=0, turn=(0, 0, side * 38))
            m.box((0.17, 0.15, 0.04), (side * -0.16, 0.2, 0.09), "metal_light", bevel=0, turn=(0, 0, side * 38))
        m.lathe([(0.24, 0), (0.18, 0.02), (0.17, 0.12), (0.06, 0.24)], (0, -0.12, 0.1), "red_bright", sides=8)


def front(m):
    z = DEEP / 2 + 0.1
    x, _, wide, tall = DOOR
    parts.frame(m, wide + 0.16, tall + 0.08, (x, 0, DEEP / 2), "white", thick=0.09, depth=0.3, bevel=0, sill=False)
    # Podwójne drzwi otwarte na oścież i zablokowane cegłami.
    for side in (-1, 1):
        with m.at((x + side * (wide / 2 + 0.66), 0.03, z + 0.08), (0, side * -6, 0)):
            m.box((1.28, 2.4, 0.06), (0, 0, 0), "wood", bevel=0.01)
            for low, color in ((0.16, "wood_light"), (1.25, "wood_light")):
                m.box((1.0, 0.92, 0.03), (0, low, 0.035), color, bevel=0)
            m.rod((-side * 0.5, 0.95, 0.08), (-side * 0.5, 1.3, 0.08), 0.025, "metal_light", sides=5)
        m.box((0.24, 0.12, 0.14), (x + side * (wide / 2 + 1.35), 0, z + 0.2), "brick", bevel=0)
    # Daszek z falistego plastiku i tabliczka pod nim (napis kładzie gra na z = half.y + 0.12).
    with m.at((x, 3.36, z), (9, 0, 0)):
        m.box((3.6, 0.05, 1.5), (0, 0, 0.75), "can_green", bevel=0)
        for i in range(7):
            m.box((0.05, 0.04, 1.5), (-1.7 + i * 0.567, 0.05, 0.75), "lime", bevel=0)
    for side in (-1, 1):
        m.rod((x + side * 1.6, 2.75, z), (x + side * 1.6, 3.18, z + 1.25), 0.025, "metal_dark", sides=4, caps=False)
    parts.steps(m, (x, 0, z), wide, count=1, rise=0.06, tread=0.8)
    x, y, wide, tall = WINDOW
    parts.frame(m, wide, tall, (x, y, DEEP / 2), "white", thick=0.09, depth=0.26, bevel=0)
    m.box((0.08, tall - 0.18, 0.1), (x, y + 0.09, DEEP / 2), "white", bevel=0)
    parts.sun_grille(m, (x, y + 0.03, z + 0.04), wide - 0.08, tall - 0.06, rays=5, arcs=2, radius=0.016)
    m.box((wide + 0.24, 0.07, 0.26), (x, y - 0.06, z), "concrete", bevel=0)
    m.part = "Glass"
    m.tile((wide - 0.14, tall - 0.14), (x, y + tall / 2, DEEP / 2 + 0.03), "blue_light", turn=(90, 0, 0))
    m.part = "Body"
    # Syrena ręczna, bo automatyczna budziła proboszcza.
    with m.at((-1.55, 1.7, z)):
        m.box((0.3, 0.4, 0.12), (0, 0, 0.05), "red_bright", bevel=0.01)
        m.lathe([(0.1, 0), (0.1, 0.12), (0.18, 0.24)], (0, 0.2, 0.1), "metal_light", sides=8, turn=(90, 0, 0))
    # Podjazd z płyt.
    parts.tiles(m, (4.2, 4.0), (2, 2), (-4.4, 0.025, DEEP / 2 + 2.0), ("concrete",), spread=0.14)
    m.part = "LightLamp"
    for lamp in (-6.6, 6.7):
        m.ball((0.24, 0.24, 0.24), (lamp, 2.7, z + 0.12), "light_warm", sides=6, rings=4)
    m.part = "Body"


def gate(m):
    x, _, wide, tall = GATE
    parts.frame(m, wide + 0.2, tall + 0.1, (x, 0, DEEP / 2 + 0.03), "white", thick=0.12, depth=0.24, bevel=0, sill=False)
    for i in range(4):
        with m.at((x - wide / 2 + (i + 0.5) * wide / 4, 0.02, DEEP / 2 + 0.06)):
            leaf = wide / 4 - 0.03
            m.box((leaf, tall - 0.04, 0.08), (0, 0, 0), "red_bright", bevel=0.012)
            for turn in (0, 180):
                with m.at((0, 0, 0), (0, turn, 0)):
                    m.tile((leaf - 0.24, 0.95), (0, 0.65, 0.043), "red", turn=(90, 0, 0))
                    m.tile((leaf - 0.24, 0.7), (0, 2.1, 0.043), "sky", tone=0.5, turn=(90, 0, 0))
            m.box((leaf, 0.12, 0.03), (0, 1.35, 0.05), "white", bevel=0)
    m.box((0.5, 0.06, 0.06), (x, 1.15, DEEP / 2 + 0.16), "metal_light", bevel=0)


def tower(m):
    """Wieża do suszenia węży. Na górze syrena, w oknie wąż, który nigdy nie wyschnie."""
    with m.at((-WIDE / 2 - 1.1, 0, -2.0)):
        with m.shade(0, 6.5):
            m.box((1.8, 0.5, 1.8), (0, 0, 0), "concrete", bevel=0)
            m.box((1.76, 4.4, 1.76), (0, 0.5, 0), "plaster", bevel=0.01)
        for x in (-1, 1):
            for z in (-1, 1):
                m.box((0.3, 1.6, 0.3), (x * 0.74, 4.9, z * 0.74), "plaster", bevel=0)
        m.box((1.9, 0.16, 1.9), (0, 4.85, 0), "red", bevel=0)
        m.box((2.2, 0.16, 2.2), (0, 6.5, 0), "white", bevel=0)
        m.box((2.3, 0.8, 2.3), (0, 6.64, 0), "roof_brown", bevel=0, top=(0.12, 0.12))
        for i, color in enumerate(("cream", "can_red", "cream")):
            m.tube([(-0.5 + i * 0.5, 6.45, 0.35), (-0.5 + i * 0.5, 5.3, 0.4 + 0.1 * i), (-0.42 + i * 0.5, 5.05, 0.4)], 0.06, color, sides=5)
        m.lathe([(0.1, 0), (0.1, 0.2), (0.3, 0.45), (0.3, 0.55), (0.12, 0.6)], (0, 7.35, 0), "red_bright", sides=9)
        for y in (1.6, 3.2):
            m.box((0.5, 0.6, 0.05), (0, y, 0.88), "navy", bevel=0)
            m.ring((0.62, 0.72), 0.08, 0.1, (0, y - 0.06, 0.9), "white")
        # Drabinka dla kominiarza i dla każdego, kto się założył.
        for x in (-0.2, 0.2):
            m.rod((x, 0.8, -0.98), (x, 6.4, -0.98), 0.02, "metal_dark", sides=4, caps=False)
        for i in range(12):
            m.rod((-0.2, 1.0 + i * 0.45, -0.98), (0.2, 1.0 + i * 0.45, -0.98), 0.018, "metal_dark", sides=3, caps=False)
