"""Dworzec PKP z czerwonej cegły: kasa zabita deskami, zegar bez wskazówek i fikus, który pamięta parowozy. Front to +Z.
Bryła 9 x 3.4 x 5.5. Napisy gra kładzie w (0, 2.86, 2.86) i (0, 2.35, 2.86)."""

import math

import parts

WIDE, DEEP, TALL, TOP = 9, 5.5, 3.4, 2.0
WALLS = [(0.45, "stone"), (3.4, "brick")]
FRONT = [(-3.0, 1.1, 1.3, 1.5), (3.0, 1.1, 1.3, 1.5)]


def build(m):
    parts.wall(m, WIDE, TALL, 0.3, (0, 0, DEEP / 2 - 0.15), WALLS, FRONT)
    parts.wall(m, WIDE, TALL, 0.3, (0, 0, -DEEP / 2 + 0.15), WALLS, [(-2.6, 1.1, 1.2, 1.4), (2.6, 1.1, 1.2, 1.4)])
    for side in (-1, 1):
        with m.at((side * (WIDE / 2 - 0.15), 0, 0), (0, 90 * side, 0)):
            parts.wall(m, DEEP - 0.6, TALL, 0.3, (0, 0, 0), WALLS)
            # Ślepe okno w łuku, jak na każdym dworcu z tej linii.
            m.prism(arch(0.55, 1.5), 0.05, (0, 1.05, 0.16), "cream")
            m.prism(arch(0.42, 1.36), 0.05, (0, 1.12, 0.18), "stone")
        # Narożniki z jasnego kamienia.
        for z in (-1, 1):
            for i in range(4):
                size = 0.5 if i % 2 else 0.34
                m.box((size, 0.36, size), (side * (WIDE / 2 - size / 2 + 0.03), 0.5 + i * 0.74, z * (DEEP / 2 - size / 2 + 0.03)), "cream", bevel=0)
    m.box((WIDE + 0.12, 0.16, DEEP + 0.12), (0, 2.05, 0), "cream", bevel=0)
    m.box((WIDE + 0.2, 0.18, DEEP + 0.2), (0, TALL - 0.18, 0), "cream", bevel=0)
    parts.gables(m, WIDE, DEEP, TOP, (0, TALL, 0), color="brick", part="Body")
    parts.gable_roof(m, WIDE, DEEP, TOP, (0, TALL, 0), kind="tile", over=(0.5, 0.55), trim="wood_dark", coarse=1.5)
    parts.chimney(m, (2.6, 4.5, -0.9), 1.4)
    for x, y, wide, tall in FRONT:
        parts.home_window(m, (x, y, DEEP / 2), wide, tall, frame_color="wood_dark", curtain=None)
        m.prism([(-wide / 2 - 0.12, 0), (wide / 2 + 0.12, 0), (wide / 2, 0.24), (-wide / 2, 0.24)], 0.1, (x, y + tall, DEEP / 2 + 0.03), "cream")
        for i, turn in enumerate((-5, 7)):
            m.box((wide + 0.35, 0.18, 0.05), (x, y + 0.3 + i * 0.6, DEEP / 2 + 0.08), ("wood_light", "wood_grey")[i], bevel=0, turn=(0, 0, turn))
    with m.at((0, 0, 0), (0, 180, 0)):
        for x in (-2.6, 2.6):
            parts.home_window(m, (x, 1.1, DEEP / 2), 1.2, 1.4, frame_color="wood_dark")
    parts.home_door(m, (0, 0.05, DEEP / 2), 1.2, 2.1, color="green", trim="cream")
    parts.steps(m, (0, 0, DEEP / 2), 1.6, count=1, rise=0.08, tread=0.7)
    # Tablica z nazwą i wąska pod nią.
    m.box((3.7, 0.62, 0.07), (0, 2.55, DEEP / 2 + 0.06), "white", bevel=0.01)
    m.box((3.86, 0.05, 0.1), (0, 2.5, DEEP / 2 + 0.06), "navy", bevel=0)
    m.box((3.86, 0.05, 0.1), (0, 3.16, DEEP / 2 + 0.06), "navy", bevel=0)
    m.box((2.2, 0.2, 0.06), (0, 2.25, DEEP / 2 + 0.07), "white", bevel=0)
    clock(m)
    # Donica z fikusem, waga na bagaż i słupek z rozkładem.
    m.lathe([(0.2, 0), (0.28, 0.4), (0.24, 0.4)], (-1.4, 0, DEEP / 2 + 0.45), "roof_red", sides=8)
    for i in range(6):
        a = i * 1.1
        m.ball((0.16, 0.4, 0.06), (-1.4 + math.sin(a) * 0.17, 0.5 + 0.1 * (i % 3), DEEP / 2 + 0.45 + math.cos(a) * 0.12), "leaves_dark", sides=5, rings=3, turn=(math.cos(a) * 30, math.degrees(a), -math.sin(a) * 30))
    m.box((0.6, 0.9, 0.05), (1.45, 1.05, DEEP / 2 + 0.05), "metal_dark", bevel=0)
    m.tile((0.5, 0.8), (1.45, 1.5, DEEP / 2 + 0.08), "yellow_bright", turn=(90, 0, 0))
    m.tile((0.36, 0.05), (1.45, 1.78, DEEP / 2 + 0.085), "black", turn=(90, 0, 0))
    m.tile((0.36, 0.05), (1.45, 1.2, DEEP / 2 + 0.085), "can_red", turn=(90, 0, 0))
    parts.downpipe(m, 4.1, DEEP / 2, 3.3)


def arch(half, tall, steps=6):
    top = tall - half
    return [(-half, 0), (half, 0)] + [(math.cos(a) * half, top + math.sin(a) * half) for a in (i / steps * math.pi for i in range(steps + 1))]


def clock(m):
    """Zegar peronowy na wysięgniku. Wskazówki zabrał ostatni kierownik pociągu."""
    with m.at((WIDE / 2 - 0.5, 2.62, DEEP / 2 + 0.6)):
        m.rod((0, 0.36, -0.6), (0, 0.36, 0.05), 0.03, "black", sides=4)
        for turn in (90, -90):
            with m.at((0, 0, 0), (0, turn, 0)):
                m.lathe([(0.34, 0), (0.34, 0.09), (0.29, 0.1)], (0, 0, 0), "black", sides=12, turn=(90, 0, 0))
                m.lathe([(0.29, 0), (0.0, 0.004)], (0, 0, 0.1), "white", sides=12, turn=(90, 0, 0), caps=False)
                for i in range(4):
                    a = i * math.pi / 2
                    m.box((0.03, 0.07, 0.01), (math.sin(a) * 0.23, math.cos(a) * 0.23 - 0.035, 0.105), "black", bevel=0)
