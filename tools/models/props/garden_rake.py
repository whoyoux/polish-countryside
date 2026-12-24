"""Grabie pana Henia, zębami do góry."""


def build(m):
    m.rod((0, 0, 0), (0, 1.76, 0), 0.028, "wood_light", sides=6)
    m.rod((0, 1.5, 0), (0, 1.62, 0), 0.034, "can_red", sides=6)
    m.box((0.56, 0.06, 0.05), (0, 1.74, 0), "rust", bevel=0)
    for i in range(6):
        m.box((0.03, 0.17, 0.035), (-0.24 + i * 0.096, 1.78, 0), "metal", bevel=0, top=(0.4, 0.6), turn=(12, 0, 25 if i == 5 else 0))
