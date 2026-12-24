"""Przyczepa rolnicza z krzywą burtą i sianem, które miało być zwiezione w lipcu. Dyszel jest od +Z."""


def build(m):
    m.box((1.5, 0.12, 2.8), (0, 0.55, 0), "metal_dark", bevel=0)
    for i in range(5):
        m.box((0.33, 0.04, 2.9), (-0.7 + i * 0.35, 0.67, 0), "wood_grey" if i % 2 else "wood", bevel=0)
    for side in (-1, 1):
        for i in range(2):
            m.box((0.05, 0.2, 2.9), (side * 0.88, 0.71 + i * 0.22, 0), "green" if side < 0 or i == 0 else "wood_light", bevel=0, turn=(1.5 * i * side, 0, 0))
        for z in (-1.3, 0, 1.3):
            m.box((0.05, 0.48, 0.07), (side * 0.92, 0.68, z), "metal", bevel=0)
        for z in (-0.8, 0.8):
            m.cylinder(0.34, 0.2, (side * 0.62, 0.34, z), "black", sides=10, bevel=0, turn=(0, 0, -90 * side))
            m.cylinder(0.18, 0.03, (side * 0.82, 0.34, z), "yellow", sides=7, bevel=0, turn=(0, 0, -90 * side))
    for z in (-1.46, 1.46):
        m.box((1.75, 0.42, 0.05), (0, 0.71, z), "green", bevel=0)
    for side in (-1, 1):
        m.rod((side * 0.5, 0.5, 1.4), (0, 0.42, 2.3), 0.035, "metal_dark", sides=5)
    m.lathe([(0.05, 0), (0.09, 0), (0.09, 0.03), (0.05, 0.03)], (0, 0.4, 2.36), "metal_dark", sides=7, caps=False)
    m.ball((1.6, 0.8, 2.2), (0.03, 0.55, -0.25), "straw", sides=9, rings=5, wobble=0.09, square=0.35)
    m.rod((0.3, 1.15, -0.2), (0.75, 2.0, -0.5), 0.02, "wood_light", sides=5)
