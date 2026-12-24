"""Sala weselna w remizie: lamperia, bibuła, puchary i kula, która pamięta lepsze czasy. Środek jest pusty, stoły stawia gra.
Otwory muszą pasować do firehouse.py."""

import math

import parts
from buildings.firehouse import BACK, DEEP, DOOR, GATE, TALL, WIDE, WINDOW

INSIDE = [(0.12, "wood_dark"), (1.25, "mint"), (1.31, "green"), (3.4, "white")]


def build(m):
    for z, turn, holes in ((DEEP / 2, 0, [DOOR, GATE, WINDOW]), (-DEEP / 2, 180, [(-x, y, w, h) for x, y, w, h in BACK])):
        with m.at((0, 0, z), (0, turn, 0)):
            parts.wall(m, WIDE - 0.2, TALL, 0.1, (0, 0, -0.05), INSIDE, holes)
    for side in (-1, 1):
        with m.at((side * WIDE / 2, 0, 0), (0, 90 * side, 0)):
            parts.wall(m, DEEP - 0.2, TALL, 0.1, (0, 0, -0.05), INSIDE)
    parts.tiles(m, (WIDE - 0.4, DEEP - 0.4), (9, 6), (0, 0.035, 0), ("lino", "lino_dark"), spread=0.1)
    party(m)


def party(m):
    """Wystrój sali: girlandy z bibuły, kula, puchary i orkiestra, z której został głośnik."""
    colors = ("can_red", "yellow_bright", "sky", "lime", "pink_bright")
    for i in range(5):
        a = i / 5 * math.tau + 0.3
        end = (math.cos(a) * 6.2, 2.95, math.sin(a) * 3.9)
        points = [(end[0] * t, 3.25 - 0.55 * math.sin(math.pi * t) - 0.2 * t, end[2] * t) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)]
        m.tube(points, 0.035, colors[i], sides=3)
    m.rod((0, 3.35, 0), (0, 3.0, 0), 0.012, "metal_dark", sides=3)
    m.ball((0.5, 0.5, 0.5), (0, 2.76, 0), "metal_light", sides=10, rings=7)
    # Podest dla zespołu w kącie, z kolumnami i mikrofonem.
    m.box((2.2, 0.03, 1.3), (-5.6, 0.04, -3.6), "wood", bevel=0)
    for x in (-6.45, -4.75):
        m.box((0.5, 0.95, 0.4), (x, 0.06, -4.1), "black", bevel=0.015)
        for y, r in ((0.32, 0.17), (0.68, 0.12)):
            m.lathe([(r, 0), (r * 0.5, 0.02)], (x, 0.06 + y, -3.9), "grey_dark", sides=8, turn=(90, 0, 0))
    m.rod((-5.6, 0.06, -3.7), (-5.6, 1.4, -3.7), 0.018, "metal_light", sides=4)
    m.ball((0.09, 0.12, 0.09), (-5.6, 1.44, -3.7), "black", sides=5, rings=4)
    # Półka z pucharami za zawody w sikawce konnej.
    m.box((2.2, 0.05, 0.26), (-2.2, 2.75, -4.25), "wood", bevel=0)
    for i in range(4):
        m.lathe([(0.08, 0), (0.03, 0.06), (0.03, 0.12), (0.1, 0.2), (0.11, 0.32)], (-2.9 + i * 0.46, 2.8, -4.25), ("gold", "metal_light", "gold", "rust")[i], sides=7)
    # Kaloryfer pod oknami.
    for x in (0.0, 4.4):
        for i in range(8):
            m.box((0.12, 0.6, 0.12), (x - 0.63 + i * 0.18, 0.25, -4.26), "white", bevel=0)
    m.part = "LightHall"
    for x in (-3.6, 3.6):
        m.box((1.5, 0.05, 0.16), (x, 3.28, 0), "light_warm", bevel=0)
    m.part = "Body"
