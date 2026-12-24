"""Piłka z boiska: biała w czarne łaty, z jedną łatą z innego kompletu. Leży na zerze."""

import math

RADIUS = 0.16


def build(m):
    m.ball((RADIUS * 2, RADIUS * 2, RADIUS * 2), (0, 0, 0), "white", sides=16, rings=10)
    # Łaty siedzą tam, gdzie wierzchołki dwudziestościanu.
    spots = [(0, 90), (0, -90)] + [(i * 72, 26.57) for i in range(5)] + [(i * 72 + 36, -26.57) for i in range(5)]
    for i, (around, up) in enumerate(spots):
        a, b = math.radians(around), math.radians(up)
        out = (math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b))
        outline = [(math.cos(math.radians(90 + k * 72)) * 0.062, math.sin(math.radians(90 + k * 72)) * 0.062) for k in range(5)]
        with m.at((0, RADIUS, 0), (0, around, 0)):
            with m.at((0, 0, 0), (-up, 0, 0)):
                m.prism(outline, 0.02, (0, 0, RADIUS - 0.009), "red_bright" if i == 4 else "black")
