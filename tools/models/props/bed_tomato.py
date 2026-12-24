"""Grządka z pomidorami przy palikach, 1,5 na 5 metrów. Pędy podwiązane rajstopami, bo nie kaleczą."""

import math

import garden


def build(m):
    garden.bed(m)
    for i in range(5):
        z = -2.0 + i
        high = 1.25 + 0.1 * (i % 2)
        lean = (0.0, 0.05, -0.04, 0.02, 0.12)[i]
        m.rod((0, 0.1, z), (lean, high, z), 0.035, "wood_light", sides=4)
        for y, wide in ((0.2, 0.66), (0.68, 0.5)):
            m.ball((wide, 0.56, wide), (lean * y, y, z), "grass" if i % 2 else "green", sides=6, rings=4, wobble=0.1)
        for k in range(3):
            angle = i + k * 2.1
            y = 0.32 + k * 0.23
            out = 0.3 - k * 0.04
            m.ball((0.2, 0.17, 0.2), (math.sin(angle) * out, y, z + math.cos(angle) * out), "lime" if (i + k) % 5 == 4 else "can_red", sides=4, rings=3)
        m.ball((0.12, 0.09, 0.12), (lean * 1.05, 1.03, z), "beige", sides=4, rings=2)
