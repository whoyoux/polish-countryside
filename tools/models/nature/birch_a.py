"""Brzoza: biały pień z czarnymi kreskami i zwisająca korona."""

from plants import bark_marks, crown


def build(m):
    m.tube([(0, 0, 0), (0.03, 2.4, 0), (0.1, 4.6, 0)], [0.17, 0.13, 0.06], "birch", sides=6)
    bark_marks(m, 0.15)
    m.part = "Leaves"
    crown(m, ((0.1, 3.4, 0, 2.3, 2.9), (0.75, 2.6, 0.3, 1.5, 2.0), (-0.7, 2.45, -0.15, 1.6, 2.1), (-0.05, 2.3, 0.75, 1.1, 1.6)), ("leaves", "lime"))
