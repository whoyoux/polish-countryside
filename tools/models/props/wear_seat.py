"""Deska klozetowa na szyi. Znaleziona na wysypisku, umyta deszczem."""

import math


def build(m):
    points = [(math.sin(i / 18 * math.tau) * 0.52, 0.25 - math.cos(i / 18 * math.tau) * 0.17, 0.05 + math.cos(i / 18 * math.tau) * 0.6) for i in range(18)]
    m.tube(points, 0.082, "white", sides=7, closed=True)
    for side in (1, -1):
        m.cylinder(0.05, 0.1, (side * 0.16, 0.37, -0.57), "metal", sides=6, bevel=0)
