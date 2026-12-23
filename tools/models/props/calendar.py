"""Kalendarz ścienny z widokiem na pole i chatę. Czerwone okienko zostało na zeszłym miesiącu. Tył jest na z = 0."""


def build(m):
    m.box((0.5, 0.8, 0.012), (0, 0, 0.006), "white", bevel=0)
    # Obrazek: niebo, pole, chata i słońce.
    m.box((0.46, 0.38, 0.006), (0, 0.4, 0.013), "sky", bevel=0)
    m.box((0.46, 0.15, 0.006), (0, 0.4, 0.016), "leaves", bevel=0)
    m.prism([(-0.23, 0), (0.23, 0), (0.23, 0.05), (0.02, 0.1), (-0.23, 0.07)], 0.006, (0, 0.4, 0.02), "straw")
    m.box((0.13, 0.08, 0.006), (0.08, 0.49, 0.023), "white", bevel=0)
    m.prism([(-0.09, 0), (0.09, 0), (0.05, 0.075), (-0.05, 0.075)], 0.006, (0.08, 0.565, 0.025), "roof_red")
    m.cylinder(0.04, 0.006, (-0.13, 0.69, 0.014), "yellow_bright", sides=10, bevel=0, turn=(90, 0, 0))
    m.prism([(-0.03, 0), (0.03, 0), (0, 0.16)], 0.006, (-0.09, 0.46, 0.024), "leaves_dark")
    m.prism([(-0.035, 0), (0.035, 0), (0, 0.2)], 0.006, (-0.165, 0.45, 0.025), "leaves_dark")
    # Kartka z dniami: niedziele na czerwono.
    m.box((0.46, 0.05, 0.006), (0, 0.325, 0.013), "red", bevel=0)
    for row in range(5):
        for day in range(7):
            m.tile((0.04, 0.03), (-0.192 + day * 0.064, 0.28 - row * 0.056, 0.0135), "red_bright" if day == 6 else "metal", tone=0.6, turn=(90, 0, 0))
    m.box((0.062, 0.008, 0.008), (0.0, 0.245, 0.017), "red_bright", bevel=0)
    m.box((0.062, 0.008, 0.008), (0.0, 0.19, 0.017), "red_bright", bevel=0)
    for x in (-0.031, 0.031):
        m.box((0.008, 0.062, 0.008), (x, 0.19, 0.017), "red_bright", bevel=0)
    m.box((0.5, 0.03, 0.02), (0, 0.785, 0.01), "metal_dark", bevel=0)
    m.rod((-0.12, 0.81, 0.01), (0, 0.88, 0.01), 0.005, "wood_light", sides=3)
    m.rod((0.12, 0.81, 0.01), (0, 0.88, 0.01), 0.005, "wood_light", sides=3)
    m.cylinder(0.014, 0.03, (0, 0.88, 0), "metal_light", sides=6, bevel=0, turn=(90, 0, 0))
