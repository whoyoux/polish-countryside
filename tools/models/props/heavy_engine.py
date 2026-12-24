"""Silnik od maszyny, której nikt już nie pamięta. Waży tyle, co wspomnienia."""


def build(m):
    m.box((0.95, 0.12, 0.5), (0, 0, 0), "wood", bevel=0.02)
    m.box((0.8, 0.45, 0.42), (0, 0.12, 0), "metal_dark", bevel=0.03)
    m.box((0.74, 0.14, 0.3), (0, 0.57, 0), "rust", bevel=0.03)
    for i in range(4):
        m.cylinder(0.05, 0.1, (-0.27 + i * 0.18, 0.7, 0), "metal", sides=8, bevel=0)
        m.tube([(-0.27 + i * 0.18, 0.5, 0.2), (-0.27 + i * 0.18, 0.47, 0.3), (-0.27 + i * 0.18, 0.36, 0.32)], 0.035, "rust", sides=5)
    m.cylinder(0.21, 0.08, (0.4, 0.34, 0), "metal", sides=14, bevel=0.01, turn=(0, 0, -90))
    m.cylinder(0.11, 0.06, (-0.4, 0.42, 0.05), "metal", sides=10, bevel=0.01, turn=(0, 0, 90))
    m.rod((-0.36, 0.36, 0.32), (0.36, 0.36, 0.32), 0.05, "rust", sides=6)
