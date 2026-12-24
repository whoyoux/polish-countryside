"""Brzoza o dwóch pniach, z budką dla szpaków."""

from plants import bark_marks, crown


def build(m):
    with m.at((0, 0, 0), (0, 0, -7)):
        m.tube([(0, 0, 0), (0, 2.4, 0), (0, 4.4, 0)], [0.15, 0.11, 0.05], "birch", sides=6)
        bark_marks(m, 0.13)
    m.tube([(-0.02, 0.1, 0), (-0.35, 2.2, 0.1), (-0.55, 3.6, 0.1)], [0.12, 0.09, 0.04], "birch", sides=5)
    # Budka z krzywym daszkiem.
    with m.at((0.24, 2.05, 0.14), (0, 0, -4)):
        m.box((0.2, 0.32, 0.18), (0, 0, 0.04), "wood_light", bevel=0)
        m.box((0.28, 0.04, 0.28), (0, 0.32, 0.06), "roof_red", bevel=0, turn=(14, 0, 0))
        m.tile((0.08, 0.08), (0, 0.2, 0.135), "black", turn=(90, 0, 45))
    m.part = "Leaves"
    crown(m, ((0.5, 3.3, 0, 2.1, 2.6), (-0.6, 2.8, 0.15, 1.8, 2.1), (0.35, 2.55, 0.6, 1.2, 1.5)), ("lime", "leaves"))
