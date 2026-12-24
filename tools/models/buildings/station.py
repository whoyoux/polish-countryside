"""Komisariat Wiktora z zewnątrz: tynk, niebieski pas, krata w słoneczko i kogut na dachu. Środek to station_inside.
Otwory i drzwi muszą pasować do kolizji w _build_station() w village.gd."""

import math

import parts

WALLS = [(0.35, "concrete"), (0.95, "uniform"), (1.0, "white"), (3.2, "wall_blue")]
DOOR = (2.5, 0, 1.8, 2.4)
WINDOW = (-1.4, 1.0, 2.0, 1.4)


def build(m):
    parts.wall(m, 9, 3.2, 0.1, (0, 0, 3.45), WALLS, [DOOR, WINDOW])
    parts.wall(m, 9, 3.2, 0.1, (0, 0, -3.45), WALLS)
    for side in (-1, 1):
        with m.at((side * 4.45, 0, 0), (0, side * 90, 0)):
            parts.wall(m, 6.8, 3.2, 0.1, (0, 0, 0), WALLS)
    roof(m)
    front(m)
    door(m)
    parts.bare_brick(m, (-3.9, 1.2, 3.5), (0.65, 0.6))
    parts.downpipe(m, 4.2, 3.5, 3.15)
    with m.at((0, 0, 0), (0, 90, 0)):
        # Zakratowane okienko celi patrzy na bok.
        cell_window(m, (1.4, 1.95, -4.5))
    m.box((3, 0.03, 3), (2.5, 0, 5), "concrete", bevel=0)
    for x, z in ((1.75, 4.25), (3.25, 4.25), (1.75, 5.75), (3.25, 5.75)):
        m.tile((1.44, 1.44), (x, 0.034, z), "concrete", tone=0.6 + m.random.uniform(-0.15, 0.25))


def roof(m):
    m.box((9.5, 0.12, 7.5), (0, 3.2, 0), "white", bevel=0)
    m.box((9.7, 0.24, 7.7), (0, 3.3, 0), "uniform", bevel=0.03)
    m.box((9.2, 0.02, 7.2), (0, 3.54, 0), "roof_grey", bevel=0)
    parts.chimney(m, (-3.2, 3.5, -2.0), 0.8)
    parts.antenna(m, (3.6, 3.5, -1.8), 2.2)
    # Megafon do ogłaszania ciszy nocnej.
    m.rod((-3.9, 3.5, 2.9), (-3.9, 4.3, 2.9), 0.03, "metal_dark", sides=4)
    m.lathe([(0.05, 0), (0.08, 0.12), (0.2, 0.36), (0.18, 0.36), (0.05, 0.14)], (-3.9, 4.25, 2.86), "metal_light", sides=8, turn=(90, 0, 0))


