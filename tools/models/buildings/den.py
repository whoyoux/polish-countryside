"""Melina: szałas z palet, blachy i plandeki. Tył i boki stoją na bryłach 6,2 na 4,7 metra, przód jest otwarty."""

import math

import junk
import parts

HIGH = 2.32


def build(m):
    floor(m)
    walls(m)
    roof(m)
    for side in (-1, 1):
        m.box((0.16, 2.62, 0.16), (side * 2.95, 0, 2.25), "bark", bevel=0)
        m.rod((side * 2.95, 1.9, 2.25), (side * 2.4, 2.42, 2.3), 0.045, "wood", sides=4)
    m.box((6.1, 0.14, 0.12), (0, 2.36, 2.3), "wood_dark", bevel=0)
    # Szyld z drzwi od szafy, napis dokłada gra.
    m.box((2.36, 0.6, 0.06), (0, 2.27, 2.5), "wood_dark", bevel=0.015)
    m.box((2.24, 0.48, 0.02), (0, 2.33, 2.525), "wood", bevel=0)
    lights(m)
    decor(m)


def floor(m):
    m.box((6.3, 0.05, 4.8), (0, 0, 0), "dirt", bevel=0)
    for x, z, wide, deep, color, turn in ((-1.7, 0.3, 2.4, 3.0, "lino", 3), (1.4, 0.5, 2.6, 2.7, "roof_red", -4)):
        m.tile((wide, deep), (x, 0.058 + 0.004 * (x > 0), z), color, tone=0.45, turn=(0, turn, 0))
    # Dywan z frędzlami i wzorem, jedyna rzecz z domu.
    with m.at((1.4, 0.066, 0.5), (0, -4, 0)):
        m.tile((2.2, 2.3), (0, 0, 0), "wine", tone=0.6)
        for size, color in ((1.2, "gold"), (0.8, "roof_red"), (0.35, "gold")):
            m.tile((size, size), (0, 0.004 + (1.2 - size) * 0.005, 0), color, tone=0.6, turn=(0, 45, 0))


def walls(m):
    woods = ("wood", "wood_grey", "wood_light", "wood", "wood_dark")
    for i in range(12):
        x = -2.75 + i * 0.5
        color = "teal" if i == 4 else woods[i * 3 % 5]
        m.box((0.47, HIGH + math.sin(i * 2.3) * 0.12, 0.07), (x, 0, -2.25 - 0.02 * (i % 2)), color, bevel=0, turn=(0, 0, math.sin(i * 1.9) * 0.8))
    for y in (0.5, 1.7):
        m.box((6.1, 0.12, 0.05), (0, y, -2.18), "wood_dark", bevel=0)
    for side in (-1, 1):
        for i in range(9):
            z = -2.0 + i * 0.5
            color = woods[(i * 2 + side) % 5]
            # Kilka desek zastąpiła blacha falista.
            if (i + side) % 9 in (3, 4):
                color = "rust" if side < 0 else "metal"
            m.box((0.07, HIGH + math.cos(i * 1.7) * 0.09, 0.47), (side * (3.05 + 0.02 * (i % 2)), 0, z), color, bevel=0)
        for y in (0.5, 1.7):
            m.box((0.05, 0.12, 4.4), (side * 2.98, y, 0), "wood_dark", bevel=0)


