"""Furtka ze sztachet. Zawiasy są na x = 0, skrzydło idzie w +X."""


def build(m):
    for y in (0.26, 0.74):
        m.box((1.1, 0.1, 0.05), (0.57, y, 0), "wood", bevel=0)
    m.rod((0.08, 0.3, 0), (1.06, 0.78, 0), 0.04, "wood", sides=4)
    for i in range(4):
        high = 0.86 + (0.1 if i in (1, 2) else 0)
        m.prism([(-0.09, 0), (0.09, 0), (0.09, high - 0.08), (0, high), (-0.09, high - 0.08)], 0.05, (0.16 + i * 0.28, 0.02, 0.05), "wood_light")
    m.box((0.06, 0.12, 0.12), (1.06, 0.68, 0.03), "metal_dark", bevel=0)
