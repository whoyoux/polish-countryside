"""Wierzba płacząca. Witki prawie dotykają wody."""

from math import cos, pi, sin


def build(m):
    m.tube([(0, 0.03, 0), (0.12, 1.3, 0), (-0.05, 2.6, 0.05), (0.05, 3.4, 0)], [0.36, 0.26, 0.24, 0.14], "bark", sides=7)
    m.rod((0, 2.3, 0), (0.9, 3.4, 0.2), 0.12, "bark", sides=4, top=0.05, caps=False)
    m.part = "Leaves"
    m.ball((3.0, 2.0, 2.9), (0, 3.05, 0), "leaves", sides=8, rings=4, wobble=0.08)
    pick = m.random.uniform
    for i in range(13):
        angle = i / 13 * 2 * pi
        out = pick(1.25, 1.5)
        low = pick(1.75, 2.5)
        x, z = cos(angle), sin(angle)
        m.tube([(x * out * 0.75, 4.1, z * out * 0.75), (x * out * 1.12, 3.3, z * out * 1.12), (x * out * 1.16, low, z * out * 1.16)],
               [0.16, 0.34, 0], ("olive", "leaves", "lime")[i % 3], sides=4)
