"""Skrzynka z częścią do Ursusa: koło zębate, chłodnica i coś, co na pewno było ważne."""

import math


def build(m):
    m.box((1.0, 0.06, 0.6), (0, 0.04, 0), "wood_light", bevel=0)
    for z in (-0.28, 0.28):
        for y in (0.1, 0.27):
            m.box((1.0, 0.13, 0.04), (0, y, z), "wood_light", bevel=0.008)
    for x in (-0.48, 0.48):
        for y in (0.1, 0.27):
            m.box((0.04, 0.13, 0.6), (x, y, 0), "wood", bevel=0.008)
        m.box((0.08, 0.04, 0.6), (x * 0.8, 0, 0), "wood_dark", bevel=0)
    with m.at((-0.2, 0.42, 0.02), (62, 0, 14)):
        m.cylinder(0.26, 0.08, (0, 0, 0), "metal", sides=14, bevel=0)
        m.cylinder(0.09, 0.14, (0, -0.03, 0), "metal_dark", sides=8, bevel=0)
        for i in range(10):
            angle = i / 10 * math.tau
            m.box((0.08, 0.08, 0.08), (math.sin(angle) * 0.28, 0, math.cos(angle) * 0.28), "metal", bevel=0, turn=(0, math.degrees(angle), 0))
    m.box((0.34, 0.5, 0.1), (0.25, 0.1, -0.08), "metal_dark", bevel=0.01, turn=(-10, 8, 0))
    for i in range(5):
        m.box((0.28, 0.02, 0.012), (0.25, 0.2 + i * 0.075, -0.012 - i * 0.013), "metal", bevel=0, turn=(-10, 8, 0))
    m.rod((0.05, 0.3, 0.18), (0.44, 0.42, 0.2), 0.05, "can_red", sides=8)
