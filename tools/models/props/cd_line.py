"""Sznurek z płytami CD na wróble, pięć metrów wzdłuż Z. Składanka z wesela wreszcie się przydała."""

import math


def sag(z):
    return 1.5 - 0.22 * math.cos(z / 2.5 * math.pi / 2)


def build(m):
    for side in (-1, 1):
        m.rod((0, 0, side * 2.5), (0.04 * side, 1.56, side * 2.5), 0.035, "wood_light", sides=5)
    line = [(0, sag(z), z) for z in (-2.5, -1.25, 0, 1.25, 2.5)]
    m.tube(line, 0.012, "white", sides=3)
    for i in range(6):
        z = -2.0 + i * 0.8
        y = sag(z) - 0.34 - 0.06 * (i % 2)
        m.rod((0, y + 0.1, z), (0, sag(z), z), 0.007, "white", sides=3, caps=False)
        with m.at((0, y, z), (0, i * 65, 0)):
            for radius, color, thick in ((0.17, "metal_light", 0.02), (0.13, ("sky", "pink_bright", "lime")[i % 3], 0.024), (0.055, "metal_light", 0.028), (0.02, "black", 0.032)):
                m.cylinder(radius, thick, (0, 0, -thick / 2), color, sides=9 if radius > 0.05 else 5, bevel=0, turn=(90, 0, 0))
