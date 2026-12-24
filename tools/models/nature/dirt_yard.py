"""Goła ziemia na wysypisku, około 26 na 20 metrów, z nierównym brzegiem, plamami i śladami opon."""

import math


def patch(m, pos, wide, deep, color, tone, sides, rough, turn=0.0):
    """Płaska plama o poszarpanym brzegu. `tone` od 0 do 1 rozjaśnia kolor."""
    with m.shade(pos[1] - tone, pos[1] - tone + 1.0), m.at(pos, (-90, turn, 0)):
        points = []
        for i in range(sides):
            angle = i / sides * math.tau
            out = 1.0 + m.random.uniform(-rough, rough)
            corner = max(abs(math.cos(angle)), abs(math.sin(angle))) ** -0.55
            points.append((math.cos(angle) * wide / 2 * out * corner, math.sin(angle) * deep / 2 * out * corner))
        m.flat(points, (0, 0, 0), color)


def build(m):
    patch(m, (0, 0.012, 0), 26.5, 20.5, "dirt", 0.62, 30, 0.035)
    for x, z, wide, deep, tone in ((-6, -2, 5.5, 6, 0.5), (6, 4, 6.5, 5, 0.52), (-3, 6.5, 6, 4, 0.52), (3, -5.5, 6, 4.5, 0.5), (-9.5, 4.6, 4.5, 3, 0.52), (0.5, 0.5, 5, 4, 0.72)):
        patch(m, (x, 0.018, z), wide, deep, "dirt", tone, 16, 0.07)
    # Kałuża tęczowa od oleju.
    patch(m, (4.0, 0.022, -0.9), 2.4, 1.5, "asphalt", 0.3, 9, 0.12)
    patch(m, (4.1, 0.026, -0.9), 1.5, 0.9, "purple", 0.6, 8, 0.12)
    patch(m, (4.0, 0.03, -0.9), 0.8, 0.45, "teal", 0.7, 7, 0.1)
    # Koleiny od bramy.
    for x in (8.2, 9.8):
        for i in range(5):
            m.tile((0.32, 1.9), (x - i * i * 0.12, 0.024, -9.0 + i * 1.8), "dirt", tone=0.45, turn=(0, -i * 7, 0))
