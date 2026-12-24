"""Przepust: betonowa płyta przez rów przed furtką i rura pod spodem. Szeroki wzdłuż X (drogi), w poprzek ma 1.6 metra."""

from math import cos, pi, sin


def build(m):
    m.box((3.4, 0.05, 1.6), (0, 0, 0), "concrete", bevel=0.01)
    for side in (-1, 1):
        # Rura wystaje z obu stron, a nad nią leży kawałek krawężnika.
        with m.at((side * 1.7, 0, 0.0), (0, side * 90, 0)):
            ring = [(cos(i / 8 * pi), sin(i / 8 * pi)) for i in range(9)]
            for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
                m.prism([(x1 * 0.3, y1 * 0.24), (x2 * 0.3, y2 * 0.24), (x2 * 0.23, y2 * 0.18), (x1 * 0.23, y1 * 0.18)], 0.3, (0, 0, 0.1), "stone")
            m.flat([(x * 0.24, y * 0.19) for x, y in ring], (0, 0, 0.13), "black")
        m.box((0.16, 0.1, 1.1), (side * 1.56, 0.04, 0), "stone", bevel=0.015, turn=(0, side * 1.5, 0))
