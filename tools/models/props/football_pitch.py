"""Murawa 30 x 20 m: pasy po kosiarce sołtysa, linie z wapna i łysiny przed bramkami. Leży płasko i nie ma kolizji."""

import math

import parts


def build(m):
    half_x, half_z = 15.0, 10.0
    for i in range(10):
        x = -half_x + 1.5 + i * 3.0
        m.tile((3.0, 20.0), (x, 0.012, 0), "leaves" if i % 2 else "grass", tone=0.42 if i % 2 else 0.85)
    # Miejsce, w którym kosiarka się poddała.
    parts.ground(m, blob(-6.5, 5.6, 1.6, 1.1, 3), 0.015, "leaves_dark", 0.8)
    for x, z, wide, deep, seed in ((-13.6, 0, 1.5, 2.3, 1), (13.6, 0, 1.6, 2.2, 5), (0.4, 0.2, 1.4, 1.1, 8), (4.5, -6.0, 1.2, 0.7, 11)):
        parts.ground(m, blob(x, z, wide, deep, seed), 0.017, "dirt", 0.7)
    for z in (-half_z, half_z):
        line(m, -half_x, z, half_x, z)
    for x in (-half_x, 0, half_x):
        line(m, x, -half_z, x, half_z)
    for side in (-1, 1):
        for z in (-4.5, 4.5):
            line(m, side * half_x, z, side * (half_x - 3.5), z)
        line(m, side * (half_x - 3.5), -4.5, side * (half_x - 3.5), 4.5)
    # Koło środkowe odmierzone na oko i sznurkiem.
    points = [(math.sin(a) * (2.9 + 0.12 * math.sin(a * 3)), math.cos(a) * 2.8) for a in (i / 18 * math.tau for i in range(19))]
    for (x1, z1), (x2, z2) in zip(points, points[1:]):
        line(m, x1, z1, x2, z2)


def blob(x, z, wide, deep, seed):
    return [(x + math.sin(a) * wide * (1 + 0.16 * math.sin(i * 2.7 + seed)), z + math.cos(a) * deep * (1 + 0.16 * math.cos(i * 1.9 + seed)))
            for i, a in enumerate(i / 11 * math.tau for i in range(11))]


def line(m, x1, z1, x2, z2, wide=0.055):
    long = math.hypot(x2 - x1, z2 - z1)
    dx, dz = (z2 - z1) / long * wide, -(x2 - x1) / long * wide
    parts.ground(m, [(x1 + dx, z1 + dz), (x2 + dx, z2 + dz), (x2 - dx, z2 - dz), (x1 - dx, z1 - dz)], 0.021, "white", 0.9)
