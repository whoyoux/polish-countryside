"""Kostka polska z lat 70.: dwa piętra, płaski dach, garaż od frontu, balkon z kolorową balustradą i pas z tłuczonych talerzy."""

import parts

WALLS = [(5.7, "tint")]
FLOOR = 2.85


def build(m):
    parts.path(m, "wall_grey")
    m.box((9.1, 0.35, 8.1), (0, 0, 0), "metal", bevel=0.03)
    front = [(2.75, 0.95, 1.9, 1.35), (2.75, 0.95 + FLOOR, 1.9, 1.35), (-2.9, FLOOR + 0.12, 1.0, 2.15), (-1.55, 0.95 + FLOOR, 1.3, 1.32)]
    back = [(-2.75, 0.95, 1.6, 1.35), (2.75, 0.95, 1.6, 1.35), (-2.75, 0.95 + FLOOR, 1.6, 1.35), (2.75, 0.95 + FLOOR, 1.6, 1.35)]
    m.part = "Walls"
    # Otwory jeden nad drugim muszą być w osobnych piętrach.
    for level in (0, 1):
        for openings, side in ((front, 1), (back, -1)):
            here = [(x, y - level * FLOOR, wide, tall) for x, y, wide, tall in openings if (y > FLOOR) == bool(level)]
            with m.at((0, 0, 0), (0, 0 if side > 0 else 180, 0)):
                parts.wall(m, 9, FLOOR, 0.2, (0, level * FLOOR, 3.9), [(FLOOR, "tint")], here)
    for side in (-1, 1):
        with m.at((side * 4.4, 0, 0), (0, side * 90, 0)):
            for level in (0, 1):
                parts.wall(m, 7.6, FLOOR, 0.2, (0, level * FLOOR, 0), [(FLOOR, "tint")], [(-1.2, 1.0, 1.3, 1.2)] if level else [])
    m.part = "Body"
    # Pas między piętrami i narożniki w innym kolorze, bo tak miał sąsiad.
    for z in (-4.02, 4.02):
        m.box((9.1, 0.22, 0.06), (0, FLOOR - 0.12, z), "white", bevel=0)
    for x in (-4.52, 4.52):
        m.box((0.06, 0.22, 8.0), (x, FLOOR - 0.12, 0), "white", bevel=0)

    for x, y, wide, tall in front[:2] + front[3:]:
        parts.home_window(m, (x, y, 4.0), wide, tall, bars=(-0.3,) if wide > 1.5 else (0,), flowers="can_red" if y < FLOOR else None)
    parts.home_window(m, (-2.9, FLOOR + 0.12, 4.0), 1.0, 2.15, bars=(), sill=None)
    m.box((0.84, 0.75, 0.05), (-2.9, FLOOR + 0.2, 3.97), "white", bevel=0)
    with m.at((0, 0, 0), (0, 180, 0)):
        for x, y, wide, tall in back:
            parts.home_window(m, (x, y, 4.0), wide, tall)
    for side in (-1, 1):
        with m.at((0, 0, 0), (0, side * 90, 0)):
            parts.home_window(m, (-1.2, 1.0 + FLOOR, 4.5), 1.3, 1.2)

    balcony(m)
    garage(m)
    entrance(m)
    flat_roof(m)
    parts.satellite_dish(m, (4.1, 4.6, 4.0), turn=(0, 20, 0))


