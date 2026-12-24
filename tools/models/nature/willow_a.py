"""Wierzba ogłowiona, jak na każdej mazowieckiej pocztówce: gruby pień z dziuplą i miotła witek."""

from math import cos, pi, sin


def build(m):
    m.loft([(0, 0.46, 0.42, 0), (0.5, 0.34, 0.32, 0), (1.5, 0.32, 0.34, 0.03), (1.95, 0.5, 0.48, 0.02), (2.25, 0.38, 0.36, 0)], (0, 0, 0), "bark", sides=7)
    m.flat([(-0.09, 0), (0.08, 0.02), (0.1, 0.24), (0, 0.36), (-0.1, 0.22)], (0, 0.95, 0.35), "black")
    m.part = "Leaves"
    m.ball((1.9, 1.5, 1.8), (0, 2.05, 0), "leaves", sides=7, rings=4, wobble=0.1)
    pick = m.random.uniform
    for i in range(18):
        angle = i * 2.4
        # Środkowe witki idą w górę, a zewnętrzne kładą się na boki.
        out = (i + 1) / 18
        lean, tall = 0.3 + 1.25 * out, 2.6 - 1.5 * out * out + pick(-0.25, 0.25)
        x, z = cos(angle), sin(angle)
        m.tube([(x * lean * 0.4, 2.3, z * lean * 0.4), (x * lean * 0.85, 2.2 + tall * 0.62, z * lean * 0.85), (x * lean * 1.2, 2.1 + tall * 0.9, z * lean * 1.2)],
               [0.13, 0.13, 0], ("leaves", "olive", "lime")[i % 3], sides=3)
