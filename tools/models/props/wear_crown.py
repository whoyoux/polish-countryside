"""Korona z puszek i kapsli. Król Kaucji nosi ją bez wstydu."""

import math

COLORS = ("can_red", "can_blue", "can_green", "can_orange")


def build(m):
    m.lathe([(0.545, 0), (0.555, 0.02), (0.555, 0.11), (0.545, 0.13), (0.5, 0.13), (0.5, 0)], (0, 0, 0), "gold", sides=20, caps=False)
    for i in range(8):
        angle = i / 8 * math.tau
        x, z = math.sin(angle) * 0.535, math.cos(angle) * 0.535
        tall = 0.27 if i % 2 else 0.35
        m.cylinder(0.095, tall, (x, 0.1, z), COLORS[i % 4], sides=8, bevel=0)
        m.cylinder(0.085, 0.03, (x, 0.1 + tall, z), "metal", sides=8, bevel=0)
