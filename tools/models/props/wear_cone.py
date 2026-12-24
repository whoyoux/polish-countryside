"""Pachołek drogowy na głowę, zdjęty z drogi, której i tak nikt nie robił."""


def build(m):
    m.box((1.0, 0.07, 0.96), (0, 0, 0), "can_orange", bevel=0.02)
    m.lathe([(0.44, 0), (0.36, 0.2)], (0, 0.07, 0), "can_orange", sides=14)
    m.lathe([(0.365, 0), (0.29, 0.18)], (0, 0.27, 0), "white", sides=14)
    m.lathe([(0.285, 0), (0.21, 0.18)], (0, 0.45, 0), "can_orange", sides=14)
    m.lathe([(0.215, 0), (0.15, 0.15)], (0, 0.63, 0), "white", sides=14)
    m.lathe([(0.145, 0), (0.08, 0.16), (0.05, 0.17)], (0, 0.78, 0), "can_orange", sides=14)
