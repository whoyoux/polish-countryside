"""Krasnal ogrodowy z działek. Zamiast latarenki ktoś włożył mu w rękę puszkę."""


def build(m):
    m.cylinder(0.26, 0.07, (0, 0, 0), "concrete", sides=9, bevel=0)
    for side in (-1, 1):
        m.ball((0.17, 0.14, 0.26), (side * 0.1, 0.06, 0.05), "wood_dark", sides=6, rings=4)
    m.lathe([(0.17, 0), (0.22, 0.1), (0.2, 0.26), (0.13, 0.4)], (0, 0.15, 0), "blue_bright", sides=9)
    m.lathe([(0.225, 0), (0.22, 0.06)], (0, 0.27, 0), "black", sides=9, caps=False)
    m.box((0.09, 0.08, 0.03), (0, 0.265, 0.21), "yellow_bright", bevel=0)
    m.ball((0.32, 0.3, 0.3), (0, 0.5, 0), "skin", sides=9, rings=5)
    # Broda, wąsy, nos i policzki.
    m.ball((0.32, 0.4, 0.2), (0, 0.3, 0.1), "hair_white", sides=8, rings=5, wobble=0.03)
    for side in (-1, 1):
        m.ball((0.15, 0.07, 0.07), (side * 0.06, 0.56, 0.17), "hair_white", sides=5, rings=3, turn=(0, 0, side * -14))
        m.ball((0.04, 0.055, 0.03), (side * 0.065, 0.655, 0.14), "black", sides=5, rings=3)
    m.ball((0.1, 0.09, 0.1), (0, 0.6, 0.17), "skin_red", sides=6, rings=4)
    # Czapka oklapła na bok.
    m.loft([(0, 0.19, 0.185, 0), (0.05, 0.19, 0.185, 0)], (0, 0.7, -0.01), "red_bright", sides=9)
    m.tube([(0, 0.74, -0.01), (0.01, 0.88, -0.02), (0.06, 1.0, -0.04), (0.17, 1.03, -0.05)], [0.175, 0.12, 0.07, 0.0], "red_bright", sides=8)
    m.ball((0.08, 0.08, 0.08), (0.18, 1.0, -0.05), "white", sides=5, rings=3)
    # Ręce: jedna na brzuchu, druga podnosi toast.
    m.tube([(-0.17, 0.47, 0.02), (-0.27, 0.36, 0.08), (-0.15, 0.32, 0.2)], 0.06, "blue_bright", sides=6)
    m.ball((0.1, 0.1, 0.1), (-0.13, 0.27, 0.21), "skin", sides=5, rings=3)
    m.tube([(0.17, 0.47, 0.02), (0.31, 0.44, 0.08), (0.33, 0.58, 0.17)], 0.06, "blue_bright", sides=6)
    m.ball((0.11, 0.11, 0.11), (0.33, 0.57, 0.19), "skin", sides=5, rings=3)
    m.cylinder(0.05, 0.18, (0.33, 0.56, 0.24), "can_green", sides=8, bevel=0)
    m.cylinder(0.042, 0.015, (0.33, 0.74, 0.24), "metal_light", sides=8, bevel=0)
