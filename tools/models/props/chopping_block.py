"""Pieniek do rąbania z wbitą siekierą i wiórami dookoła."""

import math

from props import axe


def build(m):
    m.lathe([(0.42, 0), (0.37, 0.1), (0.35, 0.5)], (0, 0, 0), "bark", sides=10)
    m.cylinder(0.33, 0.02, (0, 0.5, 0), "wood_light", sides=10, bevel=0)
    for radius in (0.24, 0.13):
        m.tube([(math.cos(a) * radius, 0.52, math.sin(a) * radius) for a in (i / 9 * math.tau for i in range(9))], 0.008, "wood", sides=3, closed=True)
    for angle in (20, 140, 250):
        a = math.radians(angle)
        m.rod((math.cos(a) * 0.3, 0.1, math.sin(a) * 0.3), (math.cos(a) * 0.52, 0.03, math.sin(a) * 0.52), 0.1, "bark", sides=5, top=0.03)
    # Ta sama siekiera, którą gracz ma w rękach, wbita ostrzem w dół.
    with m.at((0.0, 0, 0), (0, 65, 0)), m.at((0, 1.07, -0.46), (130, 0, 0)):
        axe.build(m)
    for i in range(9):
        angle = m.random.uniform(0, math.tau)
        far = m.random.uniform(0.5, 0.95)
        m.box((0.09, 0.02, 0.05), (math.cos(angle) * far, 0, math.sin(angle) * far), ("wood_light", "straw")[i % 2], bevel=0, turn=(0, i * 40, 0))
