"""Sosna: rudy pień i parasol na samej górze."""

from plants import crown


def build(m):
    m.tube([(0, 0, 0), (0.04, 2.0, 0.02)], [0.21, 0.16], "bark", sides=6)
    m.tube([(0.04, 2.0, 0.02), (-0.06, 3.6, 0.05), (0.08, 5.4, 0)], [0.16, 0.13, 0.08], "crust", sides=6)
    for end, y in (((0.95, 4.75, 0.3), 3.9), ((-0.9, 4.5, -0.25), 3.6)):
        m.rod((0, y, 0), end, 0.07, "crust", sides=4, top=0.04, caps=False)
    m.part = "Leaves"
    crown(m, ((0.1, 4.95, 0, 2.3, 1.35), (1.0, 4.45, 0.35, 1.6, 0.85), (-0.95, 4.2, -0.3, 1.7, 0.9), (0.05, 4.4, 1.0, 1.3, 0.8)), ("green", "leaves_dark"))
