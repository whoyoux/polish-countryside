"""Buda Burka: zbita z tego, co zostało po remoncie, z krzywym dachem, miską i kością."""

EAVES = 0.66
RIDGE = 1.12


def build(m):
    # Skrzynia na dwóch belkach. Przód to otwór między słupkami.
    for x in (-0.42, 0.42):
        m.box((0.14, 0.08, 1.24), (x, 0, 0), "wood_dark", bevel=0)
    m.box((1.08, 0.06, 1.2), (0, 0.07, 0), "wood_dark", bevel=0)
    with m.shade(0.1, EAVES):
        # Deski na bokach, każda trochę inna, a jedna z innego kompletu.
        for side in (-1, 1):
            for i, (color, shift) in enumerate((("wood", 0), ("wood_light", 0.008))):
                m.box((0.06, 0.26, 1.2), (side * (0.52 + shift), 0.12 + i * 0.265, 0), "mint" if side > 0 and i == 1 else color, bevel=0.012)
        m.box((1.0, 0.55, 0.05), (0, 0.12, -0.57), "wood", bevel=0)
        for x, wide in ((-0.44, 0.24), (0.44, 0.24)):
            m.box((wide, 0.55, 0.06), (x, 0.12, 0.585), "wood_light" if x > 0 else "wood", bevel=0)
    # Szczyty i nadproże. Otwór jest ciemny w środku.
    for z in (-0.57, 0.58):
        m.prism([(-0.52, 0), (0.52, 0), (0, RIDGE - EAVES - 0.07)], 0.06, (0, EAVES, z), "wood_light" if z > 0 else "wood")
    m.box((1.0, 0.54, 0.02), (0, 0.12, 0.2), "black", bevel=0)
    m.box((0.62, 0.04, 0.7), (0, 0.12, 0.28), "straw", bevel=0)
    # Próg wygryziony na środku.
    for x, turn in ((-0.17, -5), (0.17, 4)):
        m.box((0.34, 0.1, 0.07), (x, 0.1, 0.6), "wood_dark", bevel=0, turn=(0, 0, turn))
    # Dach z papy na deskach, prawa połać zjechała.
    for side, drop, turn in ((-1, 0.0, 0), (1, 0.03, 2.5)):
        with m.at((0, RIDGE - drop, 0), (0, turn, side * -36)):
            m.box((0.82, 0.06, 1.46), (side * 0.38, -0.03, 0.03), "red_bright" if side < 0 else "red", bevel=0.015)
            for z in (-0.4, 0.05, 0.5):
                m.box((0.8, 0.02, 0.05), (side * 0.38, 0.03, z), "roof_red", bevel=0)
    m.box((0.16, 0.05, 1.5), (0, RIDGE - 0.01, 0.03), "roof_red", bevel=0)
    # Łata na dachu i tabliczka z kością zamiast imienia.
    with m.at((0, RIDGE, 0), (0, 0, 36)):
        m.box((0.34, 0.025, 0.36), (-0.42, 0.03, 0.28), "metal", bevel=0, turn=(0, 12, 0))
    m.box((0.42, 0.17, 0.03), (0.02, EAVES + 0.05, 0.62), "cream", bevel=0, turn=(0, 0, -5))
    _bone(m, (0.02, EAVES + 0.135, 0.645), 0.11, (0, 0, -5), "wood_dark")
    # Miska i prawdziwa kość na trawie.
    m.lathe([(0.15, 0), (0.17, 0.02), (0.14, 0.11), (0.115, 0.11), (0.1, 0.05), (0, 0.05)], (0.62, 0, 0.95), "blue_bright", sides=10)
    _bone(m, (-0.55, 0.045, 0.95), 0.15, (90, 35, 0), "white")


def _bone(m, pos, half, turn, color):
    with m.at(pos, turn):
        m.box((half * 2, half * 0.4, half * 0.36), (0, -half * 0.2, 0), color, bevel=0)
        for x in (-half, half):
            for y in (-0.2, 0.2):
                m.ball((half * 0.5, half * 0.5, half * 0.42), (x, (y * 1.0 - 0.25) * half, 0), color, sides=5, rings=3)
