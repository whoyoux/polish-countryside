"""Znak z ograniczeniem do 40, lekko przygięty po spotkaniu z ciągnikiem. Liczbę kładzie gra, środek tarczy to (0, 2.3, 0.03)."""

from math import cos, pi, sin


def build(m):
    m.box((0.2, 0.06, 0.2), (0, 0, -0.04), "concrete", bevel=0, top=(0.7, 0.7))
    m.tube([(0, 0, -0.04), (0, 1.2, -0.04), (0.03, 1.7, -0.045), (0, 2.68, -0.04)], 0.035, "metal", sides=6)
    m.cylinder(0.4, 0.03, (0, 2.3, -0.015), "red_bright", sides=16, bevel=0, turn=(90, 0, 0))
    circle = [(cos(i / 16 * 2 * pi) * 0.3, sin(i / 16 * 2 * pi) * 0.3) for i in range(16)]
    m.flat(circle, (0, 2.3, 0.018), "white")
