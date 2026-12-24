"""Dwa metry płotu ze sztachet. Środek na x = 0, słupki na obu końcach. Jedna sztacheta wisi na jednym gwoździu."""


def build(m):
    for x in (-1, 1):
        m.box((0.13, 1.08, 0.13), (x, 0, -0.04), "wood_dark", bevel=0, top=(0.8, 0.8))
    for y in (0.24, 0.72):
        m.box((2.0, 0.1, 0.06), (0, y, 0), "wood", bevel=0)
    for i, (high, lean, color) in enumerate(((0.96, 0, "wood_light"), (1.0, 1.5, "wood"), (0.93, -1, "wood_light"), (0.98, 7, "wood_grey"), (0.95, 0, "wood_light"))):
        x = -0.76 + i * 0.38
        m.prism([(-0.09, 0), (0.09, 0), (0.09, high - 0.1), (0, high), (-0.09, high - 0.1)], 0.05, (x, 0.05, 0.055), color, turn=(0, 0, lean))
