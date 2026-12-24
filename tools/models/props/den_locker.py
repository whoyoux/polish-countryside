"""Dwie szafki BHP z zakładu, którego już nie ma. Napis na lewych drzwiach dokłada gra, na wysokości 1,05."""


def build(m):
    for x in (-0.45, 0.45):
        m.box((0.88, 1.44, 0.5), (x, 0.06, 0), "teal", bevel=0.02)
        for foot in (-0.34, 0.34):
            m.box((0.1, 0.08, 0.42), (x + foot, 0, 0), "grey_dark", bevel=0)
        lean = 0 if x < 0 else -4
        with m.at((x + 0.39, 0.1, 0.25), (0, lean, 0)):
            m.box((0.79, 1.34, 0.025), (-0.395, 0, 0.0), "mint", bevel=0.008)
            for i in range(3):
                m.box((0.42, 0.025, 0.02), (-0.4, 1.12 + i * 0.07, 0.008), "black", bevel=0)
        m.box((0.05, 0.18, 0.05), (x + 0.28, 0.72, 0.28), "metal_light", bevel=0)
    # Kłódka, naklejki, wgniecenie i to, co nie weszło do środka.
    m.box((0.1, 0.1, 0.04), (-0.17, 0.62, 0.3), "gold", bevel=0.008)
    m.tube([(-0.205, 0.71, 0.3), (-0.2, 0.78, 0.3), (-0.14, 0.78, 0.3), (-0.135, 0.71, 0.3)], 0.012, "metal_light", sides=4)
    m.cylinder(0.09, 0.012, (0.3, 0.95, 0.262), "yellow_bright", sides=9, bevel=0, turn=(90, 0, 0))
    m.tile((0.22, 0.15), (0.55, 0.45, 0.275), "can_red", turn=(90, 0, 11))
    m.box((0.2, 0.26, 0.012), (-0.62, 0.32, 0.262), "white", bevel=0, turn=(0, 0, -5))
    m.box((0.62, 0.3, 0.4), (-0.42, 1.5, -0.02), "wood_light", bevel=0.012, turn=(0, 8, 0))
    m.box((0.1, 0.302, 0.41), (-0.42, 1.5, -0.02), "cream", bevel=0, turn=(0, 8, 0))
    m.lathe([(0.17, 0), (0.19, 0.03), (0.15, 0.14), (0, 0.19)], (0.4, 1.5, 0.02), "can_orange", sides=9)
    m.box((0.3, 0.02, 0.16), (0.4, 1.51, 0.17), "can_orange", bevel=0)
