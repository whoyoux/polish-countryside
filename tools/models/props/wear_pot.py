"""Emaliowany garnek do góry dnem. Trochę po rosole."""

import math


def build(m):
    m.lathe([(0.585, 0), (0.6, 0.02), (0.6, 0.05), (0.56, 0.06), (0.545, 0.38), (0.5, 0.44), (0.0, 0.45)], (0, 0, 0), "red_bright", sides=18)
    m.lathe([(0.605, 0.0), (0.612, 0.025), (0.605, 0.05)], (0, 0, 0), "black", sides=18, caps=False)
    for side in (1, -1):
        m.tube([(side * 0.55, 0.12, -0.13), (side * 0.68, 0.13, -0.11), (side * 0.72, 0.13, 0), (side * 0.68, 0.13, 0.11), (side * 0.55, 0.12, 0.13)], 0.028, "black", sides=5)
    # Obita emalia i kropki, jakie miała każda babcia.
    for i in range(9):
        angle = i / 9 * math.tau + 0.2
        with m.at((math.sin(angle) * 0.553, 0.22 + (i % 2) * 0.09, math.cos(angle) * 0.553), (0, math.degrees(angle), 0)):
            m.box((0.07, 0.07, 0.02), (0, 0, 0), "black" if i == 4 else "white", bevel=0)
