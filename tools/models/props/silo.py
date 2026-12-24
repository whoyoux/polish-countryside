"""Silos na kiszonkę, z drabiną w koszu i zaciekami rdzy. Kolizja to walec o promieniu 2 i wysokości 8."""

import math


def build(m):
    with m.shade(0, 9):
        m.cylinder(2.15, 0.35, (0, 0, 0), "concrete", sides=14, bevel=0)
        m.cylinder(1.97, 7.7, (0, 0.3, 0), "metal_light", sides=14, bevel=0)
        m.lathe([(2.12, 0), (2.12, 0.14), (0.4, 1.0), (0.0, 1.05)], (0, 7.98, 0), "rust", sides=14)
    for y in (1.6, 3.1, 4.6, 6.1, 7.6):
        m.lathe([(2.0, 0), (2.04, 0.05), (2.0, 0.1)], (0, y, 0), "metal", sides=14, caps=False)
    m.cylinder(0.3, 0.35, (0, 8.95, 0), "metal_dark", sides=7, bevel=0)
    # Zacieki.
    for i in range(7):
        a = i * 1.37
        tall = 0.8 + (i * 0.61 % 1.6)
        with m.at((math.sin(a) * 1.985, 7.6 - (i % 3) * 1.5 - tall / 2, math.cos(a) * 1.985), (0, math.degrees(a), 0)):
            m.prism([(-0.14, tall / 2), (0.16, tall / 2), (0.05, -tall / 2)], 0.03, (0, 0, 0), "rust")
    # Drabina z koszem od strony podwórza.
    with m.at((-2.05, 0, 0), (0, -90, 0)):
        for x in (-0.22, 0.22):
            m.rod((x, 0.9, 0.16), (x, 8.4, 0.16), 0.03, "metal_dark", sides=4)
        for i in range(10):
            m.rod((-0.22, 1.1 + i * 0.72, 0.16), (0.22, 1.1 + i * 0.72, 0.16), 0.02, "metal_dark", sides=3, caps=False)
        for i in range(3):
            y = 2.8 + i * 2.4
            m.tube([(-0.22, y, 0.16), (-0.36, y, 0.5), (0, y, 0.75), (0.36, y, 0.5), (0.22, y, 0.16)], 0.022, "metal_dark", sides=3)
        m.rod((0, 2.8, 0.75), (0, 8.0, 0.75), 0.022, "metal_dark", sides=3)
    # Zsyp z przodu.
    with m.at((0, 1.2, 1.95)):
        m.box((0.8, 0.9, 0.25), (0, 0, 0), "metal", bevel=0)
        m.box((0.5, 0.08, 0.9), (0, -0.25, 0.45), "rust", bevel=0, turn=(28, 0, 0))
