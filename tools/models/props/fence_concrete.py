"""Dwa metry płotu z betonowych płyt w kółka, z katalogu z 1994 roku."""

import math


def build(m):
    for x in (-1, 1):
        m.box((0.17, 1.12, 0.17), (x, 0, 0), "concrete", bevel=0.02)
        m.box((0.23, 0.07, 0.23), (x, 1.1, 0), "stone", bevel=0, top=(0.5, 0.5))
    m.box((1.86, 0.52, 0.08), (0, 0, 0), "concrete", bevel=0)
    for side in (-1, 1):
        for i in range(3):
            m.tile((0.5, 0.3), (-0.6 + i * 0.6, 0.27, side * 0.045), "stone", tone=0.5, turn=(90 * side, 0, 0))
    # Górna płyta: ażurowe kółka między dwiema listwami.
    for y in (0.52, 0.94):
        m.box((1.86, 0.08, 0.08), (0, y, 0), "concrete", bevel=0)
    for i in range(5):
        x = -0.74 + i * 0.37
        points = [(x + math.cos(a) * 0.15, 0.77 + math.sin(a) * 0.15, 0) for a in (k / 8 * math.tau for k in range(8))]
        m.tube(points, 0.034, "concrete", sides=4, closed=True)
