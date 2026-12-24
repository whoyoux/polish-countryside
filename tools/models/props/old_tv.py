"""Telewizor w drewnianej skrzyni na taborecie: serwetka, szklana ryba i antena z wieszaka."""

import math


def build(m):
    # Taboret.
    m.box((0.62, 0.05, 0.5), (0, 0.42, 0), "wood_light", bevel=0.012)
    for x in (-0.24, 0.24):
        for z in (-0.18, 0.18):
            m.box((0.06, 0.43, 0.06), (x, 0, z), "wood", bevel=0)
    with m.at((0, 0.47, 0)):
        for x in (-0.3, 0.3):
            m.box((0.05, 0.05, 0.34), (x, 0, 0), "black", bevel=0)
        m.box((0.86, 0.6, 0.44), (0, 0.05, 0), "crust", bevel=0.025)
        m.box((0.5, 0.42, 0.14), (-0.05, 0.12, -0.28), "wood_dark", bevel=0)
        m.box((0.62, 0.5, 0.03), (-0.09, 0.1, 0.215), "cream", bevel=0.01)
        m.ball((0.54, 0.42, 0.09), (-0.09, 0.14, 0.225), "navy", sides=8, rings=5, square=0.75)
        # Śnieg na ekranie wieczorem, choć kabla nie ma.
        m.part = "LightScreen"
        m.tile((0.42, 0.32), (-0.09, 0.35, 0.274), "sky", tone=0.7, turn=(90, 0, 0))
        m.part = "Body"
        for y, color in ((0.5, "gold"), (0.38, "gold")):
            m.cylinder(0.045, 0.04, (0.33, y, 0.215), color, sides=8, bevel=0, turn=(90, 0, 0))
        for i in range(4):
            m.box((0.12, 0.015, 0.01), (0.33, 0.14 + i * 0.04, 0.222), "black", bevel=0)
        # Serwetka na rogu.
        m.box((0.36, 0.012, 0.36), (-0.18, 0.652, 0.04), "tint", bevel=0, turn=(0, 45, 0))
        m.flat([(-0.17, 0), (0.17, 0), (0, -0.16)], (-0.18, 0.655, 0.228), "tint")
        fish(m, (-0.2, 0.67, 0.02))
        for side in (-1, 1):
            m.rod((0.24, 0.65, -0.05), (0.24 + side * 0.28, 1.15, -0.1), 0.012, "metal_light", sides=4)
        m.ball((0.12, 0.08, 0.12), (0.24, 0.63, -0.05), "black", sides=6, rings=3)


def fish(m, pos):
    with m.at(pos, (0, 12, 0)):
        m.cylinder(0.07, 0.03, (0, 0, 0), "can_blue", sides=7, bevel=0)
        m.tube([(-0.13, 0.08, 0), (0.0, 0.1, 0), (0.12, 0.2, 0), (0.15, 0.3, 0)], [0.045, 0.08, 0.05, 0.02], "can_orange", sides=6)
        m.prism([(0, 0), (0.12, 0.05), (0.09, 0.16), (0.02, 0.08), (-0.08, 0.14), (-0.07, 0.03)], 0.03, (0.14, 0.27, 0), "can_red")
        m.prism([(-0.07, 0), (0.05, 0), (0.03, 0.1)], 0.02, (0.02, 0.17, 0), "can_red")
        m.ball((0.03, 0.03, 0.12), (-0.09, 0.11, 0), "white", sides=5, rings=3)
