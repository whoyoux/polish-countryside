"""Parterowy dom z tynkiem i dachówką, z lukarną na środku. Ściany i dach gra maluje na kolory z tabeli HOUSES."""

import math

import parts

WALLS = [(3.2, "tint")]


def build(m):
    parts.path(m, "concrete")
    m.box((9.12, 0.42, 8.12), (0, 0, 0), "stone", bevel=0.03)
    openings = [(-2.75, 0.95, 1.5, 1.35), (2.75, 0.95, 1.5, 1.35)]
    m.part = "Walls"
    parts.wall(m, 9, 3.2, 0.2, (0, 0, 3.9), WALLS, openings)
    parts.wall(m, 9, 3.2, 0.2, (0, 0, -3.9), WALLS, openings)
    for side in (-1, 1):
        with m.at((side * 4.4, 0, 0), (0, side * 90, 0)):
            parts.wall(m, 7.6, 3.2, 0.2, (0, 0, 0), WALLS, [(0.4, 1.0, 1.0, 1.1)])
    m.part = "Body"
    for x, _, wide, tall in openings:
        parts.home_window(m, (x, 0.95, 4.0), wide, tall, flowers="can_red" if x > 0 else "pink_bright")
        with m.at((0, 0, 0), (0, 180, 0)):
            parts.home_window(m, (x, 0.95, 4.0), wide, tall)
    for side in (-1, 1):
        with m.at((0, 0, 0), (0, side * 90, 0)):
            parts.home_window(m, (0.4, 1.0, 4.5), 1.0, 1.1)
    parts.gables(m, 9, 8, 2.6, (0, 3.2, 0))
    parts.gable_roof(m, 9, 8, 2.6, (0, 3.2, 0), kind="tile")
    # Okrągłe okienka na strychu.
    for side in (-1, 1):
        with m.at((side * 4.5, 0, 0), (0, side * 90, 0)):
            for size, color, out in ((0.38, "white", 0.01), (0.28, "navy", 0.02)):
                m.flat([(math.sin(a) * size, math.cos(a) * size) for a in (i / 10 * math.tau for i in range(10))], (0, 4.4, out), color)
    dormer(m)
    entrance(m)
    parts.chimney(m, (2.5, 4.3, -1.2), 2.0)
    parts.antenna(m, (-3.2, 4.9, -0.6), 1.7)
    parts.gutter(m, 9.7, (0, 3.0, 4.52))
    parts.downpipe(m, -4.36, 4.0, 3.0)
    parts.bare_brick(m, (4.0, 0.5, 4.0), (0.6, 0.55))


def dormer(m):
    with m.at((0, 3.75, 2.2)):
        m.part = "Walls"
        parts.wall(m, 1.9, 1.15, 0.2, (0, 0, 0.9), [(1.15, "tint")], [(0, 0.25, 1.0, 0.75)])
        for side in (-1, 1):
            m.box((0.12, 1.15, 1.7), (side * 0.89, 0, 0.05), "tint", bevel=0)
        m.prism([(-0.95, 0), (0.95, 0), (0, 0.55)], 0.16, (0, 1.15, 0.92), "tint")
        m.part = "Body"
        parts.home_window(m, (0, 0.25, 1.0), 1.0, 0.75, sill=None)
        with m.at((0, 0, -0.35), (0, 90, 0)):
            parts.gable_roof(m, 2.4, 1.9, 0.55, (0, 1.15, 0), kind="sheet", over=(0.25, 0.2))


def entrance(m):
    parts.home_door(m, (0, 0.16, 4.02), color="wood")
    parts.steps(m, (0, 0, 4.0), 1.7)
    # Ganek na zastrzałach: bez słupków nikt się o nie nie potknie.
    with m.at((0, 0, 4.0), (0, 90, 0)):
        parts.gable_roof(m, 1.1, 1.9, 0.6, (-0.55, 2.45, 0), kind="sheet", over=(0.05, 0.15))
    m.prism([(-0.95, 0), (0.95, 0), (0, 0.6)], 0.06, (0, 2.45, 5.02), "white")
    m.box((1.9, 0.12, 0.1), (0, 2.38, 5.02), "white", bevel=0)
    for side in (-1, 1):
        m.box((0.1, 0.12, 1.1), (side * 0.9, 2.38, 4.5), "white", bevel=0)
        m.rod((side * 0.9, 1.7, 4.02), (side * 0.9, 2.42, 4.75), 0.05, "white", sides=4)
