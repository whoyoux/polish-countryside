"""Obora PGR od środka: lamperia, rury na krowy, których nie ma, i jaskółki, które zostały. Otwory jak w cowshed.py."""

import parts
from buildings.cowshed import DEEP, DOORS, TALL, WIDE, WINDOWS

INSIDE = [(1.4, "mint"), (3.2, "wall_grey")]


def build(m):
    for z, turn, holes in ((DEEP / 2, 0, DOORS), (-DEEP / 2, 180, [(-x, y, w, h) for x, y, w, h in WINDOWS])):
        with m.at((0, 0, z), (0, turn, 0)):
            parts.wall(m, WIDE, TALL, 0.12, (0, 0, -0.06), INSIDE, holes)
    for side in (-1, 1):
        with m.at((side * WIDE / 2, 0, 0), (0, 90 * side, 0)):
            parts.wall(m, DEEP - 0.2, TALL, 0.12, (0, 0, -0.06), INSIDE)
    m.box((WIDE - 0.2, 0.1, DEEP - 0.2), (0, TALL - 0.05, 0), "wood_dark", bevel=0)
    for i in range(7):
        m.box((0.2, 0.2, DEEP - 0.3), (-12.0 + i * 4.0, TALL - 0.24, 0), "wood", bevel=0)
    inside(m)


def inside(m):
    # Kanał gnojowy, żłoby pod ścianą i słupy.
    m.tile((WIDE - 0.4, DEEP - 0.4), (0, 0.025, 0), "concrete", tone=0.4)
    m.tile((WIDE - 1.0, 0.6), (0, 0.032, 0.4), "dirt", tone=0.2)
    m.box((WIDE - 0.8, 0.35, 0.12), (0, 0, -3.35), "concrete", bevel=0)
    for i in range(9):
        m.ball((1.5, 0.35, 0.7), (-12.0 + i * 3.0, 0.02, -3.65), "straw", sides=6, rings=3, wobble=0.14)
    for x in (-9.0, -4.5, 4.5, 9.0):
        # Przegroda: rury na słupkach. Kolizja to pudełko 1,2 m wysokie i 3 m długie.
        for z in (-3.8, -2.4, -1.0):
            m.rod((x, 0, z), (x, 1.25, z), 0.05, "metal", sides=5)
        for y in (0.5, 0.85, 1.2):
            m.rod((x, y, -3.85), (x, y, -0.95), 0.035, "rust" if y == 0.85 else "metal", sides=4)
        m.box((0.3, TALL - 0.1, 0.3), (x, 0, 0.6), "wall_grey", bevel=0)
    # Jaskółcze gniazda pod sufitem.
    for x in (-6.0, 2.0, 11.0):
        m.ball((0.3, 0.2, 0.26), (x, 2.95, -3.8), "dirt", sides=6, rings=4)
    m.part = "LightLamp"
    m.ball((0.2, 0.26, 0.2), (0, 2.8, 1.2), "light_warm", sides=6, rings=4)
    m.part = "Body"
