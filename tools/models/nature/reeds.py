"""Trzcina i pałki wodne."""

from math import cos, sin

from plants import blade, tuft


def build(m):
    m.part = "Leaves"
    tuft(m, 9, 0.32, 1.15, 0.045, ("grass", "olive", "leaves"))
    for i, tall in enumerate((1.25, 1.05, 1.4)):
        angle = i * 2.1 + 0.4
        x, z = cos(angle) * 0.2, sin(angle) * 0.2
        blade(m, (x * 0.5, 0, z * 0.5), (x, tall, z), 0.022, "olive")
        m.lathe([(0.03, 0), (0.045, 0.03), (0.045, 0.2), (0, 0.24)], (x * 0.94, tall - 0.28, z * 0.94), "bark", sides=5, caps=False)
