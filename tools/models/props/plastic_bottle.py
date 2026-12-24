"""Butelka po oranżadzie, lekko wgnieciona w pasie."""

import goods


def build(m):
    m.lathe([(0.058, 0), (0.074, 0.02), (0.074, 0.1), (0.062, 0.13), (0.074, 0.16), (0.074, 0.235), (0.028, 0.315), (0.028, 0.34)],
            (0, 0, 0), "sky", sides=9)
    m.cylinder(0.037, 0.035, (0, 0.335, 0), "can_blue", sides=9, bevel=0)
    goods.label(m, 0.074, 9, 0.165, 0.3, 0.065, "can_orange")
    m.wrap(goods.round_shape(0.024, 8, center=(0, 0.032)), (0, 0.165, 0), 0.074, 9, "yellow_bright", lift=0.003)