def front(m):
    # Tablica: środek napisu (0, 3.85, 3.78), stoi na krawędzi dachu.
    m.box((5.0, 0.72, 0.12), (0, 3.49, 3.7), "uniform", bevel=0.015)
    for y in (3.46, 4.18):
        m.box((5.12, 0.07, 0.18), (0, y, 3.7), "white", bevel=0)
    for x in (-2.0, 2.0):
        m.rod((x, 4.0, 3.66), (x, 3.5, 3.0), 0.03, "metal_dark", sides=4, caps=False)
    # Kogut z radiowozu, którego już nie ma.
    m.cylinder(0.2, 0.06, (2.95, 4.25, 3.7), "black", sides=8, bevel=0)
    m.lathe([(0.15, 0), (0.15, 0.2), (0.09, 0.27)], (2.95, 4.31, 3.7), "can_blue", sides=8)
    m.rod((2.95, 3.5, 3.7), (2.95, 4.27, 3.7), 0.04, "metal_dark", sides=5, caps=False)
    m.part = "LightBeacon"
    m.lathe([(0.16, 0), (0.16, 0.2), (0.1, 0.28)], (2.95, 4.31, 3.7), "blue_bright", sides=8)
    m.part = "Body"
    x, y, wide, tall = WINDOW
    parts.frame(m, wide, tall, (x, y, 3.44), "white", thick=0.09, depth=0.14, bevel=0)
    m.box((0.08, tall - 0.18, 0.08), (x, y + 0.09, 3.44), "white", bevel=0)
    m.box((wide + 0.24, 0.07, 0.26), (x, y - 0.06, 3.55), "concrete", bevel=0)
    parts.sun_grille(m, (x, y + 0.03, 3.56), wide - 0.08, tall - 0.06, color="white", rays=5, arcs=2, radius=0.016)
    m.part = "Glass"
    m.tile((wide - 0.14, tall - 0.14), (x, y + tall / 2, 3.42), "blue_light", turn=(90, 0, 0))
    m.part = "Body"
    # Pelargonie dyżurnego. Kwitną, bo ktoś je podlewa piwem.
    m.box((1.3, 0.16, 0.2), (x, y + 0.01, 3.62), "roof_red", bevel=0)
    for i in range(4):
        at = x - 0.45 + i * 0.3
        m.ball((0.3, 0.2, 0.22), (at, y + 0.13, 3.62), "leaves", sides=5, rings=3, wobble=0.12)
        m.ball((0.15, 0.13, 0.15), (at + 0.03, y + 0.27, 3.65), ("can_red", "pink_bright")[i % 2], sides=4, rings=3)
    # Gablota „poszukiwany”: puszka, a nie człowiek.
    m.box((0.66, 0.86, 0.05), (0.55, 1.2, 3.52), "wood", bevel=0)
    m.tile((0.56, 0.76), (0.55, 1.63, 3.55), "white", turn=(90, 0, 0))
    m.tile((0.44, 0.1), (0.55, 1.92, 3.553), "can_red", turn=(90, 0, 0))
    m.tile((0.18, 0.3), (0.55, 1.65, 3.553), "can_orange", turn=(90, 0, 0))
    m.tile((0.18, 0.09), (0.55, 1.67, 3.556), "white", turn=(90, 0, 0))
    m.tile((0.4, 0.05), (0.55, 1.36, 3.553), "grey_dark", turn=(90, 0, 0))
    # Flaga na skos.
    m.rod((-3.1, 2.3, 3.5), (-3.1, 3.05, 4.25), 0.025, "wood_light", sides=5)
    for low, color in ((0.0, "can_red"), (0.34, "white")):
        m.box((0.02, 0.34, 0.62), (-3.1, 2.0 + low, 4.0), color, bevel=0, turn=(6, 4, 0))


def door(m):
    x, y, wide, tall = DOOR
    parts.frame(m, wide + 0.1, tall + 0.05, (x, y, 3.4), "white", thick=0.08, depth=0.28, bevel=0, sill=False)
    # Skrzydło stoi otworem na zewnątrz i zasłania kawałek podjazdu.
    with m.at((3.45, 0.03, 4.2), (0, 90, 0)):
        m.box((1.4, 2.3, 0.07), (0, 0, 0), "uniform", bevel=0.01)
        for side in (-1, 1):
            m.box((1.1, 0.7, 0.03), (0, 0.18, side * 0.03), "blue", bevel=0)
            m.box((1.1, 0.95, 0.03), (0, 1.1, side * 0.03), "white", bevel=0)
            m.tile((0.98, 0.83), (0, 1.575, side * 0.047), "sky", tone=0.5, turn=(90 * side, 0, 0))
            m.rod((-0.6, 1.0, side * 0.08), (-0.42, 1.0, side * 0.08), 0.022, "metal_light", sides=5)
    m.box((2.2, 0.1, 0.9), (x, 2.62, 3.9), "metal_light", bevel=0, turn=(7, 0, 0))
    m.ball((0.24, 0.2, 0.2), (x, 2.42, 3.62), "white", sides=6, rings=4)
    m.part = "LightLamp"
    m.ball((0.26, 0.22, 0.22), (x, 2.41, 3.62), "light_warm", sides=6, rings=4)
    m.part = "Body"


def cell_window(m, pos):
    x, y, z = pos
    with m.at((x, y, z), (0, 180, 0)):
        m.tile((0.8, 0.5), (0, 0.25, 0.01), "navy", tone=0.4, turn=(90, 0, 0))
        m.part = "LightWindow"
        m.tile((0.78, 0.48), (0, 0.25, 0.015), "window_light", turn=(90, 0, 0))
        m.part = "Body"
        m.ring((0.96, 0.66), 0.09, 0.1, (0, -0.08, 0.03), "concrete")
        for i in range(4):
            m.rod((-0.3 + i * 0.2, 0, 0.05), (-0.3 + i * 0.2, 0.5, 0.05), 0.02, "metal_dark", sides=4, caps=False)
