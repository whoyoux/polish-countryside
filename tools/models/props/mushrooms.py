"""Kępka trzech grzybów. Kapelusze to osobna część `Caps` z koloru `tint`, bo gra maluje je na kolor gatunku."""


def build(m):
    for x, z, size, lean in ((0, 0, 1.0, 4), (0.17, 0.06, 0.7, -10), (-0.1, 0.14, 0.55, 12)):
        with m.at((x, 0, z), (0, 0, lean)):
            m.lathe([(0.048 * size, 0), (0.034 * size, 0.07 * size), (0.03 * size, 0.18 * size)], (0, 0, 0), "white", sides=7)
            m.part = "Caps"
            m.lathe([(0.03 * size, 0.15 * size), (0.125 * size, 0.145 * size), (0.13 * size, 0.17 * size), (0.09 * size, 0.225 * size), (0.0, 0.25 * size)], (0, 0, 0), "tint", sides=9)
            m.part = "Body"
