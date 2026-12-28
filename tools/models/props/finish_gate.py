"""Brama mety z prześcieradła między dwoma słupkami, w poprzek drogi (wzdłuż X). Napis gra kładzie w (0, 3.2, 0.05) i z tyłu."""


def build(m):
    for side in (-1, 1):
        m.box((0.14, 3.6, 0.14), (side * 3.6, 0, 0), "wood", bevel=0.02)
        m.ball((0.24, 0.2, 0.24), (side * 3.6, 3.55, 0), "can_red", sides=7, rings=5)
        m.lathe([(0.24, 0), (0.42, 0.04), (0.42, 0.2), (0.24, 0.22)], (side * 3.6, 0, 0), "black", sides=10)
        for y in (2.95, 3.42):
            m.rod((side * 3.6, y + 0.03, 0), (side * 3.4, y, 0), 0.02, "straw", sides=4)
    m.box((6.9, 0.6, 0.05), (0, 2.88, 0), "white", bevel=0)
    for y in (2.86, 3.42):
        m.box((6.94, 0.07, 0.07), (0, y, 0), "can_red", bevel=0)
    for i in range(12):
        x = -3.16 + i * 0.575
        m.prism([(-0.13, 0), (0.13, 0), (0, -0.24)], 0.02, (x, 2.87, 0), ("can_red", "yellow_bright", "white", "can_blue")[i % 4])
