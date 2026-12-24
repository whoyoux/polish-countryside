"""Słupek bramy przy murku kościelnym, z kulą na czubku."""


def build(m):
    m.box((0.6, 0.2, 0.6), (0, 0, 0), "stone", bevel=0.02)
    m.box((0.48, 1.3, 0.48), (0, 0.15, 0), "white", bevel=0.02)
    m.box((0.64, 0.14, 0.64), (0, 1.42, 0), "stone", bevel=0.02, top=(0.8, 0.8))
    m.ball((0.34, 0.34, 0.34), (0, 1.52, 0), "stone", sides=8, rings=6)
