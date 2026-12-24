"""Studnia z daszkiem. Woda jest, ale nikt nie sprawdzał, od kiedy."""


def build(m):
    m.lathe([(0.62, 0), (0.6, 0.75), (0.46, 0.75), (0.46, 0.45), (0, 0.45)], (0, 0, 0), "stone", sides=10)
    m.lathe([(0.67, 0.72), (0.67, 0.82), (0.44, 0.82), (0.44, 0.72)], (0, 0, 0), "concrete", sides=10, caps=False)
    m.cylinder(0.45, 0.01, (0, 0.5, 0), "navy", sides=10, bevel=0)
    for side in (-1, 1):
        m.box((0.1, 1.95, 0.1), (side * 0.58, 0, 0), "wood_dark", bevel=0)
    for side in (-1, 1):
        with m.at((0, 2.22, 0), (side * 38, 0, 0)):
            m.box((1.5, 0.05, 0.75), (0, -0.03, side * 0.35), "roof_red", bevel=0)
    m.rod((-0.7, 1.45, 0), (0.78, 1.45, 0), 0.07, "wood", sides=7)
    m.tube([(0.78, 1.45, 0), (0.78, 1.2, 0), (0.98, 1.2, 0)], 0.022, "metal_dark", sides=4)
    m.rod((0.06, 1.45, 0.07), (0.06, 1.02, 0.07), 0.012, "straw", sides=3, caps=False)
    m.lathe([(0.1, 0), (0.14, 0.24), (0.12, 0.24), (0.09, 0.04)], (0.06, 0.78, 0.07), "metal_light", sides=8)
