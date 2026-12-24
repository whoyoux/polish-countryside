"""Papierowa czapeczka urodzinowa w paski, z pomponem."""

import math


def build(m):
    steps = 5
    for i in range(steps):
        low, high = i / steps, (i + 1) / steps
        m.cylinder(0.17 * (1 - low * 0.94), 0.44 / steps, (0, 0.44 * low, 0), "red_bright" if i % 2 else "yellow_bright", top=0.17 * (1 - high * 0.94), sides=12, bevel=0)
    m.ball((0.13, 0.13, 0.13), (0, 0.41, 0), "pink_bright", sides=7, rings=5, wobble=0.012)
    for i in range(9):
        a = math.tau * i / 9
        m.ball((0.07, 0.05, 0.07), (math.sin(a) * 0.17, 0, math.cos(a) * 0.17), "white", sides=5, rings=4)
