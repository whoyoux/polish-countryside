"""Waga na złom z blaszanym szyldem. Szalka jest niska, więc da się na nią wejść. Napis gra kładzie na (0, 2.4, -0.84)."""

import math


def build(m):
    m.box((1.6, 0.08, 1.1), (0, 0, 0), "metal_dark", bevel=0)
    m.box((1.5, 0.17, 1.0), (0, 0.08, 0), "metal", bevel=0.02)
    for i in range(5):
        m.tile((0.06, 0.9), (-0.56 + i * 0.28, 0.252, 0), "metal_dark", tone=0.5, turn=(0, 12, 0))
    # Kolumna z tarczą i odważnikami, z których jeden jest z kamienia.
    m.box((0.2, 1.2, 0.12), (0, 0.0, -0.47), "can_green_dark", bevel=0.015)
    with m.at((0, 1.42, -0.42)):
        points = [(math.sin(i / 14 * math.tau), math.cos(i / 14 * math.tau)) for i in range(14)]
        m.prism([(px * 0.35, py * 0.35) for px, py in points], 0.16, (0, 0, -0.04), "can_green_dark")
        m.flat([(px * 0.29, py * 0.29) for px, py in points], (0, 0, 0.045), "white")
        for i in range(10):
            angle = math.radians(-135 + i * 30)
            with m.at((math.sin(angle) * 0.24, math.cos(angle) * 0.24, 0.05), (0, 0, -math.degrees(angle))):
                m.tile((0.014, 0.06), (0, 0, 0), "black", tone=0.4, turn=(90, 0, 0))
        m.flat([(-0.02, -0.05), (0.02, -0.05), (0.17, 0.17)], (0, 0, 0.055), "can_red")
    for i, (size, color) in enumerate(((0.09, "metal_dark"), (0.07, "metal_dark"), (0.08, "stone"))):
        m.cylinder(size, size * 1.7, (0.55 + 0.0 * i, 0.25, -0.38 + i * 0.2), color, top=size * 0.8, sides=7, bevel=0)
    for x in (-1.6, 1.6):
        m.box((0.12, 2.75, 0.12), (x, 0, -0.95), "wood", bevel=0.015)
    m.box((3.5, 0.66, 0.07), (0, 2.07, -0.9), "white", bevel=0.01)
    for y in (2.05, 2.7):
        m.box((3.56, 0.06, 0.1), (0, y, -0.9), "can_red", bevel=0)
    # Tablicę trzyma drut, a z boku wisi felga na szczęście.
    m.lathe([(0.2, 0), (0.24, 0.03), (0.2, 0.06), (0.06, 0.03)], (1.95, 2.0, -0.9), "metal_light", sides=9, turn=(90, 0, 0))
    m.rod((1.95, 2.24, -0.87), (1.62, 2.6, -0.9), 0.012, "metal_dark", sides=3, caps=False)
