"""Sterta złomu pana Zdziśka: pralka, lodówka, rower, kaloryfer i opony. Zajmuje 2,2 na 2,8 metra."""

import math

import junk


def build(m):
    m.loft([(0, 1.12, 1.4, 0), (0.24, 0.98, 1.22, 0.04), (0.5, 0.45, 0.7, -0.05)], (0, 0, 0), "rust", sides=9)
    washer(m)
    fridge(m)
    with m.at((0.55, 0.42, 0.65), (-24, 40, 12)):
        junk.radiator(m, ribs=4, bevel=0)
    for x, y, z, turn in ((-0.8, 0.045, 1.05, (0, 0, 8)), (-0.72, 0.21, 1.02, (4, 0, -6)), (0.98, 0.31, -0.1, (0, 0, 66))):
        with m.at((x, y, z), turn):
            m.lathe([(0.19, 0.02), (0.3, 0), (0.33, 0.08), (0.3, 0.17), (0.19, 0.15)], (0, 0, 0), "black", sides=7, caps=False)
            m.lathe([(0.19, 0.03), (0.06, 0.07)], (0, 0, 0), "metal", sides=6)
    bike(m)
    for start, end in (((-0.9, 0.2, -0.5), (0.3, 1.0, 0.3)), ((0.9, 0.15, 0.9), (0.1, 0.85, -0.3))):
        m.rod(start, end, 0.05, "rust", sides=6)


def washer(m):
    with m.at((-0.42, 0.22, 0.42), (-9, -16, 6)):
        m.box((0.62, 0.84, 0.58), (0, 0, 0), "white", bevel=0)
        for radius, color, out in ((0.22, "metal_light", 0.293), (0.17, "navy", 0.297)):
            m.flat([(math.cos(i / 10 * math.tau) * radius, math.sin(i / 10 * math.tau) * radius) for i in range(10)], (0, 0.4, out), color)
        m.box((0.56, 0.1, 0.02), (0, 0.7, 0.29), "blue", bevel=0)
        m.box((0.07, 0.07, 0.03), (0.18, 0.715, 0.3), "white", bevel=0)
        # Skarpeta, której nikt nie wyjął.
        m.box((0.09, 0.26, 0.05), (0.05, 0.12, 0.31), "can_red", bevel=0, turn=(0, 0, 10))


def fridge(m):
    with m.at((0.3, 0.46, -0.72), (-62, 24, 0)):
        m.box((0.66, 1.4, 0.6), (0, -0.4, 0), "mint", bevel=0.03)
        m.box((0.6, 0.02, 0.62), (0, 0.55, 0), "grey_dark", bevel=0)
        m.box((0.05, 0.3, 0.05), (0.24, 0.1, 0.32), "metal_light", bevel=0)
        m.tile((0.16, 0.12), (-0.1, 0.75, 0.305), "yellow_bright", turn=(90, 0, 8))


def bike(m):
    with m.at((-0.15, 0.78, -0.35), (-16, 62, 8)):
        for x in (-0.42, 0.42):
            m.tube([(x + math.cos(a) * 0.27, math.sin(a) * 0.27 + 0.27, 0) for a in (i / 8 * math.tau for i in range(8))], 0.022, "black", sides=3, closed=True)
        frame = ((-0.42, 0.27), (-0.08, 0.25), (0.3, 0.6), (-0.2, 0.6), (-0.42, 0.27))
        for (ax, ay), (bx, by) in list(zip(frame, frame[1:])) + [((-0.08, 0.25), (-0.24, 0.75)), ((0.28, 0.78), (0.42, 0.27))]:
            m.rod((ax, ay, 0), (bx, by, 0), 0.02, "can_red", sides=4, caps=False)
        m.box((0.2, 0.05, 0.12), (-0.24, 0.74, 0), "black", bevel=0)
        m.rod((0.28, 0.78, -0.2), (0.28, 0.78, 0.2), 0.02, "metal_light", sides=4)
