"""Prawa ręka gracza widziana własnymi oczami: pięść zaciśnięta na pionowej osi i rękaw. Lewa to jej lustro.

Środek chwytu jest w (0, 0.1, 0), palce idą w stronę +Z, a przedramię do tyłu i w prawo.
"""

import math

GRIP = 0.1


def _around(y, radius, *degrees):
    return [(math.cos(math.radians(a)) * radius, y, math.sin(math.radians(a)) * radius) for a in degrees]


def build(m):
    with m.shade(-0.1, 0.24):
        m.ball((0.1, 0.2, 0.17), (0.098, 0, -0.035), "skin", sides=9, rings=6, square=0.35)
        for i, reach in enumerate((128, 142, 138, 118)):
            y = GRIP - 0.074 + i * 0.049
            m.tube(_around(y, 0.094, 12, 45, 82, 112, reach), 0.0265, "skin", sides=6)
        # Kciuk zamyka chwyt od tyłu, nad palcem wskazującym.
        m.tube([(0.07, GRIP + 0.045, -0.085), (0.015, GRIP + 0.075, -0.1), (-0.045, GRIP + 0.088, -0.07)], 0.029, "skin", sides=6)
        m.rod((0.1, GRIP, -0.07), (0.17, GRIP - 0.01, -0.24), 0.062, "skin", sides=9, top=0.07)
    m.part = "Sleeve"
    m.rod((0.142, GRIP - 0.006, -0.17), (0.46, GRIP, -1.0), 0.088, "tint", sides=10, top=0.11)
    m.rod((0.128, GRIP - 0.004, -0.137), (0.146, GRIP - 0.007, -0.18), 0.095, "tint", sides=10, top=0.095)
