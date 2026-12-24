"""Ognisko w kręgu z kamieni i dekla od studzienki, z kiełbasą na kiju. Żar i płomień zapala wieczór."""

import math


def build(m):
    m.cylinder(0.44, 0.03, (0, 0, 0), "black", sides=10, bevel=0)
    for i in range(9):
        angle = i / 9 * math.tau
        size = 0.2 + 0.05 * (i * 5 % 3)
        m.ball((size * 1.15, size * 0.85, size), (math.sin(angle) * 0.5, 0, math.cos(angle) * 0.5), "brick" if i == 4 else ("stone" if i % 2 else "concrete"), sides=6, rings=4, wobble=0.1, turn=(0, i * 40, 0))
    for i in range(5):
        angle = i / 5 * math.tau + 0.3
        m.rod((math.sin(angle) * 0.36, 0.04, math.cos(angle) * 0.36), (math.sin(angle + 3.4) * 0.05, 0.36, math.cos(angle + 3.4) * 0.05), 0.05, "bark" if i % 2 else "wood_dark", sides=5)
    m.part = "LightFire"
    for x, z, high, wide, color in ((0, 0, 0.55, 0.15, "can_orange"), (0.1, 0.07, 0.38, 0.1, "yellow_bright"), (-0.1, 0.05, 0.42, 0.1, "yellow_bright"), (0.02, -0.11, 0.36, 0.1, "can_orange")):
        m.lathe([(wide * 0.6, 0), (wide, high * 0.25), (wide * 0.6, high * 0.6), (0, high)], (x, 0.08, z), color, sides=6)
    m.part = "Body"
    # Kiełbasa na kiju, oparta o kamień.
    m.rod((0.85, 0.0, 0.45), (0.12, 0.62, 0.04), 0.018, "wood_light", sides=4)
    m.tube([(0.3, 0.53, 0.14), (0.18, 0.6, 0.07), (0.04, 0.63, 0.0)], [0.035, 0.05, 0.03], "sausage", sides=6)
