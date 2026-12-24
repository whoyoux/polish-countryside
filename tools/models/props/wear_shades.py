"""Ciemne okulary z odpustu. Kaca nie leczą, ale go zasłaniają."""


def build(m):
    y = 0.14
    for side in (1, -1):
        with m.at((side * 0.215, y, 0.46), (0, 13 * side, 0)):
            m.loft([(-0.025, 0.2, 0.14, 0), (0.0, 0.205, 0.145, 0), (0.025, 0.19, 0.13, 0)], (0, 0, 0), "black", sides=12, turn=(90, 0, 0), square=0.5)
            m.box((0.05, 0.13, 0.012), (0.05, -0.06, 0.026), "sky", bevel=0, turn=(0, 0, -24))
        m.tube([(side * 0.4, y + 0.05, 0.42), (side * 0.52, y + 0.05, 0.25), (side * 0.53, y + 0.03, -0.02)], 0.022, "black", sides=5)
    m.tube([(-0.06, y + 0.04, 0.485), (0, y + 0.06, 0.495), (0.06, y + 0.04, 0.485)], 0.022, "black", sides=5)
