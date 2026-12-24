"""Koza z rurą przez dach. Na blacie patelnia, w drzwiczkach żar."""


def build(m):
    for x in (-0.3, 0.3):
        for z in (-0.2, 0.2):
            m.rod((x * 1.12, 0, z * 1.12), (x, 0.22, z), 0.035, "black", sides=5)
    m.box((0.8, 0.58, 0.6), (0, 0.2, 0), "grey_dark", bevel=0.035)
    m.box((0.88, 0.06, 0.68), (0, 0.78, 0), "asphalt", bevel=0.015)
    m.part = "LightEmbers"
    m.tile((0.34, 0.24), (0, 0.47, 0.303), "can_orange", tone=0.8, turn=(90, 0, 0))
    m.part = "Body"
    # Drzwiczki z kratką, przez którą widać żar.
    for x in (-0.21, 0.21):
        m.box((0.07, 0.38, 0.05), (x, 0.29, 0.31), "asphalt", bevel=0)
    for y in (0.29, 0.6):
        m.box((0.46, 0.07, 0.05), (0, y, 0.31), "asphalt", bevel=0)
    for x in (-0.09, 0.0, 0.09):
        m.box((0.03, 0.26, 0.03), (x, 0.35, 0.315), "black", bevel=0)
    m.box((0.1, 0.04, 0.07), (0.25, 0.47, 0.35), "metal_light", bevel=0)
    m.box((0.4, 0.05, 0.12), (0, 0.21, 0.32), "black", bevel=0)
    # Rura z kolankiem i obejmą.
    m.rod((-0.25, 0.82, -0.15), (-0.25, 2.62, -0.15), 0.075, "asphalt", sides=8)
    for y in (1.0, 1.62, 2.2):
        m.cylinder(0.09, 0.06, (-0.25, y, -0.15), "metal", sides=8, bevel=0)
    m.lathe([(0.17, 0), (0.12, 0.1), (0, 0.12)], (-0.25, 2.7, -0.15), "rust", sides=8)
    m.rod((-0.25, 2.6, -0.15), (-0.25, 2.72, -0.15), 0.02, "metal", sides=4)
    m.lathe([(0.15, 0), (0.19, 0.05), (0.17, 0.05), (0.14, 0.02)], (0.17, 0.84, 0.06), "black", sides=10)
    m.box((0.28, 0.025, 0.05), (0.42, 0.87, 0.12), "wood", bevel=0, turn=(0, -14, 0))
    m.tube([(0.1, 0.88, 0.02), (0.18, 0.88, 0.1), (0.26, 0.89, 0.06)], [0.025, 0.035, 0.025], "sausage", sides=5)
    # Czajnik i polana na podłodze.
    m.lathe([(0.12, 0), (0.13, 0.05), (0.09, 0.14), (0.03, 0.17)], (-0.24, 0.84, 0.14), "can_red", sides=8)
    for x, y in ((-0.62, 0.07), (-0.77, 0.07), (-0.695, 0.19)):
        m.rod((x, y, -0.2), (x, y, 0.2), 0.07, "bark", sides=6)
