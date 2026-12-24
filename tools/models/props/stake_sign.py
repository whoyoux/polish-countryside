"""Tabliczka na paliku. Pole na napis ma 0,75 na 0,4 metra, a jego lico jest przy z = 0,02."""


def build(m):
    m.box((0.07, 1.06, 0.05), (0, 0, -0.03), "wood", bevel=0)
    m.box((0.82, 0.46, 0.035), (0, 0.57, -0.01), "wood_light", bevel=0.012)
    m.box((0.76, 0.4, 0.02), (0, 0.6, 0.008), "white", bevel=0)
    for x in (-0.33, 0.33):
        m.cylinder(0.018, 0.01, (x, 0.95, 0.018), "rust", sides=5, bevel=0, turn=(90, 0, 0))
