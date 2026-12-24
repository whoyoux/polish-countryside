"""Stara lodówka z uchylonymi drzwiami. W środku tylko światło, i to nie zawsze. Bryła 0,75 na 0,7, wysoka na 1,7."""


def build(m):
    m.box((0.75, 1.62, 0.6), (0, 0.06, -0.04), "white", bevel=0.045)
    m.box((0.66, 0.08, 0.5), (0, 0, -0.04), "grey_dark", bevel=0)
    m.tile((0.62, 1.44), (0, 0.88, 0.263), "sky", tone=0.7, turn=(90, 0, 0))
    for y in (0.5, 0.85, 1.2):
        m.box((0.6, 0.025, 0.03), (0, y, 0.265), "metal_light", bevel=0)
    # Światełko i samotny słoik.
    m.cylinder(0.05, 0.1, (0.15, 0.525, 0.27), "can_orange", sides=6, bevel=0)
    m.cylinder(0.055, 0.03, (0.15, 0.625, 0.27), "gold", sides=6, bevel=0)
    # Drzwi na jednym zawiasie.
    with m.at((-0.37, 0.09, 0.27), (0, -38, 2.5)):
        m.box((0.74, 1.56, 0.085), (0.37, 0, 0.045), "mint", bevel=0.03)
        m.box((0.05, 0.34, 0.07), (0.66, 0.8, 0.11), "metal_light", bevel=0.01)
        m.box((0.24, 0.05, 0.02), (0.2, 1.38, 0.09), "metal_light", bevel=0)
        for x, y, color, turn in ((0.2, 1.1, "yellow_bright", 8), (0.38, 1.02, "can_red", -14), (0.24, 0.86, "pink_bright", 20)):
            m.tile((0.11, 0.11), (x, y, 0.092), color, turn=(90, 0, turn))
    m.box((0.02, 0.5, 0.3), (0.378, 0.1, 0.0), "rust", bevel=0, top=(1, 0.5))
    m.cylinder(0.09, 0.12, (-0.1, 1.68, -0.1), "can_yellow", top=0.12, sides=7, bevel=0)
