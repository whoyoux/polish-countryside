"""Łabędź z opony. Szczyt sztuki ogrodowej: skrzydła z bieżnika, w środku bratki."""

import math


def build(m):
    m.lathe([(0.3, 0), (0.4, 0.06), (0.43, 0.2), (0.38, 0.3), (0.3, 0.28), (0.3, 0.2)], (0, 0, 0), "white", sides=12)
    m.loft([(0, 0.3, 0.3, 0), (0.01, 0.3, 0.3, 0)], (0, 0.22, 0), "fur", sides=9)
    # Skrzydła uniesione po bokach, ogon z tyłu.
    for side in (-1, 1):
        with m.at((side * 0.37, 0.2, -0.03), (0, 0, side * -16)):
            for k, (deep, high) in enumerate(((0.34, 0.42), (0.06, 0.36), (-0.2, 0.26))):
                m.prism([(-0.17, 0), (0.15, 0), (0.05, high), (-0.18, high * 1.1)], 0.055, (side * 0.012 * k, 0, 0.18 - 0.17 * k), "white", turn=(0, 90, 0))
    m.box((0.3, 0.3, 0.06), (0, 0.18, -0.4), "white", bevel=0.015, turn=(-35, 0, 0), top=(0.5, 1))
    # Szyja, głowa, dziób.
    m.tube([(0, 0.15, 0.36), (0, 0.42, 0.5), (0, 0.68, 0.44), (0, 0.88, 0.4), (0, 0.98, 0.5), (0, 0.93, 0.6)], [0.11, 0.09, 0.075, 0.075, 0.085, 0.075], "white", sides=7)
    m.cylinder(0.055, 0.17, (0, 0.92, 0.61), "can_orange", top=0.02, sides=6, bevel=0, turn=(105, 0, 0))
    m.ball((0.07, 0.06, 0.06), (0, 0.97, 0.62), "black", sides=5, rings=3)
    for side in (-1, 1):
        m.ball((0.03, 0.045, 0.045), (side * 0.075, 1.0, 0.53), "black", sides=5, rings=3)
    for i in range(6):
        angle = i / 6 * math.tau
        radius = 0.17 if i else 0.0
        x, z = math.sin(angle) * radius, math.cos(angle) * radius
        m.ball((0.17, 0.12, 0.17), (x, 0.22, z), "green", sides=5, rings=3)
        m.ball((0.13, 0.07, 0.13), (x, 0.31, z), ("purple", "yellow_bright", "pink_bright")[i % 3], sides=5, rings=3)
