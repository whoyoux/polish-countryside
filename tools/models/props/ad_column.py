"""Słup ogłoszeniowy, ośmiokątny, z plakatami na każdej ścianie. Napisy kładzie gra (`_build_ad_column` w village.gd):
plakaty mają środek na 0.74 od osi słupa, co 45 stopni."""

from math import cos, pi, sin

# Wysokość, wymiary i kolor plakatów na kolejnych ścianach, od przodu w prawo.
POSTERS = [
    ((1.28, 0.54, 0.98, "yellow_bright"),),
    ((1.5, 0.46, 0.6, "white"), (0.72, 0.42, 0.42, "pink_bright")),
    ((1.3, 0.52, 0.9, "sky"),),
    ((1.62, 0.44, 0.5, "white"), (0.95, 0.5, 0.6, "orange")),
    ((1.25, 0.54, 0.95, "red"),),
    ((1.5, 0.4, 0.56, "beige"),),
    ((1.35, 0.52, 0.8, "lime"),),
    ((1.55, 0.44, 0.44, "white"), (0.95, 0.46, 0.56, "teal")),
]


def build(m):
    m.lathe([(0.92, 0), (0.92, 0.16), (0.84, 0.22)], (0, 0, 0), "stone", sides=8)
    m.lathe([(0.78, 0.2), (0.78, 2.3)], (0, 0, 0), "concrete", sides=8, caps=False)
    m.lathe([(0.8, 2.26), (1.02, 2.34), (1.02, 2.46), (0.5, 2.78), (0.12, 2.92), (0.12, 3.02), (0, 3.1)], (0, 0, 0), "copper", sides=8)
    m.lathe([(0.805, 0.42), (0.805, 0.5)], (0, 0, 0), "metal_dark", sides=8, caps=False)
    pick = m.random.uniform
    for i, side in enumerate(POSTERS):
        with m.at((0, 0, 0), (0, i * 45, 0)):
            # Resztki starych plakatów pod spodem.
            for _ in range(2):
                x, y, w, h = pick(-0.14, 0.14), pick(0.7, 1.9), pick(0.1, 0.16), pick(0.12, 0.3)
                m.flat([(-w, -h), (w * 0.7, -h * 0.8), (w, h * 0.5), (w * 0.2, h), (-w * 0.9, h * 0.7)], (x, y, 0.7235), "wall_grey" if _ else "wood_grey")
            for n, (y, w, h, color) in enumerate(side):
                lean = pick(-0.02, 0.02)
                x1, y1, z = w / 2, h / 2, 0.728 + n * 0.002
                m.flat([(-x1, -y1 + lean), (x1 - 0.08 * (i % 2), -y1 - lean), (x1, -y1 + 0.1 * (i % 2)), (x1, y1 - lean), (-x1, y1 + lean)], (0, y, z), color)
                # Oderwany róg.
                if i % 3 == 0:
                    m.flat([(x1 - 0.14, y1 - lean), (x1, y1 - 0.16), (x1 - 0.16, y1 - 0.2)], (0, y, z + 0.03), "white")
    for i in range(5):
        angle = 0.6 + i * 1.3
        m.ball((0.2, 0.12, 0.2), (cos(angle) * 0.95, 0, sin(angle) * 0.95), "grass", sides=5, rings=3, wobble=0.15)
    assert pi
