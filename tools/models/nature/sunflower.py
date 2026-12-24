"""Słonecznik przy altance. Patrzy na sąsiada, a nie na słońce."""

import math


def build(m):
    m.tube([(0, 0, 0), (0.03, 0.7, -0.02), (0.02, 1.35, 0.0), (0, 1.55, 0.07)], [0.04, 0.032, 0.028, 0.03], "green", sides=5)
    for y, turn in ((0.4, 20), (0.7, 150), (1.0, 265)):
        with m.at((0.02, y, 0), (0, turn, 0)):
            m.prism([(0, -0.02), (0.18, 0.05), (0.38, -0.02), (0.18, -0.1)], 0.025, (0, 0, 0), "grass", turn=(50, 0, 0))
    with m.at((0, 1.58, 0.1), (70, 0, 0)):
        for i in range(9):
            angle = i / 9 * math.tau
            with m.at((0, 0, 0), (0, math.degrees(angle), 0)):
                m.prism([(-0.065, 0.12), (0.065, 0.12), (0.04, 0.27), (0, 0.31), (-0.04, 0.27)], 0.025, (0, 0, 0), "yellow_bright", turn=(90, 0, 0))
        m.lathe([(0.12, -0.03), (0.16, 0), (0.13, 0.05), (0, 0.06)], (0, 0, 0), "wood_dark", sides=9)
