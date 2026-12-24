"""Brama działek: dwa słupy, tablica na szyld i skrzydła z siatki, otwarte na oścież od lat. Napis dokłada gra."""

import math


def build(m):
    for side in (-1, 1):
        m.box((0.17, 3.0, 0.17), (side * 1.9, 0, 0), "white", bevel=0)
        # Słupy malowane w pasy na dole, jak krawężniki przed wizytą prezesa.
        for y in (0.05, 0.45):
            m.box((0.18, 0.2, 0.18), (side * 1.9, y, 0), "can_red", bevel=0)
        m.lathe([(0.13, 0), (0.13, 0.05), (0.07, 0.08), (0.1, 0.17), (0, 0.24)], (side * 1.9, 3.0, 0), "gold", sides=6)
        wing(m, side)
    m.box((4.4, 0.78, 0.07), (0, 2.37, 0), "wood_light", bevel=0.02)
    m.box((4.2, 0.62, 0.02), (0, 2.45, 0.032), "white", bevel=0)
    # Słońce z blachy nad tablicą.
    m.prism([(math.cos(a) * 0.42, math.sin(a) * 0.42) for a in (i / 8 * math.pi for i in range(9))], 0.05, (0, 3.13, 0), "yellow_bright")
    for i in range(5):
        angle = (i + 0.5) / 5 * math.pi
        with m.at((math.cos(angle) * 0.5, 3.13 + math.sin(angle) * 0.5, 0), (0, 0, math.degrees(angle) - 90)):
            m.prism([(-0.07, 0), (0.07, 0), (0, 0.2)], 0.04, (0, 0, 0), "can_orange")


def wing(m, side):
    with m.at((side * 1.86, 0, -0.1), (0, 90 + side * 9, 0)):
        for y in (0.12, 1.32):
            m.box((1.7, 0.06, 0.05), (0.85, y, 0), "can_green_dark", bevel=0)
        for x in (0.03, 0.85, 1.67):
            m.box((0.06, 1.26, 0.05), (x, 0.12, 0), "can_green_dark", bevel=0)
        for i in range(6):
            for start, end in ((i * 0.28, i * 0.28 + 0.28), (i * 0.28 + 0.28, i * 0.28)):
                m.rod((start, 0.15, 0), (end, 1.32, 0), 0.01, "metal_light", sides=3, caps=False)
