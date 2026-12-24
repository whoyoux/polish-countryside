"""Kępa zwykłej trawy."""

from plants import tuft


def build(m):
    m.part = "Leaves"
    tuft(m, 10, 0.3, 0.28, 0.042, ("grass", "leaves", "grass", "lime"))
