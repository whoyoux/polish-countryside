"""Szlaban na wysypisko, podniesiony na stałe. Przeciwwagą jest wiadro z cementem. Ramię idzie w górę w stronę -X."""

import math


def build(m):
    m.box((0.5, 0.12, 0.5), (0, 0, 0), "concrete", bevel=0.02)
    for z in (-0.1, 0.1):
        m.box((0.14, 1.15, 0.07), (0, 0.1, z), "metal", bevel=0)
    m.rod((0, 1.05, -0.17), (0, 1.05, 0.17), 0.045, "metal_dark", sides=6)
    with m.at((0, 1.05, 0), (0, 0, 28)):
        for i in range(8):
            m.box((0.11, 0.5, 0.09), (0, -0.6 + i * 0.5, 0), "can_red" if i % 2 else "white", bevel=0)
        m.cylinder(0.12, 0.02, (0, 3.2, 0.06), "can_red", sides=8, bevel=0, turn=(90, 0, 0))
    x, y = math.sin(math.radians(28)) * 0.55, 1.05 - math.cos(math.radians(28)) * 0.55
    m.rod((x, y, 0), (x, y - 0.12, 0), 0.02, "metal_dark", sides=4)
    m.cylinder(0.14, 0.28, (x, y - 0.4, 0), "can_blue", top=0.18, sides=8, bevel=0)
    m.cylinder(0.17, 0.02, (x, y - 0.14, 0), "concrete", sides=8, bevel=0)
    # Łańcuch, który nikogo nie zatrzymał.
    m.tube([(-0.05, 0.75, 0.13), (-0.2, 0.3, 0.2), (-0.4, 0.03, 0.26), (-0.75, 0.03, 0.2)], 0.022, "metal_light", sides=4)
    m.box((0.14, 0.05, 0.12), (-0.82, 0, 0.2), "gold", bevel=0)
