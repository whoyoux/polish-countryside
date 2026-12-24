"""Rozsypane drobiazgi na ziemi: gazety, kapsle, folia. Koło o średnicy dwóch metrów."""

import math


def build(m):
    colors = ("white", "cream", "sky", "white", "can_red", "wood_light", "white", "yellow_bright", "grey_dark", "plastic_bag")
    for i, color in enumerate(colors):
        angle = i * 2.4
        far = 0.2 + 0.085 * i
        size = 0.13 + 0.05 * (i % 3)
        m.box((size * 1.4, 0.012, size), (math.sin(angle) * far, 0.012, math.cos(angle) * far), color, bevel=0, turn=((i % 3 - 1) * 5, i * 77, (i % 2) * 6))
    m.ball((0.18, 0.13, 0.17), (0.3, 0, -0.25), "white", sides=5, rings=3, wobble=0.2)
    m.cylinder(0.04, 0.2, (-0.45, 0.04, 0.3), "bottle_green", sides=6, bevel=0, turn=(90, 60, 0))
