"""Regał na pieczywo z daszkiem w paski. Dwie półki, ich wierzch jest na 0.66 i 1.26. Pod spodem worek z mąką."""

import parts


def build(m):
    for x in (-1.2, 1.2):
        for z in (-0.25, 0.27):
            m.box((0.07, 1.95 if z < 0 else 1.75, 0.07), (x, 0, z), "wood", bevel=0)
        m.box((0.05, 0.06, 0.5), (x, 0.3, 0.01), "wood", bevel=0)
    m.box((2.36, 1.3, 0.03), (0, 0.62, -0.28), "wood_light", bevel=0)
    for y in (0.6, 1.2):
        m.box((2.4, 0.06, 0.58), (0, y, 0), "wood_light", bevel=0.012)
        m.box((2.4, 0.1, 0.03), (0, y, 0.29), "wood", bevel=0.01)
    m.box((2.44, 0.06, 0.4), (0, 0.22, 0), "wood", bevel=0.012)
    parts.awning(m, (0, 1.98, -0.26), 2.6, 0.2, 0.62, colors=("yellow_bright", "white"), stripes=9, drop_size=0.6, arms=False)
    m.box((2.5, 0.3, 0.04), (0, 1.94, -0.27), "wood_dark", bevel=0.012)
    m.ball((0.5, 0.36, 0.36), (-0.7, 0.27, 0), "white", sides=8, rings=5, wobble=0.05)
    m.cylinder(0.07, 0.1, (-0.7, 0.59, 0), "white", top=0.1, sides=6, bevel=0)
    # Kosz na resztki dla kur.
    m.cylinder(0.2, 0.26, (0.6, 0.28, 0), "straw", top=0.25, sides=9, bevel=0)
    m.cylinder(0.26, 0.04, (0.6, 0.52, 0), "wood_light", sides=9, bevel=0)
