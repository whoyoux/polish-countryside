"""Dwa słupki i sznur trójkątnych chorągiewek nad drogą. Słupki stoją przy x = -3 i x = 3."""

import math


def build(m):
    for x in (-3, 3):
        m.cylinder(0.055, 3.5, (x, 0, 0), "wood", top=0.045, sides=7, bevel=0)
        m.box((0.3, 0.16, 0.3), (x, 0, 0), "concrete", bevel=0.02)
        m.ball((0.15, 0.15, 0.15), (x, 3.46, 0), "red", sides=7, rings=5)

    def rope(t):
        return -3 + 6 * t, 3.42 - math.sin(math.pi * t) * 0.55

    points = [(*rope(i / 12), 0) for i in range(13)]
    m.tube(points, 0.014, "white", sides=3)
    for i in range(15):
        t = (i + 0.5) / 15
        x, y = rope(t)
        slope = math.degrees(math.atan2(-math.cos(math.pi * t) * math.pi * 0.55, 6))
        m.prism([(-0.13, 0), (0.13, 0), (0, -0.34)], 0.012, (x, y, 0), ("red", "white", "yellow_bright")[i % 3], turn=(0, 0, slope))
