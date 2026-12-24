"""Białe krzesło z plastiku, takie jak wszędzie. Jedna noga podparta cegłówką, reszta jak nowa."""


def build(m):
    m.box((0.54, 0.05, 0.52), (0, 0.42, 0), "tint", bevel=0.02)
    for side in (-1, 1):
        m.box((0.1, 0.44, 0.08), (side * 0.25, 0, 0.23), "white", bevel=0, top=(0.7, 0.8), turn=(0, 0, side * 4))
        m.box((0.1, 0.46, 0.08), (side * 0.24, 0, -0.27), "white", bevel=0, top=(0.7, 0.8), turn=(7, 0, side * 4))
        m.tube([(side * 0.27, 0.43, 0.2), (side * 0.31, 0.66, 0.17), (side * 0.31, 0.69, 0.02), (side * 0.28, 0.72, -0.28)], [0.035, 0.035, 0.045, 0.04], "tint", sides=5)
    # Oparcie z jednego kawałka, wygięte u góry, ze szczelinami.
    with m.at((0, 0.44, -0.25), (-13, 0, 0)):
        m.prism([(-0.23, 0), (0.23, 0), (0.28, 0.3), (0.22, 0.48), (0.1, 0.54), (-0.1, 0.54), (-0.22, 0.48), (-0.28, 0.3)], 0.045, (0, 0, 0), "tint", bevel=0.012)
        for x in (-0.13, 0, 0.13):
            for z, turn in ((0.024, 90), (-0.024, -90)):
                m.tile((0.045, 0.3), (x * 1.05, 0.26, z), "stone", tone=0.35, turn=(turn, 0, 0))
    m.box((0.16, 0.03, 0.13), (0.27, 0, 0.23), "brick", bevel=0)
