"""Stara jabłoń, którą od lat podpiera drąg, bo szkoda ściąć."""

from plants import apples, crown


def build(m):
    m.tube([(0, 0.03, 0), (0.18, 1.0, 0.02)], [0.22, 0.17], "white", sides=6)
    m.tube([(0.18, 1.0, 0.02), (0.05, 1.7, 0), (-0.25, 2.5, 0)], [0.17, 0.15, 0.08], "bark", sides=6)
    m.rod((0.1, 1.5, 0), (1.3, 2.35, 0.1), 0.1, "bark", sides=5, top=0.05, caps=False)
    m.rod((1.55, 0, 0.35), (1.2, 2.35, 0.1), 0.045, "wood_grey", sides=4, caps=False)
    m.part = "Leaves"
    crown(m, ((-0.35, 2.2, 0, 2.3, 1.8), (1.2, 2.05, 0.1, 1.9, 1.3), (0.3, 1.95, -0.7, 1.4, 1.2)), ("grass", "leaves"))
    apples(m, ((1.5, 2.3, 0.85), (0.9, 2.55, 0.95), (2.0, 2.6, 0.35), (-0.7, 2.5, 0.95), (-1.35, 2.8, 0.3)))
