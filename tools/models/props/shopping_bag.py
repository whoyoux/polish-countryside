"""Reklamówka pełna puszek do skupu. Jedna już wypadła obok."""

import goods


def build(m):
    m.loft([(0, 0.13, 0.09, 0), (0.05, 0.18, 0.13, 0), (0.2, 0.19, 0.135, 0), (0.32, 0.16, 0.1, 0), (0.38, 0.17, 0.11, 0)],
           (0, 0, 0), "plastic_bag", sides=10, square=0.35)
    m.prism(goods.round_shape(0.075, 10), 0.03, (0, 0.165, 0.125), "can_red")
    m.cylinder(0.12, 0.01, (0, 0.378, 0), "grey_dark", sides=8, bevel=0)
    for side in (-1, 1):
        m.tube([(-0.09, 0.36, side * 0.1), (-0.07, 0.48, side * 0.05), (0, 0.53, side * 0.03), (0.07, 0.48, side * 0.05), (0.09, 0.36, side * 0.1)],
               0.014, "plastic_bag", sides=4)
    for x, z, color, lean in ((-0.07, 0.01, "can_orange", 14), (0.06, -0.03, "can_blue", -18), (0.02, 0.03, "can_green", 3)):
        with m.at((x, 0.3, z), (lean, 0, lean)):
            m.cylinder(0.05, 0.15, (0, 0, 0), color, sides=8, bevel=0)
            m.cylinder(0.05, 0.012, (0, 0.15, 0), "metal_light", top=0.04, sides=8, bevel=0)
