"""Tablica wyników LZS z daszkiem i zegarem, który stoi od sezonu 98. Napis klubu gra kładzie w (0, 3.25, 0.06), a wynik w (0, 2.6, 0.06)."""

import math


def build(m):
    for x in (-1.8, 1.8):
        m.box((0.14, 3.75, 0.14), (x, 0, -0.06), "wood", bevel=0)
        m.box((0.3, 0.25, 0.3), (x, 0, -0.06), "concrete", bevel=0)
        m.rod((x, 0.05, -1.0), (x, 2.0, -0.1), 0.05, "wood_dark", sides=4)
    m.box((4.4, 1.6, 0.06), (0, 2.0, 0), "green_dark", bevel=0)
    m.ring((4.56, 1.76), 0.1, 0.12, (0, 1.92, 0), "wood_light")
    m.box((4.1, 0.03, 0.02), (0, 2.98, 0.04), "wood_light", bevel=0)
    m.box((4.9, 0.06, 0.7), (0, 3.78, 0.06), "wood_dark", bevel=0, turn=(9, 0, 0))
    m.lathe([(0.3, 0), (0.3, 0.1)], (1.75, 2.5, 0.03), "white", sides=12, turn=(90, 0, 0))
    for angle, long in ((60, 0.2), (190, 0.14)):
        a = math.radians(angle)
        m.rod((1.75, 2.5, 0.15), (1.75 + math.sin(a) * long, 2.5 + math.cos(a) * long, 0.15), 0.016, "black", sides=3)
    # Kreda na sznurku i bocian z blachy.
    m.rod((-1.9, 2.05, 0.06), (-1.9, 1.62, 0.06), 0.008, "white", sides=3)
    m.box((0.05, 0.13, 0.05), (-1.9, 1.5, 0.06), "white", bevel=0)
