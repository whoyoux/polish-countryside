"""Bocianie gniazdo w wersji na głowę. Jajka są prawdziwe, lepiej nie biegać."""

import math


def build(m):
    m.lathe([(0.44, 0), (0.58, 0.06), (0.64, 0.2), (0.6, 0.27), (0.48, 0.24), (0.36, 0.17), (0.0, 0.15)], (0, 0, 0), "wood", sides=14)
    for i in range(16):
        angle = i / 16 * math.tau
        x, z = math.sin(angle), math.cos(angle)
        high = 0.08 + (i * 7 % 5) * 0.045
        lean = 0.3 if i % 2 else -0.3
        m.rod((x * 0.6 - z * 0.24, high, z * 0.6 + x * 0.24), (x * 0.66 + z * 0.24, high + lean * 0.3 + 0.03, z * 0.66 - x * 0.24), 0.02, ("wood_dark", "straw", "wood_light")[i % 3], sides=3)
    for x, z, turn in ((-0.14, 0.1, 20), (0.15, 0.08, -25), (0.0, -0.14, 5)):
        m.ball((0.21, 0.28, 0.21), (x, 0.13, z), "white", sides=8, rings=6, turn=(14, 0, turn))
