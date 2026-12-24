"""Wózek ze sklepu, którego nikt nie szukał. Rączka jest z tyłu (+Z), od strony gracza.
Części Cans i Scrap gra pokazuje, gdy coś w nim leży."""

import math


def build(m):
    basket = [(0.24, 0.42, 0.36), (0.3, 0.88, 0.43)]
    for wide, y, deep in (basket[0], (0.27, 0.65, 0.395), basket[1]):
        m.tube([(-wide, y, -deep), (wide, y, -deep), (wide, y, deep), (-wide, y, deep)], 0.016, "metal_light", sides=4, closed=True)
    (low_x, low_y, low_z), (top_x, top_y, top_z) = basket
    for i in range(6):
        share = i / 5 * 2 - 1
        for side in (-1, 1):
            m.rod((side * low_x, low_y, share * low_z), (side * top_x, top_y, share * top_z), 0.009, "metal_light", sides=3, caps=False)
    for i in range(1, 4):
        share = i / 2 - 1
        for side in (-1, 1):
            m.rod((share * low_x, low_y, side * low_z), (share * top_x, top_y, side * top_z), 0.009, "metal_light", sides=3, caps=False)
    m.box((0.46, 0.02, 0.7), (0, 0.41, 0), "metal", bevel=0)
    m.box((0.44, 0.02, 0.66), (0, 0.19, 0), "metal", bevel=0)
    for side in (-1, 1):
        m.tube([(side * 0.23, 0.14, -0.34), (side * 0.23, 0.2, 0.3), (side * 0.24, 0.6, 0.42), (side * 0.29, 0.95, 0.6)], 0.02, "metal_light", sides=4)
        m.rod((side * 0.23, 0.14, -0.33), (side * 0.24, 0.42, -0.34), 0.018, "metal_light", sides=4, caps=False)
        for z in (-0.32, 0.3):
            # Jedno kółko ściąga, więc stoi bokiem.
            with m.at((side * 0.23, 0.065, z), (0, 35 if side > 0 and z < 0 else 0, 0)):
                m.cylinder(0.065, 0.045, (0.0225, 0, 0), "black", sides=7, bevel=0, turn=(0, 0, 90))
    m.rod((-0.32, 0.95, 0.6), (0.32, 0.95, 0.6), 0.03, "can_red", sides=6)
    m.part = "Cans"
    colors = ("can_orange", "can_green", "can_red", "can_yellow", "can_blue")
    for i in range(12):
        x, z = -0.16 + (i % 3) * 0.16, -0.27 + (i // 3) * 0.18
        m.lathe([(0.06, 0), (0.06, 0.16)], (x, 0.46 + (i % 2) * 0.12, z), colors[i % 5], sides=6, turn=(20 * (i % 3 - 1), 0, 25 * (i % 2)))
    m.part = "Scrap"
    m.tube([(0.1, 0.6, -0.5), (0.13, 0.8, 0.2), (0.1, 0.86, 0.36)], 0.045, "rust", sides=6)
    m.box((0.28, 0.2, 0.2), (-0.1, 0.62, -0.18), "grey_dark", bevel=0, turn=(0, 14, 5))
    m.tile((0.16, 0.09), (-0.12, 0.72, -0.075), "yellow_bright", turn=(90, 14, 0))
    m.lathe([(0.13, 0), (0.15, 0.18), (0.13, 0.17), (0.1, 0.04)], (-0.08, 0.63, 0.15), "metal_light", sides=8, turn=(12, 0, 10))
