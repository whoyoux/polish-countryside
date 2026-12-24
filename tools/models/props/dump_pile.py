"""Góra śmieci: worki, drzwi, sedes, monitor i wózek dziecięcy. Zajmuje 2,6 na 2 metry, można na nią wejść."""

import math

import junk


def build(m):
    m.loft([(0, 1.36, 1.05, 0), (0.3, 1.15, 0.88, 0.02), (0.7, 0.62, 0.5, -0.06), (0.95, 0.2, 0.18, -0.05)], (0, 0, 0), "dirt", sides=9)
    junk.bag(m, (0.85, 0.66, 0.72), (-0.72, 0.12, 0.5), "black", 20, sides=7, rings=4)
    junk.bag(m, (0.7, 0.55, 0.66), (0.15, 0.2, 0.68), "blue_bright", 70, sides=7, rings=4)
    junk.bag(m, (0.75, 0.6, 0.7), (-0.75, 0.2, -0.45), "grey_dark", 110, sides=7, rings=4)
    toilet(m)
    monitor(m)
    for i in range(9):
        angle = i * 2.4 + 0.5
        far = 0.55 + 0.05 * i
        size = 0.2 + 0.06 * (i % 3)
        m.box((size * 1.5, 0.05, size), (math.sin(angle) * far * 1.15, 0.68 - far * 0.42, math.cos(angle) * far * 0.85), ("white", "can_red", "sky", "wood_light", "yellow_bright", "cream", "teal", "white", "pink_bright")[i],
              bevel=0, turn=(math.cos(angle) * 38, i * 20, -math.sin(angle) * 34))
    # Drzwi oparte o górę i deski, które miały się jeszcze przydać.
    with m.at((0.75, 0.05, -0.55), (-38, 150, 6)):
        m.box((0.78, 1.55, 0.06), (0, 0, 0), "mint", bevel=0)
        for y in (0.14, 0.86):
            m.box((0.54, 0.54, 0.075), (0, y, 0), "teal", bevel=0)
        m.box((0.05, 0.16, 0.12), (0.31, 0.72, 0), "gold", bevel=0)
    for start, end, color in (((-1.25, 0.1, 0.0), (0.4, 1.05, -0.35), "wood_light"), ((-0.5, 0.35, -0.95), (0.3, 1.2, 0.2), "wood")):
        m.rod(start, end, 0.055, color, sides=4)
    with m.at((-0.3, 0.72, -0.25), (62, 30, 10)):
        junk.tire(m, sides=8)


def toilet(m):
    with m.at((0.05, 0.86, 0.02), (6, 18, -8)):
        m.loft([(0, 0.13, 0.16, 0), (0.12, 0.11, 0.13, 0), (0.32, 0.2, 0.25, 0.05), (0.36, 0.2, 0.25, 0.05)], (0, 0, 0), "white", sides=8)
        m.loft([(0, 0.13, 0.17, 0.05), (0.01, 0.13, 0.17, 0.05)], (0, 0.36, 0), "navy", sides=8)
        m.box((0.4, 0.36, 0.16), (0, 0.32, -0.24), "white", bevel=0)
        m.box((0.36, 0.42, 0.04), (0, 0.36, -0.13), "can_blue", bevel=0, turn=(-9, 0, 0))
        # Coś tam nawet kwitnie.
        m.ball((0.24, 0.16, 0.24), (0, 0.36, 0.06), "leaves", sides=5, rings=3)
        m.ball((0.1, 0.1, 0.1), (0.03, 0.5, 0.08), "yellow_bright", sides=5, rings=3)


def monitor(m):
    with m.at((0.82, 0.3, 0.42), (-14, 32, 9)):
        m.box((0.54, 0.46, 0.2), (0, 0, 0.1), "beige", bevel=0)
        m.box((0.4, 0.34, 0.3), (0, 0.06, -0.14), "beige", bevel=0)
        m.tile((0.42, 0.33), (0, 0.24, 0.203), "navy", tone=0.6, turn=(90, 0, 0))
        # Pęknięcie w kształcie gwiazdy.
        for turn in (15, 80, 140):
            m.tile((0.24, 0.015), (0.05, 0.26, 0.207), "metal_light", tone=1, turn=(90, 0, turn))
