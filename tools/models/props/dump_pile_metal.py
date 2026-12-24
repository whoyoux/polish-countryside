"""Góra gabarytów: rower, beczka, okno, sprężyny z materaca i choinka z zeszłego roku. Zajmuje 2,6 na 2 metry."""

import math

import junk


def build(m):
    m.loft([(0, 1.36, 1.05, 0), (0.28, 1.12, 0.9, 0), (0.62, 0.68, 0.5, 0.05), (0.85, 0.2, 0.2, 0.05)], (0, 0, 0), "fur", sides=9)
    # Beczka po czymś, o co lepiej nie pytać.
    with m.at((-0.78, 0.4, 0.42), (0, 24, 78)):
        m.lathe([(0.29, -0.42), (0.29, -0.14), (0.31, -0.12), (0.29, -0.1), (0.29, 0.14), (0.31, 0.16), (0.29, 0.18), (0.29, 0.42)], (0, 0, 0), "can_orange", sides=9)
        m.lathe([(0.293, -0.06), (0.293, 0.1)], (0, 0, 0), "yellow_bright", sides=9, caps=False)
    # Rama okna z jedną całą szybą.
    with m.at((0.72, 0.1, 0.5), (-32, 24, 0)):
        for turn in (0, 180):
            with m.at((0, 0, 0), (0, turn, 0)):
                m.ring((1.05, 0.95), 0.1, 0.07, (0, 0, 0), "white")
        m.box((0.08, 0.76, 0.06), (0, 0.09, 0), "white", bevel=0)
        m.tile((0.38, 0.74), (-0.23, 0.47, 0), "sky", tone=0.6, turn=(90, 0, 0))
    springs(m)
    junk.bag(m, (0.72, 0.56, 0.66), (0.95, 0.05, -0.45), "black", 40, sides=7, rings=4)
    tree(m)
    with m.at((-0.35, 0.86, -0.1), (20, 40, 14)):
        junk.radiator(m, ribs=3, bevel=0)


def springs(m):
    """Materac, który oddał wszystko."""
    with m.at((-0.25, 0.3, -0.75), (-58, 172, 0)):
        m.box((0.95, 1.35, 0.17), (0, -0.2, 0), "wall_pink", bevel=0)
        for i in range(3):
            m.box((0.96, 0.09, 0.175), (0, 0.05 + i * 0.36, 0), "white", bevel=0)
        for x, y in ((-0.25, 0.75), (0.12, 0.95), (0.28, 0.6)):
            points = [(x + math.cos(a) * 0.06, y + math.sin(a) * 0.06, 0.07 + k * 0.03) for k, a in enumerate(i * 1.57 for i in range(7))]
            m.tube(points, 0.014, "metal_light", sides=3)


def tree(m):
    with m.at((0.5, 0.75, -0.3), (0, 30, -72)):
        m.rod((0, -0.4, 0), (0, 0.3, 0), 0.04, "bark", sides=5)
        for y, wide in ((0.0, 0.36), (0.3, 0.27), (0.58, 0.18)):
            m.cylinder(wide, 0.42, (0, y, 0), "crust", top=0, sides=7, bevel=0)
        for i, color in enumerate(("can_red", "yellow_bright", "can_blue")):
            m.ball((0.1, 0.1, 0.1), (math.sin(i * 2) * 0.25, 0.1 + i * 0.22, math.cos(i * 2) * 0.25), color, sides=5, rings=3)
