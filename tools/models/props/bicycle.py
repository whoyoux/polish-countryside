"""Składak, oparty na nóżce. Dzwonek działa, hamulce to kwestia wiary. Przodem do +Z."""

import math

WHEEL = 0.29


def build(m):
    for z in (-0.5, 0.52):
        ring = [(0, WHEEL + math.cos(a * math.tau / 12) * (WHEEL - 0.02), z + math.sin(a * math.tau / 12) * (WHEEL - 0.02)) for a in range(12)]
        m.tube(ring, 0.022, "black", sides=4, closed=True)
        for a in range(6):
            angle = a * math.pi / 6
            y, d = math.cos(angle) * (WHEEL - 0.03), math.sin(angle) * (WHEEL - 0.03)
            m.rod((0, WHEEL - y, z - d), (0, WHEEL + y, z + d), 0.004, "metal_light", sides=3, caps=False)
        m.cylinder(0.03, 0.08, (-0.04, WHEEL, z), "metal", sides=6, bevel=0, turn=(0, 0, -90))
        m.shell([(-0.045, 0.32, 0.32, 0), (0.045, 0.32, 0.32, 0)], (0, WHEEL, z), "can_red", (100, 250), sides=6, depth=0.01, turn=(0, 0, 90))
    # Rama z jedną grubą rurą.
    m.tube([(0, 0.66, 0.4), (0, 0.42, 0.2), (0, 0.33, -0.1), (0, 0.29, -0.5)], 0.03, "can_red", sides=6)
    m.rod((0, 0.33, -0.12), (0, 0.8, -0.24), 0.02, "metal_light", sides=5)
    m.rod((0, 0.7, -0.22), (0, 0.29, -0.5), 0.015, "can_red", sides=4)
    m.rod((0, WHEEL, 0.52), (0, 0.98, 0.35), 0.02, "metal_light", sides=5)
    m.tube([(-0.28, 1.0, 0.2), (-0.2, 1.03, 0.33), (0, 0.98, 0.35), (0.2, 1.03, 0.33), (0.28, 1.0, 0.2)], 0.014, "metal_light", sides=4)
    for side in (-1, 1):
        m.rod((side * 0.27, 1.0, 0.22), (side * 0.29, 0.99, 0.11), 0.02, "black", sides=5)
    m.ball((0.17, 0.08, 0.28), (0, 0.79, -0.25), "wood_dark", sides=7, rings=4)
    m.box((0.14, 0.02, 0.36), (0, 0.63, -0.52), "metal", bevel=0)
    m.cylinder(0.08, 0.015, (0.03, 0.33, -0.1), "metal", sides=8, bevel=0, turn=(0, 0, -90))
    for side in (-1, 1):
        m.rod((side * 0.05, 0.33, -0.1), (side * 0.06, 0.33 - side * 0.14, -0.1), 0.012, "metal", sides=4)
        m.box((0.09, 0.02, 0.06), (side * 0.11, 0.32 - side * 0.14, -0.1), "black", bevel=0)
    m.rod((0, 0.3, -0.15), (-0.17, 0, -0.12), 0.012, "metal", sides=4)
    # Koszyk na zakupy, czyli na puszki.
    m.box((0.28, 0.18, 0.2), (0, 0.74, 0.52), "straw", bevel=0.01, top=(1.15, 1.15))
