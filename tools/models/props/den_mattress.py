"""Materac na palecie: łata, sprężyna, kołdra w kwiaty i skarpeta, której nikt nie szuka. Głowa jest od strony -Z."""

import math


def build(m):
    for x in (-0.42, 0, 0.42):
        m.box((0.12, 0.08, 2.1), (x, 0, 0), "wood_dark", bevel=0)
    for i in range(6):
        m.box((1.12, 0.045, 0.24), (0, 0.08, -0.92 + i * 0.368), "wood_light" if i % 2 else "wood", bevel=0)
    m.box((1.05, 0.2, 2.0), (0, 0.125, 0), "white", bevel=0.05)
    for i in range(4):
        m.box((1.056, 0.14, 0.09), (0, 0.155, -0.55 + i * 0.36), "denim", bevel=0)
        m.box((0.96, 0.2, 0.09), (0, 0.129, -0.55 + i * 0.36), "denim", bevel=0)
    m.ball((0.74, 0.2, 0.44), (0.02, 0.3, -0.72), "tint", sides=10, rings=5, square=0.7, turn=(0, 6, 0))
    # Kołdra skopana w nogi.
    m.ball((1.16, 0.3, 0.85), (0.04, 0.24, 0.58), "can_red", sides=10, rings=5, square=0.6, wobble=0.04, turn=(0, -7, 0))
    for i in range(7):
        x, z = -0.36 + (i * 0.31) % 0.8, 0.34 + (i * 0.23) % 0.5
        m.ball((0.12, 0.03, 0.12), (x, 0.51, z), "yellow_bright" if i % 2 else "pink_bright", sides=5, rings=3)
    m.tube([(0.36 + math.cos(i * 1.57) * 0.045, 0.32 + i * 0.022, -0.3 + math.sin(i * 1.57) * 0.045) for i in range(8)], 0.011, "metal_light", sides=3)
    m.box((0.2, 0.015, 0.18), (-0.25, 0.325, -0.25), "teal", bevel=0, turn=(0, 14, 0))
    m.tube([(-0.62, 0.05, 0.5), (-0.66, 0.05, 0.62), (-0.6, 0.04, 0.74)], [0.05, 0.05, 0.035], "white", sides=5)
