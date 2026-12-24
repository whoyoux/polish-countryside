"""Gniazdo bociana: metalowy kosz na szczyt słupa i pół metra gałęzi. Bocian staje w środku na y = 0.62."""

from math import cos, pi, sin


def build(m):
    for i in range(6):
        angle = i / 6 * 2 * pi
        m.rod((cos(angle) * 0.1, 0, sin(angle) * 0.1), (cos(angle) * 0.72, 0.24, sin(angle) * 0.72), 0.022, "metal", sides=4, caps=False)
    m.box((0.3, 0.05, 0.3), (0, 0, 0), "metal", bevel=0)
    m.tube([(cos(i / 10 * 2 * pi) * 0.72, 0.24, sin(i / 10 * 2 * pi) * 0.72) for i in range(10)], 0.022, "metal", sides=4, closed=True)
    m.lathe([(0.55, 0), (0.82, 0.18), (0.9, 0.42), (0.74, 0.5), (0.5, 0.4), (0, 0.36)], (0, 0.18, 0), "bark", sides=11)
    m.lathe([(0.56, 0), (0, 0.03)], (0, 0.565, 0), "straw", sides=8, caps=False)
    # Gałęzie sterczą na wszystkie strony.
    pick = m.random.uniform
    for i in range(34):
        angle = i / 34 * 2 * pi + pick(-0.1, 0.1)
        far, y, lean = pick(0.7, 0.88), pick(0.26, 0.66), pick(-0.7, 0.7)
        start = (cos(angle) * far - sin(angle) * lean, y, sin(angle) * far + cos(angle) * lean)
        end = (cos(angle) * (far + 0.12) + sin(angle) * lean, y + pick(-0.12, 0.14), sin(angle) * (far + 0.12) - cos(angle) * lean)
        m.rod(start, end, 0.022, ("bark", "wood_grey", "wood", "wood_light")[i % 4], sides=3, caps=False)
    # Zdobycze: sznurek od snopowiązałki i kawałek folii.
    m.tube([(0.5, 0.66, 0.6), (0.72, 0.5, 0.72), (0.78, 0.1, 0.74), (0.74, -0.16 + 0.17, 0.8)], 0.012, "blue_bright", sides=3)
    m.flat([(-0.2, 0), (0.12, 0.04), (0.16, -0.22), (0.02, -0.3), (-0.12, -0.18)], (-0.2, 0.52, 0.9), "white")
