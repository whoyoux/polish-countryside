"""Lep na muchy, wisi od lata. Dolny koniec jest na wysokości 0, a sznurek dochodzi do 0.95."""

import math


def build(m):
    steps = 11
    height = 0.62
    for i in range(steps):
        angle = i * 33
        m.box((0.075, height / steps + 0.012, 0.012), (0, i * height / steps, 0), "yellow", bevel=0, turn=(0, angle, 0))
    m.cylinder(0.035, 0.1, (0, height, 0), "red", sides=8, bevel=0.006)
    m.rod((0, height + 0.1, 0), (0, 0.95, 0), 0.006, "wood_light", sides=3)
    for i in (1, 3, 4, 6, 9):
        angle = math.radians(i * 33)
        side = -1 if i % 2 else 1
        out = (math.sin(angle) * 0.012 * side + math.cos(angle) * 0.015, math.cos(angle) * 0.012 * side - math.sin(angle) * 0.015)
        m.ball((0.028, 0.02, 0.02), (out[0], (i + 0.4) * height / steps, out[1]), "black", sides=5, rings=3)
