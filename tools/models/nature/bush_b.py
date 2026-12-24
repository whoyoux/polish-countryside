"""Bez, ten pod oknem każdej babci."""

from plants import crown


def build(m):
    m.part = "Leaves"
    crown(m, ((0, 0.02, 0, 0.98, 0.98), (-0.22, 0.02, 0.18, 0.76, 0.74), (0.27, 0.02, -0.1, 0.68, 0.78)), ("grass", "green", "leaves"))
    for i, (x, y, z) in enumerate(((0.1, 0.72, 0.38), (-0.36, 0.55, 0.4), (0.44, 0.6, 0.12), (-0.1, 0.84, -0.18), (0.24, 0.5, -0.42), (-0.46, 0.55, -0.1))):
        m.lathe([(0.07, 0), (0, 0.22)], (x, y, z), "purple" if i % 3 else "pink_bright", sides=5, turn=(z * 60, 0, -x * 70), caps=False)
