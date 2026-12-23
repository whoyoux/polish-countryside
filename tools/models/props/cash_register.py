"""Kasa fiskalna. Przód (+Z) to strona sprzedawcy, a wyświetlacz na nóżce patrzy na klienta.
Paragon jest dłuższy niż zakupy."""

import math


def build(m):
    m.box((0.46, 0.1, 0.44), (0, 0, 0), "grey_dark", bevel=0.015)
    m.box((0.16, 0.02, 0.02), (0, 0.05, 0.22), "metal_light", bevel=0)
    m.box((0.44, 0.13, 0.42), (0, 0.1, -0.005), "beige", bevel=0.025, top=(0.96, 0.8))
    # Klawisze na pochyłym pulpicie.
    with m.at((0.05, 0.215, 0.07), (17, 0, 0)):
        m.box((0.31, 0.02, 0.22), (0, 0, 0), "grey_dark", bevel=0)
        for i in range(5):
            for j in range(4):
                color = "red_bright" if i == 4 and j == 3 else "yellow_bright" if i == 4 else "white"
                m.box((0.044, 0.02, 0.038), (-0.12 + i * 0.06, 0.015, -0.077 + j * 0.052), color, bevel=0)
    # Drukarka i paragon, który wychodzi górą i opada na tył.
    m.box((0.4, 0.13, 0.17), (0, 0.2, -0.12), "beige", bevel=0.025, top=(0.95, 0.75))
    m.box((0.14, 0.02, 0.06), (-0.1, 0.32, -0.11), "grey_dark", bevel=0)
    paper = [(0.325, -0.11), (0.42, -0.13), (0.44, -0.2), (0.34, -0.245), (0.18, -0.255), (0.04, -0.265), (0.012, -0.36), (0.012, -0.5)]
    for (y1, z1), (y2, z2) in zip(paper, paper[1:]):
        with m.at((-0.1, (y1 + y2) / 2, (z1 + z2) / 2)):
            m.box((0.1, 0.006, math.hypot(y2 - y1, z2 - z1) + 0.006), (0, -0.003, 0), "white", bevel=0,
                  turn=(math.degrees(math.atan2(y2 - y1, z1 - z2)), 0, 0))
    # Wyświetlacze: dla pani Magdy i dla klienta.
    m.rod((0.13, 0.28, -0.14), (0.13, 0.48, -0.14), 0.018, "grey_dark", sides=6)
    m.box((0.27, 0.1, 0.06), (0.1, 0.46, -0.14), "beige", bevel=0.015)
    m.part = "LightDisplay"
    m.box((0.21, 0.055, 0.004), (0.1, 0.482, -0.172), "lime", bevel=0)
    m.box((0.21, 0.055, 0.004), (0.1, 0.482, -0.108), "lime", bevel=0)