def balcony(m):
    # Od środka drzwi balkonowych do okna obok, nad garażem.
    x, y, wide, deep = -2.55, FLOOR - 0.05, 3.7, 1.15
    m.box((wide, 0.16, deep), (x, y, 4.0 + deep / 2), "concrete", bevel=0.02)
    colors = ("can_orange", "white", "can_blue", "white", "can_orange", "white", "yellow_bright")
    step = (wide - 0.1) / len(colors)
    for i, color in enumerate(colors):
        m.box((step - 0.06, 0.62, 0.04), (x - wide / 2 + 0.05 + (i + 0.5) * step, y + 0.3, 4.0 + deep - 0.06), color, bevel=0)
    for side in (-1, 1):
        m.box((0.04, 0.62, deep - 0.2), (x + side * (wide / 2 - 0.05), y + 0.3, 4.0 + deep / 2), "white", bevel=0)
        m.box((0.07, 0.95, 0.07), (x + side * (wide / 2 - 0.05), y + 0.12, 4.0 + deep - 0.06), "metal_dark", bevel=0)
        m.box((0.06, 0.06, deep), (x + side * (wide / 2 - 0.05), y + 1.02, 4.0 + deep / 2), "metal_dark", bevel=0)
    m.box((wide, 0.06, 0.08), (x, y + 1.02, 4.0 + deep - 0.06), "metal_dark", bevel=0)
    # Dywan wietrzy się od rana.
    m.box((0.8, 0.75, 0.03), (x + 0.75, y + 0.36, 4.0 + deep + 0.0), "wine", bevel=0)
    m.box((0.6, 0.5, 0.01), (x + 0.75, y + 0.49, 4.0 + deep + 0.018), "straw", bevel=0)
    m.box((0.36, 0.26, 0.01), (x + 0.75, y + 0.61, 4.0 + deep + 0.024), "wine", bevel=0)


def garage(m):
    x, wide, tall = -2.75, 2.3, 2.05
    parts.frame(m, wide + 0.16, tall + 0.08, (x, 0.02, 4.02), "white", thick=0.08, depth=0.12, bevel=0, sill=False)
    for side in (-1, 1):
        with m.at((x + side * wide / 4, 0.03, 4.04)):
            m.box((wide / 2 - 0.02, tall - 0.02, 0.06), (0, 0, 0), "can_green_dark", bevel=0)
            for i in range(4):
                m.box((0.05, tall - 0.2, 0.04), (-0.4 + i * 0.27, 0.08, 0.03), "green", bevel=0)
    m.box((0.05, 0.2, 0.08), (x + 0.08, 1.0, 4.1), "metal_light", bevel=0)


def entrance(m):
    parts.home_door(m, (0, 0.2, 4.02), color="wood_light", trim="white")
    parts.steps(m, (0, 0, 4.0), 1.5, count=2, rise=0.1)
    m.box((1.9, 0.12, 0.95), (0.05, 2.5, 4.47), "concrete", bevel=0.02)
    # Klatka schodowa z luksferów nad drzwiami. Też świeci, gdy ktoś jest w domu.
    m.box((1.0, 1.9, 0.06), (0.35, 3.25, 4.0), "white", bevel=0)
    for i in range(3):
        for j in range(6):
            m.tile((0.27, 0.27), (0.05 + i * 0.3, 3.42 + j * 0.305, 4.035), "sky", tone=0.4 + 0.18 * ((i + j) % 3), turn=(90, 0, 0))
    m.part = "LightWindows"
    m.tile((0.9, 1.8), (0.35, 4.2, 4.045), "window_light", tone=0.8, turn=(90, 0, 0))
    m.part = "Body"
    # Pas z tłuczonych talerzy, duma całej ulicy.
    m.box((0.62, 2.35, 0.03), (1.25, 0.35, 4.0), "concrete", bevel=0)
    colors = ("white", "can_blue", "can_red", "white", "yellow_bright", "can_green", "sky")
    for i in range(3):
        for j in range(11):
            m.tile((m.random.uniform(0.12, 0.18), m.random.uniform(0.13, 0.18)), (1.06 + i * 0.19, 0.48 + j * 0.205, 4.02),
                   colors[m.random.randrange(len(colors))], tone=0.8, turn=(90, 0, m.random.uniform(-18, 18)))


def flat_roof(m):
    m.box((9.9, 0.14, 8.9), (0, 5.7, 0), "white", bevel=0.02)
    m.part = "Roof"
    m.box((10.0, 0.2, 9.0), (0, 5.83, 0), "tint", bevel=0.04, top=(0.97, 0.97))
    m.part = "Body"
    m.box((9.3, 0.02, 8.3), (0, 6.03, 0), "roof_grey", bevel=0)
    for x, z in ((2.2, -1.4), (-1.8, 0.6)):
        parts.chimney(m, (x, 6.0, z), 0.95, color="white")
    parts.antenna(m, (0.4, 6.0, -1.0), 1.9)
    parts.downpipe(m, 4.36, 4.0, 5.72)
