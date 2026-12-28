"""Szafka z korkami: blaszane drzwiczki, trójkąt z piorunem i gruby kabel. Wisi tyłem (z = 0) na ścianie, napis gra kładzie w (0, 0.6, 0.15)."""


def build(m):
    m.box((0.62, 0.78, 0.12), (0, 0, 0.06), "teal", bevel=0.02)
    m.box((0.52, 0.42, 0.03), (0, 0.06, 0.125), "mint", bevel=0.01)
    m.box((0.54, 0.16, 0.02), (0, 0.52, 0.125), "grey_dark", bevel=0)
    m.box((0.7, 0.05, 0.2), (0, 0.78, 0.08), "metal", bevel=0.01)
    m.prism([(-0.12, 0), (0.12, 0), (0, 0.21)], 0.015, (-0.08, 0.16, 0.145), "yellow_bright")
    m.prism([(-0.01, 0.03), (0.03, 0.09), (0.005, 0.09), (0.02, 0.15), (-0.03, 0.08), (-0.003, 0.08)], 0.01, (-0.08, 0.16, 0.156), "black")
    m.box((0.035, 0.13, 0.04), (0.2, 0.2, 0.15), "metal_dark", bevel=0.008)
    for y in (0.12, 0.38):
        m.box((0.05, 0.07, 0.03), (-0.27, y, 0.13), "metal_dark", bevel=0)
    m.tube([(0.2, 0.8, 0.05), (0.21, 1.0, 0.04), (0.14, 1.25, 0.03), (0.16, 1.6, 0.03)], 0.025, "black", sides=5)
