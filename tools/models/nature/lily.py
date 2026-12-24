"""Liście grążela i jeden kwiat."""

from math import cos, pi, sin

import parts


def build(m):
    for x, z, size, turn in ((0, 0, 0.34, 0.3), (0.5, 0.22, 0.26, 2.0), (-0.24, 0.48, 0.24, 4.0), (0.2, -0.5, 0.22, 5.2)):
        # Liść z wycięciem, jak pizza bez jednego kawałka.
        ring = [(x + cos(turn + i / 7 * 1.75 * pi) * size, z + sin(turn + i / 7 * 1.75 * pi) * size) for i in range(8)]
        parts.ground(m, [(x, z), *ring], 0.0, "can_green", 0.65)
    m.lathe([(0.03, 0), (0.13, 0.1), (0.03, 0.05)], (-0.02, 0.0, 0.05), "white", sides=6, caps=False)
    m.ball((0.07, 0.07, 0.07), (-0.02, 0.03, 0.05), "yellow_bright", sides=4, rings=2)
