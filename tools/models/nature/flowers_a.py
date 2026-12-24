"""Maki i chabry."""

from math import cos, sin

from plants import blade, tuft


def build(m):
    m.part = "Leaves"
    tuft(m, 4, 0.14, 0.24, 0.03, ("grass", "leaves"))
    for i, (color, tall) in enumerate((("red_bright", 0.44), ("blue_bright", 0.36), ("red_bright", 0.32), ("blue_bright", 0.46))):
        angle = i * 1.7 + 0.3
        x, z = cos(angle) * 0.15, sin(angle) * 0.15
        blade(m, (x * 0.4, 0, z * 0.4), (x, tall, z), 0.012, "green")
        m.lathe([(0.02, 0), (0.075, 0.06), (0, 0.035)], (x, tall - 0.03, z), color, sides=5, turn=(z * 120, 0, -x * 120), caps=False)