def roof(m):
    with m.at((0, 2.42, 0), (5, 0, 0)):
        waves = 24
        top = [(-3.35 + i * 6.7 / waves, 0.1 if i % 2 else 0.03) for i in range(waves + 1)]
        m.prism([(-3.35, -0.03), (3.35, -0.03), *reversed(top)], 5.2, (0, 0, 0), "rust")
        # Dwa arkusze nowsze od reszty.
        for x, z, color in ((-2.1, 0.9, "metal"), (-0.5, -1.4, "roof_brown")):
            m.box((1.5, 0.03, 2.1), (x, 0.1, z), color, bevel=0, turn=(0, 3, 0))
            for k in range(4):
                m.box((0.1, 0.03, 2.1), (x - 0.55 + k * 0.37, 0.13, z), color, bevel=0, turn=(0, 3, 0))
        # Plandeka przewieszona przez brzeg i przyciśnięta oponą.
        with m.at((1.4, 0, 0.45), (0, -3, 0)):
            m.box((2.9, 0.05, 4.4), (0, 0.11, 0), "blue_bright", bevel=0.015)
            m.prism([(-1.45, 0.05), (1.45, 0.05), (1.45, -0.42), (1.1, -0.3), (0.65, -0.5), (0.2, -0.32), (-0.3, -0.46), (-0.8, -0.28), (-1.45, -0.44)], 0.04, (0, 0.1, 2.2), "blue_bright")
            for x in (-1.1, 0.0, 1.1):
                m.box((0.04, 0.02, 4.3), (x, 0.155, 0), "can_blue", bevel=0)
        with m.at((1.6, 0.16, 0.4)):
            junk.tire(m, sides=12)
        with m.at((-2.4, 0.13, -1.4), (0, 25, 0)):
            m.box((0.4, 0.18, 0.2), (0, 0, 0), "block", bevel=0)
        # Talerz satelitarny z miednicy.
        parts.satellite_dish(m, (2.6, 0.45, -1.9), size=0.45, turn=(0, 25, 0))


def lights(m):
    """Sznur kolorowych żarówek nad wejściem. Zapala je wieczór."""
    points = [(-2.9 + i * 0.725, 2.3 - 0.2 * math.sin((i % 4) / 4 * math.pi), 2.42) for i in range(9)]
    m.tube(points, 0.014, "black", sides=3)
    for part, reach in (("Body", 0.0), ("LightBulbs", 0.012)):
        m.part = part
        for i, (x, y, z) in enumerate(points[1:-1]):
            color = ("can_red", "yellow_bright", "can_blue", "lime")[i % 4]
            m.ball((0.09 + reach, 0.13 + reach, 0.09 + reach), (x, y - 0.14, z), color, sides=6, rings=4)
    m.part = "Body"


def decor(m):
    # Plakat, zegar, który stanął o dziesiątej, i półka z butelkami.
    m.tile((0.62, 0.85), (-1.9, 1.5, -2.14), "can_yellow", tone=0.7, turn=(90, 0, 3))
    m.flat([(-0.2, -0.3), (0.2, -0.3), (0.14, 0.05), (-0.14, 0.05)], (-1.9, 1.5, -2.13), "can_red")
    m.ball((0.24, 0.26, 0.02), (-1.9, 1.52, -2.13), "skin", sides=8, rings=4)
    m.cylinder(0.2, 0.05, (-0.85, 1.95, -2.15), "white", sides=10, bevel=0, turn=(90, 0, 0))
    m.box((0.025, 0.12, 0.01), (-0.85, 1.95, -2.095), "black", bevel=0)
    m.box((0.025, 0.09, 0.01), (-0.85, 1.95, -2.09), "black", bevel=0, turn=(0, 0, 60))
    m.box((0.18, 0.05, 1.5), (-2.9, 1.35, -1.2), "wood_light", bevel=0)
    for i, color in enumerate(("bottle_green", "bottle_brown", "bottle_clear", "bottle_green", "can_red")):
        m.lathe([(0.045, 0), (0.045, 0.16), (0.018, 0.23), (0.018, 0.3)], (-2.9, 1.4, -1.8 + i * 0.27), color, sides=6)
    # Poroże z kierownicy od roweru nad wejściem do środka.
    m.tube([(2.2, 2.1, -2.12), (2.05, 2.2, -1.95), (1.85, 2.0, -1.9)], 0.025, "metal_light", sides=5)
    m.tube([(2.2, 2.1, -2.12), (2.35, 2.2, -1.95), (2.55, 2.0, -1.9)], 0.025, "metal_light", sides=5)
    m.prism([(-0.08, 0), (0.08, 0), (0.13, 0.24), (-0.13, 0.24)], 0.06, (2.2, 1.95, -2.13), "black")
