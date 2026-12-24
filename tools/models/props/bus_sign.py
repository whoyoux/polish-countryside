"""Słupek przystankowy: znak z autobusem i gablotka z rozkładem. Napisy kładzie gra, środek rozkładu to (0, 1.45, 0.05)."""

from math import cos, pi, sin


def build(m):
    m.cylinder(0.16, 0.12, (0, 0, 0), "concrete", top=0.12, sides=8, bevel=0)
    m.rod((0, 0.05, -0.03), (0, 2.95, -0.03), 0.035, "metal", sides=8)
    # Niebieski znak z białym polem.
    m.box((0.62, 0.62, 0.03), (0, 2.28, 0.02), "blue", bevel=0.01)
    m.box((0.46, 0.4, 0.008), (0, 2.42, 0.037), "white", bevel=0)
    bus(m)
    # Rozkład pod daszkiem.
    m.box((0.66, 0.86, 0.04), (0, 1.02, 0.02), "metal", bevel=0.01)
    m.box((0.58, 0.78, 0.008), (0, 1.06, 0.042), "white", bevel=0)
    m.box((0.58, 0.16, 0.004), (0, 1.68, 0.047), "yellow_bright", bevel=0)
    m.box((0.76, 0.04, 0.16), (0, 1.88, 0.06), "metal_dark", bevel=0, turn=(12, 0, 0))
    # Wlepka i ślad po przypalaniu.
    m.flat([(cos(i / 6 * 2 * pi) * 0.05, sin(i / 6 * 2 * pi) * 0.05) for i in range(6)], (0.22, 1.13, 0.052), "wood_dark")


def bus(m):
    z = 0.046
    m.flat([(-0.18, 0), (0.18, 0), (0.18, 0.13), (0.15, 0.22), (-0.18, 0.22)], (0, 2.51, z), "black")
    for i in range(4):
        m.tile((0.062, 0.075), (-0.13 + i * 0.08, 2.66, z + 0.003), "white", tone=1, turn=(90, 0, 0))
    for x in (-0.1, 0.1):
        m.flat([(cos(i / 8 * 2 * pi) * 0.042, sin(i / 8 * 2 * pi) * 0.042) for i in range(8)], (x, 2.51, z + 0.002), "black")
