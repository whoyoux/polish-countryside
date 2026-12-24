"""Wino marki Wino: złota folia i trzy winogrona na etykiecie, żadne nie widziało tej butelki."""

import goods


def build(m):
    goods.bottle(m, 0.06, 0.2, 0.37, 0.022, "wine", "gold", 0.06)
    goods.label(m, 0.06, 9, 0.05, 0.13, 0.125, "white")
    for x, y in ((-0.018, 0.088), (0.018, 0.088), (0, 0.058)):
        m.wrap(goods.round_shape(0.017, 7, center=(x, y)), (0, 0.05, 0), 0.06, 9, "wine", lift=0.003)
    goods.label(m, 0.06, 9, 0.066, 0.09, 0.01, "wine", lift=0.003)
