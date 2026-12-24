"""Złom: rzeczy, które gracz znajduje i wozi do skupu. Te same części leżą na stercie przy stodole i w wózku."""

import math


def pot(m):
    """Garnek z wgniecionym bokiem i pokrywką z innego kompletu."""
    m.lathe([(0.18, 0), (0.205, 0.03), (0.205, 0.25), (0.22, 0.26), (0.19, 0.25), (0.18, 0.06), (0, 0.05)], (0, 0, 0), "metal_light", sides=12)
    m.lathe([(0.207, 0.1), (0.207, 0.15)], (0, 0, 0), "can_red", sides=12, caps=False)
    for side in (-1, 1):
        m.tube([(side * 0.2, 0.2, -0.07), (side * 0.28, 0.2, -0.06), (side * 0.28, 0.2, 0.06), (side * 0.2, 0.2, 0.07)], 0.018, "black", sides=4)
    with m.at((0.03, 0.25, 0.02), (9, 0, -7)):
        m.lathe([(0.225, 0), (0.2, 0.035), (0.05, 0.06)], (0, 0, 0), "can_blue", sides=12)
        m.ball((0.07, 0.06, 0.07), (0, 0.055, 0), "black", sides=6, rings=4)


def pipe(m):
    """Rura z kolankiem i zaworem. Komuś teraz nie leci woda."""
    m.tube([(-0.6, 0.06, 0), (0.45, 0.06, 0), (0.55, 0.06, 0.05), (0.6, 0.06, 0.15), (0.6, 0.06, 0.4)], 0.055, "rust", sides=8)
    for x in (-0.57, 0.36):
        m.cylinder(0.075, 0.09, (x + 0.045, 0.06, 0), "metal", sides=8, bevel=0, turn=(0, 0, 90))
    m.cylinder(0.025, 0.12, (-0.1, 0.08, 0), "gold", sides=5, bevel=0)
    m.tube([(-0.1 + math.cos(a) * 0.085, 0.2, math.sin(a) * 0.085) for a in (i / 8 * math.tau for i in range(8))], 0.018, "can_red", sides=4, closed=True)
    m.box((0.16, 0.02, 0.025), (-0.1, 0.19, 0), "can_red", bevel=0)


def cable(m):
    """Zwój kabla z miedzią na wierzchu, już obrany z izolacji na końcu."""
    for i, (radius, color) in enumerate(((0.24, "black"), (0.23, "can_orange"), (0.215, "black"), (0.2, "can_orange"))):
        points = [(math.cos(a) * radius, 0.045 + i * 0.055, math.sin(a) * radius) for a in (k / 11 * math.tau for k in range(11))]
        m.tube(points, 0.042, color, sides=5, closed=True)
    m.tube([(0.2, 0.2, 0), (0.3, 0.2, 0.12), (0.36, 0.06, 0.2), (0.44, 0.04, 0.2)], 0.035, "can_orange", sides=5)
    for shift in (-0.03, 0, 0.03):
        m.rod((0.43, 0.04, 0.2 + shift * 0.4), (0.54, 0.035 + abs(shift), 0.2 + shift * 1.5), 0.01, "gold", sides=3)
    for angle in (40, 160, 280):
        with m.at((math.sin(math.radians(angle)) * 0.22, 0.0, math.cos(math.radians(angle)) * 0.22), (0, angle, 0)):
            m.box((0.045, 0.26, 0.13), (0, 0, 0), "white", bevel=0)


def gutter(m):
    """Rynna z rurą spustową, zdjęta z domu razem z gniazdem wróbla."""
    outline = [(-0.1, 0.12), (-0.085, 0.045), (-0.03, 0), (0.03, 0), (0.085, 0.045), (0.1, 0.12), (0.08, 0.12), (0.066, 0.055), (0.022, 0.02), (-0.022, 0.02), (-0.066, 0.055), (-0.08, 0.12)]
    with m.at((0, 0, 0), (0, 90, 0)):
        m.prism(outline, 1.6, (0, 0, 0), "metal_light")
        for z in (-0.5, 0.3):
            m.box((0.24, 0.03, 0.05), (0, 0.11, z), "metal_dark", bevel=0)
    m.tube([(0.74, 0.06, 0), (0.86, 0.1, 0), (0.92, 0.22, 0), (0.92, 0.5, 0.02)], 0.06, "metal_light", sides=7)
    m.cylinder(0.075, 0.05, (0.92, 0.34, 0.01), "metal", sides=7, bevel=0)
    m.ball((0.24, 0.13, 0.17), (-0.25, 0.05, 0), "straw", sides=7, rings=4, wobble=0.12)


def battery(m):
    """Akumulator z żółtą nalepką i klemami."""
    m.box((0.42, 0.25, 0.25), (0, 0, 0), "grey_dark", bevel=0.018)
    m.box((0.44, 0.05, 0.27), (0, 0.24, 0), "black", bevel=0.012)
    m.tile((0.26, 0.13), (0, 0.13, 0.127), "yellow_bright", tone=0.8, turn=(90, 0, 0))
    for side in (-1, 1):
        m.flat([(side * 0.03, side * 0.058), (side * -0.055, side * -0.01), (side * 0.02, side * -0.004)], (0, 0.13, 0.13), "black")
    for x, color in ((-0.13, "can_red"), (0.13, "can_blue")):
        m.cylinder(0.035, 0.06, (x, 0.29, 0.04), "metal_light", sides=7, bevel=0)
        m.cylinder(0.05, 0.025, (x, 0.29, 0.04), color, sides=7, bevel=0)
    for i in range(3):
        m.cylinder(0.025, 0.012, (-0.08 + i * 0.08, 0.29, -0.07), "metal", sides=6, bevel=0)
    m.tube([(-0.15, 0.27, 0), (-0.13, 0.4, 0), (0.13, 0.4, 0), (0.15, 0.27, 0)], 0.014, "can_red", sides=4)


def radiator(m, ribs=7, bevel=0.025):
    """Żeliwny kaloryfer. Jeszcze ciepły."""
    for i in range(ribs):
        x = (i - (ribs - 1) / 2) * 0.13
        m.box((0.105, 0.5, 0.18), (x, 0.06, 0), "white", bevel=bevel)
        if i in (0, ribs - 1):
            for z in (-0.05, 0.05):
                m.box((0.06, 0.08, 0.05), (x, 0, z), "white", bevel=0)
    long = ribs * 0.13 + 0.06
    for y in (0.13, 0.49):
        m.rod((-long / 2, y, 0), (long / 2, y, 0), 0.032, "beige", sides=6)
    m.cylinder(0.05, 0.07, (long / 2 + 0.06, 0.49, 0), "black", sides=7, bevel=0, turn=(0, 0, 90))


def tire(m, color="black", sides=10):
    """Opona leżąca płasko, promień 0,42, wysokość 0,22."""
    m.lathe([(0.21, 0.04), (0.35, 0), (0.42, 0.05), (0.42, 0.17), (0.35, 0.22), (0.21, 0.18), (0.21, 0.04)], (0, 0, 0), color, sides=sides, caps=False)


def bag(m, size, pos, color="black", turn=0, sides=8, rings=5):
    """Zawiązany worek ze śmieciami."""
    m.ball(size, pos, color, sides=sides, rings=rings, turn=(0, turn, 0), wobble=0.05, square=0.25)
    m.cylinder(0.035, 0.1, (pos[0] + 0.02, pos[1] + size[1] * 0.93, pos[2]), color, top=0.08, sides=5, bevel=0, turn=(6, turn, 8))
