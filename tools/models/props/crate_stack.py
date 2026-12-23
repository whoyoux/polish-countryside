"""Trzy puste skrzynki, każda z innego browaru, ułożone byle jak."""

import parts


def build(m):
    tall = parts.CRATE[1]
    parts.crate(m, (0, 0, 0), "yellow_bright", turn=3)
    parts.crate(m, (0.03, tall, 0.01), "blue_bright", turn=-7)
    parts.crate(m, (-0.02, tall * 2, 0), "green", turn=11)
