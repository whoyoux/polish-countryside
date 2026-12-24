"""Krzak porzeczek. Kto kucnie, ten znika i jeszcze się naje."""

from plants import crown


def build(m):
    m.part = "Leaves"
    crown(m, ((0, 0.02, 0, 1.0, 0.92), (0.24, 0.02, 0.2, 0.72, 0.66), (-0.26, 0.02, 0.12, 0.7, 0.72)), ("green", "leaves", "grass"))
    for x, y, z in ((0.05, 0.52, 0.47), (0.36, 0.42, 0.5), (-0.34, 0.45, 0.43), (0.42, 0.55, -0.12), (-0.2, 0.7, -0.33)):
        m.ball((0.08, 0.12, 0.08), (x, y, z), "red_bright", sides=4, rings=2)
