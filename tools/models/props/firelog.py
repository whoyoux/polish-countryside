"""Kloc drewna do porąbania, leży wzdłuż Z."""


def build(m):
    with m.at((0, 0.13, -0.25), (90, 0, 0)):
        m.cylinder(0.13, 0.5, (0, 0, 0), "bark", sides=8, bevel=0)
        for y, side in ((0.502, 1), (-0.002, -1)):
            m.cylinder(0.11, 0.004, (0, y - 0.002, 0), "wood_light", sides=8, bevel=0)
            m.cylinder(0.05, 0.007, (0, y - 0.0035, 0), "wood", sides=6, bevel=0)
    m.box((0.06, 0.07, 0.05), (0.08, 0.2, 0.06), "bark", bevel=0, turn=(0, 0, -30))
