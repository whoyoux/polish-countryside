"""Plandeka narzucona na aparaturę (kana na środku, wiadro przy +Z). Wcale nie widać, co jest pod spodem."""

import math


def build(m):
    m.loft([(0, 0.74, 0.92, 0.26), (0.14, 0.67, 0.82, 0.26), (0.66, 0.53, 0.72, 0.27), (1.04, 0.42, 0.62, 0.26), (1.3, 0.2, 0.34, 0.18), (1.36, 0.08, 0.14, 0.14)], (0, 0, 0), "blue", sides=11, square=0.3)
    # Sznurek, zakładki i cegły na rogach.
    m.tube([(math.sin(a) * 0.64, 0.5, math.cos(a) * 0.82 + 0.265) for a in (i / 11 * math.tau for i in range(11))], 0.026, "white", sides=4, closed=True)
    for x, z, turn in ((0.48, 0.92, 28), (-0.56, 0.82, -36), (-0.62, -0.18, 250)):
        m.box((0.05, 0.6, 0.05), (x, 0.02, z), "blue_bright", bevel=0, turn=(0, turn, 0), top=(0.4, 0.4))
    for x, z, turn in ((0.56, 0.95, 20), (-0.6, 0.98, -30), (0.5, -0.5, 70)):
        m.box((0.24, 0.12, 0.13), (x, 0, z), "brick", bevel=0, turn=(0, turn, 0))
