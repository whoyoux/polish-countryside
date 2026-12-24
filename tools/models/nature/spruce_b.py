"""Świerk wysmukły i wyleniały z jednej strony, z krzywym czubkiem."""

from plants import tier


def build(m):
    m.cylinder(0.18, 3.0, (0, 0, 0), "bark", top=0.12, sides=6, bevel=0)
    for angle, y in ((0.4, 1.5), (2.5, 1.85)):
        m.rod((0, y, 0), (0.55 * (1 if angle < 1 else -0.8), y + 0.1, 0.25), 0.04, "wood_grey", sides=3, top=0, caps=False)
    m.part = "Leaves"
    for i, (radius, height, y) in enumerate(((1.35, 1.8, 2.2), (1.3, 1.7, 3.1), (1.02, 1.6, 4.0), (0.85, 1.5, 4.9), (0.62, 1.5, 5.7), (0.36, 1.3, 6.6))):
        tier(m, radius, height, y, "green" if i % 2 else "leaves_dark", sides=10, droop=0.34, turn=i * 0.55, lean=(0.05 * i, 0.03 * i))
