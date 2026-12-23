"""Wiadro z mopem, oparte o ścianę za plecami. Podłoga i tak się klei."""

import math


def build(m):
    m.cylinder(0.15, 0.28, (0, 0, 0), "blue_bright", top=0.19, sides=10, bevel=0.012)
    m.cylinder(0.17, 0.004, (0, 0.24, 0), "sky", sides=10, bevel=0)
    m.cylinder(0.205, 0.03, (0, 0.265, 0), "blue_bright", sides=10, bevel=0)
    m.cylinder(0.175, 0.012, (0, 0.288, 0), "stone", sides=10, bevel=0)
    points = [(math.cos(a) * 0.2, 0.28 - math.sin(a) * 0.12, 0.05 + math.sin(a) * 0.17) for a in (math.pi * i / 6 for i in range(7))]
    for start, end in zip(points, points[1:]):
        m.rod(start, end, 0.009, "metal_light", sides=4, caps=False)
    # Kij wchodzi do wiadra i opiera się o ścianę z tyłu.
    m.rod((0.03, 0.3, 0.02), (-0.12, 1.42, -0.24), 0.018, "wood_light", sides=6)
    m.cylinder(0.05, 0.1, (0.02, 0.33, 0.01), "red_bright", sides=8, bevel=0, turn=(-12, 0, 6))
    for i in range(7):
        angle = i / 7 * math.tau
        m.rod((0.02, 0.37, 0.01), (0.02 + math.cos(angle) * 0.13, 0.27, math.sin(angle) * 0.13), 0.028, "white", sides=4, top=0.02)
