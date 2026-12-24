"""Ta sama ręka gracza co arm, ale z palcem wskazującym wyciągniętym do przodu (gest „Pokaż”)."""

import math

GRIP = 0.1


def _around(y, radius, *degrees):
    return [(math.cos(math.radians(a)) * radius, y, math.sin(math.radians(a)) * radius) for a in degrees]


def build(m):
    with m.shade(-0.1, 0.24):
        m.ball((0.1, 0.2, 0.17), (0.098, 0, -0.035), "skin", sides=9, rings=6, square=0.35)
        for i, reach in enumerate((128, 142, 138)):
            y = GRIP - 0.074 + i * 0.049
            m.tube(_around(y, 0.094, 12, 45, 82, 112, reach), 0.0265, "skin", sides=6)
        y = GRIP + 0.073
        m.tube([(0.09, y, 0.01), (0.075, y + 0.012, 0.13), (0.062, y + 0.014, 0.25), (0.052, y + 0.006, 0.38)], 0.03, "skin", sides=8)
        m.ball((0.056, 0.056, 0.056), (0.051, y - 0.022, 0.385), "skin", sides=8, rings=5)
        # Paznokieć, dawno nie obcinany.
        m.box((0.032, 0.012, 0.045), (0.052, y + 0.026, 0.388), "cream", bevel=0)
        m.tube([(0.07, GRIP + 0.045, -0.085), (0.015, GRIP + 0.07, -0.06), (-0.005, GRIP + 0.06, 0.03)], 0.029, "skin", sides=6)
        m.rod((0.1, GRIP, -0.07), (0.17, GRIP - 0.01, -0.24), 0.062, "skin", sides=9, top=0.07)
    m.part = "Sleeve"
    m.rod((0.142, GRIP - 0.006, -0.17), (0.46, GRIP, -1.0), 0.088, "tint", sides=10, top=0.11)
    m.rod((0.128, GRIP - 0.004, -0.137), (0.146, GRIP - 0.007, -0.18), 0.095, "tint", sides=10, top=0.095)
