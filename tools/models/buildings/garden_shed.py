"""Altanka na działce: deski, eternit po znajomości, skrzynka z pelargonią i serduszko w drzwiach. Bryła 3 na 2,4 metra."""

import parts

WIDE, HIGH, DEEP, RIDGE = 3.0, 2.2, 2.4, 0.9
DOOR, WINDOW = -0.6, 0.7


def build(m):
    m.box((WIDE + 0.12, 0.14, DEEP + 0.12), (0, 0, 0), "stone", bevel=0)
    m.part = "Walls"
    with m.shade(0, HIGH):
        for side in (0, 180):
            with m.at((0, 0, 0), (0, side, 0)):
                boards(m, WIDE, 10, DEEP / 2)
        for side in (90, -90):
            with m.at((0, 0, 0), (0, side, 0)):
                boards(m, DEEP, 8, WIDE / 2)
    m.part = "Body"
    parts.gables(m, WIDE, DEEP, RIDGE, (0, HIGH, 0))
    parts.gable_roof(m, WIDE, DEEP, RIDGE, (0, HIGH, 0), kind="eternit", over=(0.25, 0.25), trim="white")
    for x in (-1.48, 1.48):
        for z in (-1.18, 1.18):
            m.box((0.13, HIGH, 0.13), (x, 0.02, z), "white", bevel=0)
    door(m)
    window(m)
    # Zapasowa deska przybita na krzyż i kawałek rynny do wanny na deszczówkę.
    m.box((0.95, 0.14, 0.04), (-1.52, 0.7, 0.1), "wood_light", bevel=0, turn=(0, 90, 24))
    parts.gutter(m, WIDE + 0.4, (0, HIGH - 0.09, DEEP / 2 + 0.29))
    m.rod((-WIDE / 2 - 0.12, HIGH - 0.1, DEEP / 2 + 0.29), (-WIDE / 2 - 0.12, 0.85, DEEP / 2 + 0.16), 0.045, "metal", sides=5)


def boards(m, width, count, out):
    step = width / count
    for i in range(count):
        m.box((step - 0.025, HIGH - 0.06, 0.1), (-width / 2 + (i + 0.5) * step, 0.06, out - 0.05 - 0.018 * (i * 7 % 3 == 1)), "tint", bevel=0)
    m.box((width - 0.12, HIGH - 0.06, 0.02), (0, 0.06, out - 0.11), "wood_dark", bevel=0)


def door(m):
    z = DEEP / 2
    parts.frame(m, 0.96, 1.92, (DOOR, 0.1, z + 0.03), "white", thick=0.09, depth=0.1, bevel=0, sill=False)
    m.box((0.8, 1.8, 0.06), (DOOR, 0.1, z + 0.01), "wood", bevel=0)
    for y in (0.42, 1.5):
        m.box((0.74, 0.13, 0.04), (DOOR, y, z + 0.05), "wood_light", bevel=0)
    m.prism([(0, -0.1), (0.1, 0.01), (0.085, 0.08), (0.04, 0.09), (0, 0.045), (-0.04, 0.09), (-0.085, 0.08), (-0.1, 0.01)], 0.02, (DOOR, 1.2, z + 0.05), "black")
    m.box((0.05, 0.14, 0.05), (DOOR + 0.3, 0.92, z + 0.06), "metal_light", bevel=0)
    m.box((0.95, 0.08, 0.35), (DOOR, 0, z + 0.2), "concrete", bevel=0)


def window(m):
    z = DEEP / 2
    m.tile((0.72, 0.62), (WINDOW, 1.31, z + 0.012), "navy", tone=0.45, turn=(90, 0, 0))
    m.part = "LightWindows"
    m.tile((0.72, 0.62), (WINDOW, 1.31, z + 0.018), "window_light", tone=0.9, turn=(90, 0, 0))
    m.part = "Body"
    parts.frame(m, 0.86, 0.76, (WINDOW, 0.93, z + 0.03), "white", thick=0.08, depth=0.09, bevel=0)
    m.box((0.05, 0.62, 0.05), (WINDOW, 1.0, z + 0.03), "white", bevel=0)
    # Firanka z dwóch pół.
    for side in (-1, 1):
        m.flat([(side * 0.34, 0.3), (side * 0.03, 0.3), (side * 0.24, -0.26), (side * 0.34, -0.26)], (WINDOW, 1.31, z + 0.025), "white")
    m.box((0.84, 0.16, 0.2), (WINDOW, 0.74, z + 0.11), "roof_red", bevel=0.015)
    for i, color in enumerate(("can_red", "pink_bright", "can_red", "white")):
        x = WINDOW - 0.3 + i * 0.2
        m.ball((0.24, 0.16, 0.2), (x, 0.86, z + 0.12), "green", sides=5, rings=3)
        m.ball((0.15, 0.12, 0.15), (x + 0.02, 0.97, z + 0.14), color, sides=5, rings=3)
