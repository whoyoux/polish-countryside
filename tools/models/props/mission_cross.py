"""Krzyż misyjny z daszkiem, sztucznymi kwiatami i tabliczkami z kolejnych misji."""

from math import cos, pi, sin


def build(m):
    m.box((0.9, 0.22, 0.9), (0, 0, 0), "stone", bevel=0.04)
    m.box((0.24, 3.7, 0.2), (0, 0.15, 0), "wood", bevel=0.02)
    m.box((1.7, 0.22, 0.19), (0, 2.75, 0), "wood", bevel=0.02)
    # Daszek z dwóch desek.
    for side in (-1, 1):
        m.box((1.25, 0.06, 0.42), (side * 0.53, 3.52, 0), "wood_dark", bevel=0, turn=(0, 0, -side * 38))
    for i, y in enumerate((1.5, 1.28, 1.06)):
        m.box((0.34, 0.16, 0.03), (0.01 * (i - 1), y, 0.11), "metal_light" if i else "gold", bevel=0, turn=(0, 0, (2, -3, 7)[i]))
    # Wieniec na skrzyżowaniu i bukiet w słoiku.
    for i in range(7):
        angle = i / 7 * 2 * pi
        m.ball((0.2, 0.2, 0.14), (cos(angle) * 0.26, 2.76 + sin(angle) * 0.26, 0.13), ("leaves", "can_red", "leaves_dark", "yellow_bright")[i % 4], sides=5, rings=3)
    m.cylinder(0.08, 0.2, (0.3, 0.22, 0.28), "glass_clear", sides=6, bevel=0)
    for i, color in enumerate(("pink_bright", "white", "can_red")):
        m.rod((0.3, 0.3, 0.28), (0.18 + i * 0.12, 0.62, 0.3), 0.012, "leaves_dark", sides=3, caps=False)
        m.ball((0.15, 0.13, 0.15), (0.18 + i * 0.12, 0.58, 0.3), color, sides=5, rings=3)
