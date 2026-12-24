"""Reklamówka niesiona w ręce, otwarta od góry. Puszki dokłada gra, tyle, ile naprawdę jest w środku.

Uchwyty schodzą się w (0, 0.72, 0), a otwór jest na wysokości 0.46.
"""

import goods


def build(m):
    m.loft([(0, 0.15, 0.1, 0), (0.06, 0.21, 0.15, 0), (0.24, 0.225, 0.16, 0), (0.38, 0.19, 0.135, 0), (0.46, 0.205, 0.15, 0)],
           (0, 0, 0), "plastic_bag", sides=12, square=0.35, caps=False)
    m.loft([(0.46, 0.205, 0.15, 0), (0.4, 0.18, 0.125, 0), (0.34, 0.19, 0.13, 0)], (0, 0, 0), "wall_grey", sides=12, square=0.35, caps=False)
    m.loft([(0.33, 0.17, 0.115, 0), (0.34, 0.17, 0.115, 0)], (0, 0, 0), "grey_dark", sides=12, square=0.35)
    m.loft([(0, 0.145, 0.095, 0), (0.01, 0.145, 0.095, 0)], (0, 0, 0), "plastic_bag", sides=12, square=0.35)
    for side in (-1, 1):
        with m.at((0, 0, 0), (0, 90 - side * 90, 0)):
            m.prism(goods.round_shape(0.085, 12), 0.02, (0, 0.21, 0.152), "can_red")
            m.prism(goods.round_shape(0.05, 10), 0.02, (0, 0.21, 0.158), "white")
        m.tube([(-0.12, 0.45, side * 0.13), (-0.1, 0.58, side * 0.07), (-0.05, 0.7, side * 0.015), (0.05, 0.7, side * 0.015), (0.1, 0.58, side * 0.07),
                (0.12, 0.45, side * 0.13)], 0.02, "plastic_bag", sides=5)
