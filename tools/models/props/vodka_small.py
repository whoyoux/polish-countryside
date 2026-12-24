"""Małpka: płaska flaszeczka z małpką na etykiecie."""

import goods


def build(m):
    goods.bottle(m, 0.054, 0.15, 0.25, 0.025, "glass_clear", "can_red", 0.04)
    goods.label(m, 0.054, 9, 0.03, 0.12, 0.105, "white")
    for y in (0.03, 0.122):
        goods.label(m, 0.054, 9, y, 0.12, 0.014, "can_red", lift=0.0028)
    for x in (-0.024, 0.024):
        m.wrap(goods.round_shape(0.011, 6, center=(x, 0.057)), (0, 0.03, 0), 0.054, 9, "crust", lift=0.0028)
    m.wrap(goods.round_shape(0.022, 8, center=(0, 0.053)), (0, 0.03, 0), 0.054, 9, "crust", lift=0.004)
    m.wrap(goods.round_shape(0.014, 6, 0.75, center=(0, 0.044)), (0, 0.03, 0), 0.054, 9, "skin", lift=0.0055)
