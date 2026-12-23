"""Automat z gumami na monety. Kto wrzuci złotówkę, dostanie gumę z zeszłego lata."""

import math


def build(m):
    m.cylinder(0.2, 0.05, (0, 0, 0), "grey_dark", top=0.17, sides=10, bevel=0.01)
    m.cylinder(0.045, 0.62, (0, 0.04, 0), "metal_light", sides=8, bevel=0)
    m.box((0.32, 0.34, 0.3), (0, 0.6, 0), "red_bright", bevel=0.035, top=(0.86, 0.86))
    # Pokrętło na monety i klapka.
    m.cylinder(0.065, 0.03, (0, 0.82, 0.13), "metal_light", sides=10, bevel=0, turn=(90, 0, 0))
    m.box((0.1, 0.025, 0.03), (0, 0.808, 0.165), "metal", bevel=0, turn=(0, 0, 25))
    m.box((0.11, 0.09, 0.04), (0, 0.645, 0.14), "metal_light", bevel=0.008)
    m.cylinder(0.15, 0.03, (0, 0.935, 0), "metal_light", sides=12, bevel=0)
    colors = ("yellow_bright", "blue_bright", "lime", "pink_bright", "white", "orange")
    count = 0
    for radius, y, balls in ((0.1, 0.97, 6), (0.125, 1.03, 7), (0.08, 1.1, 4)):
        for i in range(balls):
            angle = (i + (y * 10) % 1) / balls * math.tau
            m.ball((0.085, 0.085, 0.085), (math.sin(angle) * radius, y, math.cos(angle) * radius), colors[count * 5 % 6 if count % 4 else 3], sides=5, rings=3)
            count += 1
    m.cylinder(0.1, 0.05, (0, 1.315, 0), "red_bright", top=0.05, sides=10, bevel=0)
    m.ball((0.05, 0.05, 0.05), (0, 1.355, 0), "gold", sides=6, rings=4)
    m.part = "Glass"
    m.ball((0.42, 0.4, 0.42), (0, 0.94, 0), "blue_light", sides=10, rings=6)
