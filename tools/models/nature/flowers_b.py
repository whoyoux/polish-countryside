"""Rumianki i mlecze."""

from math import cos, sin

from plants import blade, tuft


def build(m):
    m.part = "Leaves"
    tuft(m, 4, 0.13, 0.2, 0.03, ("leaves", "grass"))
    for i, tall in enumerate((0.3, 0.24, 0.36, 0.2)):
        angle = i * 1.65 + 1
        x, z = cos(angle) * 0.16, sin(angle) * 0.16
        blade(m, (x * 0.4, 0, z * 0.4), (x, tall, z), 0.012, "green")
        if i % 2:
            m.ball((0.1, 0.07, 0.1), (x, tall - 0.02, z), "yellow_bright", sides=5, rings=2)
        else:
            m.lathe([(0.075, 0), (0, 0.025)], (x, tall - 0.01, z), "white", sides=6, turn=(z * 90, 0, -x * 90))
            m.lathe([(0.03, 0), (0, 0.03)], (x, tall + 0.008, z), "yellow_bright", sides=4, caps=False)
