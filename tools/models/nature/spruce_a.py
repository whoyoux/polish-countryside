"""Świerk, który dawno powinien skończyć jako choinka."""

from plants import tier


def build(m):
    m.cylinder(0.2, 2.4, (0, 0, 0), "bark", top=0.14, sides=6, bevel=0)
    m.part = "Leaves"
    for i, (radius, height, y) in enumerate(((1.75, 2.0, 1.95), (1.5, 1.8, 2.95), (1.22, 1.6, 3.9), (0.92, 1.45, 4.8), (0.6, 1.5, 5.65))):
        tier(m, radius, height, y, "leaves_dark" if i % 2 else "green", turn=i * 0.4)
