"""Aparatura: kana po mleku, miedziana rurka, wiadro z zimną wodą i balon. Wężyk kapie do słoika przy +Z."""

import math


def build(m):
    # Palnik z niebieskim ogniem.
    m.lathe([(0.3, 0), (0.3, 0.05), (0.22, 0.09)], (0, 0, 0), "grey_dark", sides=10)
    for i in range(3):
        angle = i / 3 * math.tau
        m.rod((math.sin(angle) * 0.29, 0.05, math.cos(angle) * 0.29), (math.sin(angle) * 0.26, 0.2, math.cos(angle) * 0.26), 0.02, "metal_dark", sides=4)
    m.part = "LightFlame"
    for i in range(6):
        angle = i / 6 * math.tau
        m.cylinder(0.035, 0.12, (math.sin(angle) * 0.15, 0.085, math.cos(angle) * 0.15), "blue_bright", top=0, sides=4, bevel=0)
    m.part = "Body"
    m.lathe([(0.27, 0), (0.3, 0.03), (0.3, 0.45), (0.17, 0.62), (0.17, 0.7), (0.2, 0.72)], (0, 0.2, 0), "metal_light", sides=10)
    m.lathe([(0.304, 0), (0.304, 0.05)], (0, 0.52, 0), "metal", sides=10, caps=False)
    for side in (-1, 1):
        m.tube([(side * 0.29, 0.5, 0), (side * 0.38, 0.56, 0), (side * 0.36, 0.68, 0), (side * 0.22, 0.72, 0)], 0.024, "metal", sides=4)
    m.lathe([(0.2, 0), (0.2, 0.05), (0.1, 0.1), (0.06, 0.24), (0.045, 0.26)], (0, 0.9, 0), "copper", sides=9)
    # Miedź: spirala w wiadrze.
    copper = "can_orange"
    m.tube([(0, 1.14, 0), (0, 1.24, 0.1), (0, 1.2, 0.35), (0, 0.98, 0.52)], 0.035, copper, sides=6)
    coil = [(math.cos(i * 1.05) * 0.13, 0.98 - i * 0.03, 0.62 + math.sin(i * 1.05) * 0.13) for i in range(11)]
    m.tube([(0, 0.98, 0.52), *coil[1:]], 0.025, copper, sides=4)
    m.lathe([(0.15, 0), (0.21, 0.3), (0.22, 0.31), (0.19, 0.31), (0.18, 0.26)], (0, 0.36, 0.62), "can_blue", sides=8)
    m.box((0.42, 0.36, 0.34), (0, 0, 0.62), "wood", bevel=0)
    m.box((0.43, 0.05, 0.35), (0, 0.15, 0.62), "wood_dark", bevel=0)
    m.tube([(0.14, 0.42, 0.72), (0.26, 0.38, 0.78), (0.27, 0.26, 0.8)], 0.018, copper, sides=4)
    # Słoik z urobkiem.
    m.lathe([(0.08, 0), (0.09, 0.02), (0.09, 0.17), (0.07, 0.2)], (0.28, 0, 0.8), "glass_clear", sides=8)
    m.lathe([(0.16, 0), (0.2, 0.08), (0.19, 0.24), (0.05, 0.36), (0.05, 0.44)], (-0.36, 0, 0.45), "bottle_green", sides=7)
    m.cylinder(0.055, 0.05, (-0.36, 0.43, 0.45), "crust", sides=6, bevel=0)
