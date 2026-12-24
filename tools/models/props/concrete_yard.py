"""Podwórze PGR 26 x 12 m z płyt drogowych: popękane, z trawą w szparach i plamą po oleju. Leży płasko, bez kolizji."""

import math

import parts


def build(m):
    parts.ground(m, [(-13, 6), (13, 6), (13, -6), (-13, -6)], 0.012, "dirt", 0.35)
    parts.tiles(m, (26, 12), (9, 4), (0, 0.02, 0), ("concrete",), spread=0.2, skip=((0, 0), (8, 3), (5, 3)))
    for i in range(1, 9):
        m.tile((0.09, 12), (-13 + i * 26 / 9, 0.023, 0), "leaves_dark", tone=0.3)
    for i in range(1, 4):
        m.tile((26, 0.09), (0, 0.023, -6 + i * 3), "leaves_dark", tone=0.3)
    # Pęknięcia.
    for x, z, turn, long in ((-7.4, 1.4, 34, 2.4), (3.4, -4.2, -52, 2.0), (9.6, 1.8, 70, 2.6), (-2.0, 4.4, 12, 2.2)):
        with m.at((x, 0.026, z), (0, turn, 0)):
            m.tile((long, 0.06), (0, 0, 0), "metal_dark", tone=0.4)
            m.tile((long * 0.6, 0.05), (long * 0.6, 0, 0.35), "metal_dark", tone=0.4, turn=(0, -40, 0))
    parts.ground(m, [(-2.5 + math.sin(a) * (1.1 + 0.2 * math.sin(a * 3)), 0.6 + math.cos(a) * 0.8) for a in (i / 10 * math.tau for i in range(10))], 0.028, "black", 0.9)
    for i in range(16):
        x, z = -13 + (1 + i % 8) * 26 / 9 + m.random.uniform(-0.1, 0.1), m.random.uniform(-5.5, 5.5)
        for k in range(3):
            m.box((0.07, 0.3, 0.02), (x + k * 0.06, 0, z + k * 0.04), "leaves" if i % 2 else "leaves_dark", bevel=0, turn=(0, k * 55, (k - 1) * 22), top=(0.2, 1))
