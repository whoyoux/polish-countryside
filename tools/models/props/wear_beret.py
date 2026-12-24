"""Moherowy beret w kolorze, którego nie da się nie zauważyć."""

import people


def build(m):
    base = 1.84
    m.loft([(height - base, wide, deep, shift) for height, wide, deep, shift in
            (people.skull(1.84, 0.06), people.skull(1.9, 0.09), (1.97, 0.62, 0.58, -0.02), (2.07, 0.63, 0.59, -0.05), (2.17, 0.45, 0.42, -0.06), (2.21, 0, 0, -0.06))],
           (0, 0, 0), "shell_pink", sides=16, square=0.1)
    m.cylinder(0.03, 0.1, (0, 0.35, -0.06), "shell_pink", sides=6, bevel=0)
    for i, (x, z) in enumerate(((0.3, 0.34), (-0.34, 0.26), (0.42, -0.1), (-0.4, -0.2), (0.12, -0.45), (0.0, 0.44), (-0.12, 0.12), (0.2, 0.05))):
        m.ball((0.2, 0.13, 0.2), (x, 0.17 if i < 6 else 0.27, z), "shell_pink", sides=6, rings=4, wobble=0.1)
