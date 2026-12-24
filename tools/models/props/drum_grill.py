"""Grill z bębna od pralki. Kiełbasa wychodzi równo podziurkowana."""

import math


def build(m):
    for i in range(3):
        angle = i / 3 * math.tau
        m.rod((math.sin(angle) * 0.36, 0, math.cos(angle) * 0.36), (math.sin(angle) * 0.2, 0.36, math.cos(angle) * 0.2), 0.028, "rust", sides=5)
    m.lathe([(0.26, 0), (0.33, 0.04), (0.33, 0.36), (0.35, 0.38), (0.31, 0.38), (0.31, 0.28)], (0, 0.32, 0), "metal_light", sides=12)
    for i in range(12):
        angle = i / 12 * math.tau
        for y in (0.44, 0.56):
            with m.at((0, y, 0), (0, math.degrees(angle), 0)):
                m.tile((0.06, 0.05), (0, 0, 0.3215), "black", tone=0.3, turn=(90, 0, 0))
    m.loft([(0, 0.31, 0.31, 0), (0.01, 0.31, 0.31, 0)], (0, 0.6, 0), "black", sides=10)
    m.part = "LightCoals"
    for i in range(6):
        angle = i * 2.4
        m.ball((0.12, 0.05, 0.11), (math.sin(angle) * 0.04 * i, 0.6, math.cos(angle) * 0.04 * i), "can_orange", sides=5, rings=3)
    m.part = "Body"
    # Ruszt z półki od lodówki.
    for i in range(7):
        x = -0.27 + i * 0.09
        reach = math.sqrt(0.36 ** 2 - x ** 2)
        m.rod((x, 0.705, -reach), (x, 0.705, reach), 0.011, "metal_dark", sides=3, caps=False)
    m.tube([(math.sin(i / 10 * math.tau) * 0.36, 0.705, math.cos(i / 10 * math.tau) * 0.36) for i in range(10)], 0.018, "metal_dark", sides=4, closed=True)
    for i, (x, turn) in enumerate(((-0.14, 8), (0.0, -5), (0.14, 12))):
        with m.at((x, 0.75, 0), (0, turn, 0)):
            m.tube([(0, 0.03, -0.17), (0, 0, -0.08), (0, 0, 0.08), (0, 0.03, 0.17)], [0.02, 0.042, 0.042, 0.02], "sausage", sides=6)
