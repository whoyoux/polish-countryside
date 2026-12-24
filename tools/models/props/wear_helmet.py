"""Kask budowlany. Budowa skończyła się w 1994, kask został."""

import people


def build(m):
    base = 1.8
    m.loft([(height - base, wide, deep, shift) for height, wide, deep, shift in
            (people.skull(1.8, 0.07), people.skull(1.88, 0.1), (2.0, 0.5, 0.46, -0.01), (2.14, 0.4, 0.37, -0.02), (2.23, 0.24, 0.22, -0.02), (2.26, 0, 0, -0.02))],
           (0, 0, 0), "yellow_bright", sides=16, square=0.25)
    m.loft([(0, 0.53, 0.5, 0), (0.04, 0.62, 0.62, 0.05), (0.075, 0.55, 0.52, 0)], (0, 0, 0), "yellow_bright", sides=16, square=0.2)
    for x in (-0.13, 0, 0.13):
        m.tube([(x, 0.17, 0.47), (x, 0.33, 0.37), (x, 0.44, 0.18), (x, 0.47, -0.02), (x, 0.42, -0.24), (x, 0.28, -0.42)], 0.028, "yellow_bright", sides=5)
    m.box((0.26, 0.14, 0.03), (0, 0.1, 0.52), "white", bevel=0, turn=(-14, 0, 0))
    m.box((0.18, 0.04, 0.035), (0, 0.15, 0.525), "can_red", bevel=0, turn=(-14, 0, 0))
