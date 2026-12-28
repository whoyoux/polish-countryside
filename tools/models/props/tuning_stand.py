"""Stragan z częściami do wózka: puszka smaru, kłódka i kosz. Leżą na x = -0,55, 0 i 0,55, blat jest na 0,8. Szyld gra pisze na (0, 0.62, 0.3)."""


def build(m):
    m.box((1.9, 0.07, 0.6), (0, 0.73, 0), "wood_light", bevel=0.015)
    for x in (-0.8, 0.8):
        m.box((0.09, 0.73, 0.48), (x, 0, 0), "wood", bevel=0.012)
    m.box((1.5, 0.26, 0.04), (0, 0.44, 0.26), "wood_dark", bevel=0.01)
    m.box((1.6, 0.05, 0.4), (0, 0.14, -0.03), "wood", bevel=0)
    m.lathe([(0.2, 0), (0.24, 0.05), (0.2, 0.1), (0.1, 0.05)], (-0.35, 0.19, 0), "black", sides=9)
    # Smar z zaciekiem i szmatką.
    m.lathe([(0.1, 0), (0.105, 0.02), (0.105, 0.17), (0.095, 0.19)], (-0.55, 0.8, 0), "can_green", sides=10)
    m.cylinder(0.107, 0.06, (-0.55, 0.86, 0), "yellow_bright", sides=10, bevel=0)
    m.ball((0.15, 0.07, 0.15), (-0.55, 0.96, 0), "mustard_dark", sides=8, rings=4)
    m.box((0.24, 0.015, 0.2), (-0.32, 0.8, 0.1), "can_red", bevel=0, turn=(0, 24, 0))
    # Kłódka większa niż wózek na to zasługuje.
    m.box((0.21, 0.18, 0.09), (0, 0.8, 0), "gold", bevel=0.02)
    m.tube([(-0.065, 0.97, 0), (-0.065, 1.05, 0), (0, 1.1, 0), (0.065, 1.05, 0), (0.065, 0.97, 0)], 0.02, "metal_light", sides=6)
    m.cylinder(0.025, 0.01, (0, 0.89, 0.045), "black", sides=6, bevel=0, turn=(90, 0, 0))
    # Kosz z prętów.
    for y, half in ((0.82, 0.16), (0.93, 0.18), (1.04, 0.2)):
        m.tube([(0.55 - half, y, -half), (0.55 + half, y, -half), (0.55 + half, y, half), (0.55 - half, y, half)], 0.014 if y < 1 else 0.02, "metal_light", sides=4, closed=True)
    for i in range(3):
        at = -0.16 + i * 0.16
        for x, z in ((at, -0.17), (at, 0.17), (-0.17, at), (0.17, at)):
            m.rod((0.55 + x, 0.81, z), (0.55 + x * 1.18, 1.04, z * 1.18), 0.01, "metal_light", sides=3, caps=False)
