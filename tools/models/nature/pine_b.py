"""Sosna przygięta od wiatru, z suchym sękiem, na którym ktoś kiedyś wieszał kurtkę."""

from plants import crown


def build(m):
    m.tube([(0, 0, 0), (0.12, 1.8, 0)], [0.2, 0.15], "bark", sides=6)
    m.tube([(0.12, 1.8, 0), (0.42, 3.4, 0.05), (0.3, 5.0, 0.1), (0.55, 5.8, 0.1)], [0.15, 0.13, 0.1, 0.05], "crust", sides=6)
    m.rod((0.2, 2.3, 0), (-0.5, 2.65, 0.15), 0.05, "wood_grey", sides=4, top=0.02)
    m.rod((0.36, 3.7, 0), (-0.7, 4.6, 0.1), 0.07, "crust", sides=4, top=0.04, caps=False)
    m.part = "Leaves"
    crown(m, ((0.6, 5.3, 0.1, 2.0, 1.15), (-0.75, 4.35, 0.1, 1.7, 0.85), (1.15, 4.6, -0.35, 1.5, 0.8)), ("leaves_dark", "green"))
