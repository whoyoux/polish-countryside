"""Wnętrze sklepu „Magda”: lamperia z olejnej farby, gumoleum w szachownicę, kasetony na suficie i dwie świetlówki,
każda w innym kolorze. Meble i sprzęty to osobne modele z props."""

import parts
from math import cos, pi, sin

LAMPERIA = [(1.32, "olive"), (1.38, "wood_dark"), (3.6, "plaster")]
DOOR = (-3.5, 0, 1.4, 2.4)
WINDOW = (1.5, 1.0, 3.2, 1.6)


def build(m):
    with m.at((0, 0, 3.85), (0, 180, 0)):
        # Od środka ściana jest odwrócona, więc otwory też.
        parts.wall(m, 10.8, 3.6, 0.1, (0, 0, 0), LAMPERIA, [(-x, y, wide, tall) for x, y, wide, tall in (DOOR, WINDOW)])
    parts.wall(m, 10.8, 3.6, 0.1, (0, 0, -3.85), LAMPERIA)
    for side in (-1, 1):
        with m.at((side * 5.35, 0, 0), (0, -side * 90, 0)):
            parts.wall(m, 7.6, 3.6, 0.1, (0, 0, 0), LAMPERIA)

    parts.tiles(m, (10.6, 7.6), (14, 10), (0, 0.03, 0), ("lino", "lino_dark"), spread=0.14)
    m.box((1.4, 0.03, 0.2), (-3.5, 0, 3.9), "wood_dark", bevel=0)
    ceiling(m)
    # Parapet z paprotką i kotem z porcelany.
    m.box((3.3, 0.05, 0.34), (1.5, 0.96, 3.72), "white", bevel=0.012)
    fern(m, (2.72, 1.01, 3.68))


def ceiling(m):
    # Spód klocka byłby w cieniu gradientu, a sufit ma być jasny.
    m.tile((10.6, 7.6), (0, 3.55, 0), "white", tone=1.0, turn=(180, 0, 0))
    for x in range(1, 7):
        m.box((0.05, 0.03, 7.6), (-5.3 + x * 10.6 / 7, 3.525, 0), "beige", bevel=0)
    for z in range(1, 5):
        m.box((10.6, 0.03, 0.05), (0, 3.525, -3.8 + z * 7.6 / 5), "beige", bevel=0)
    # Zaciek po ostatniej ulewie.
    m.prism([(cos(i / 9 * 2 * pi) * (0.5 + 0.13 * (i * 5 % 3)), sin(i / 9 * 2 * pi) * (0.36 + 0.1 * (i * 7 % 3))) for i in range(9)],
            0.01, (-1.6, 3.545, -2.6), "lino", turn=(90, 0, 0))
    for x, z, name, color in ((-1.6, 1.3, "LightTube1", "light_warm"), (2.6, 0.2, "LightTube2", "light_cold")):
        m.box((1.7, 0.09, 0.3), (x, 3.44, z), "metal_light", bevel=0.02)
        for side in (-0.82, 0.82):
            m.box((0.06, 0.09, 0.24), (x + side, 3.36, z), "beige", bevel=0)
        m.part = name
        for shift in (-0.07, 0.07):
            m.cylinder(0.032, 1.58, (x + 0.79, 3.395, z + shift), color, sides=6, bevel=0, turn=(0, 0, 90))
        m.part = "Body"


def fern(m, pos):
    x, y, z = pos
    m.cylinder(0.09, 0.17, pos, "brick", top=0.13, sides=8, bevel=0.012)
    for i in range(9):
        angle = i / 9 * 2 * pi
        far, high = 0.2 + 0.05 * (i % 3), 0.2 + 0.07 * (i * 2 % 3)
        middle = (x + cos(angle) * far * 0.55, y + 0.15 + high, z + sin(angle) * far * 0.5)
        end = (x + cos(angle) * far * 1.25, y + 0.1 + high * 0.55, z + sin(angle) * far * 0.8)
        m.rod((x, y + 0.14, z), middle, 0.014, "leaves_dark", sides=3, top=0.035)
        m.rod(middle, end, 0.035, "leaves", sides=3, top=0.004)
