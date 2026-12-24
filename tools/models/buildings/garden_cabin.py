"""Altanka z tego, co zostało po remoncie bloku: płyta, papa, balkonowe drzwi, satelita. Bryła ta sama co w garden_shed."""

import parts

WIDE, HIGH, DEEP, RIDGE = 3.0, 2.2, 2.4, 0.9
DOOR, WINDOW = -0.6, 0.7


def build(m):
    for x in (-1.35, 0, 1.35):
        m.box((0.35, 0.16, DEEP + 0.1), (x, 0, 0), "block", bevel=0)
    m.part = "Walls"
    m.box((WIDE, HIGH - 0.1, DEEP), (0, 0.1, 0), "tint", bevel=0.03)
    m.part = "Body"
    # Listwy na łączeniach płyt i jedna płyta z innego kompletu.
    z = DEEP / 2
    for x in (-1.46, -0.02, 1.46):
        for side in (-1, 1):
            m.box((0.1, HIGH - 0.1, 0.05), (x, 0.1, side * (z + 0.01)), "wood_light", bevel=0)
    for side in (-1, 1):
        for at in (-1.15, 0.0, 1.15):
            m.box((0.05, HIGH - 0.1, 0.1), (side * (WIDE / 2 + 0.01), 0.1, at), "wood_light", bevel=0)
    m.box((0.03, 0.95, 1.02), (-WIDE / 2 - 0.005, 0.25, 0.58), "wood_grey", bevel=0)
    m.box((1.36, 0.8, 0.03), (0.72, 0.12, z + 0.005), "metal", bevel=0)
    parts.gables(m, WIDE, DEEP, RIDGE, (0, HIGH, 0), planks="wood_light")
    parts.gable_roof(m, WIDE, DEEP, RIDGE, (0, HIGH, 0), kind="sheet", over=(0.25, 0.25), trim="wood")
    door(m)
    # Okno z pociągu: szerokie, z zaokrąglonymi rogami i jedną zasłonką.
    m.box((1.0, 0.72, 0.06), (WINDOW, 1.0, z + 0.02), "metal_light", bevel=0.03)
    m.tile((0.84, 0.56), (WINDOW, 1.36, z + 0.053), "navy", tone=0.45, turn=(90, 0, 0))
    m.part = "LightWindows"
    m.tile((0.84, 0.56), (WINDOW, 1.36, z + 0.057), "window_light", tone=0.9, turn=(90, 0, 0))
    m.part = "Body"
    m.flat([(-0.42, 0.28), (-0.1, 0.28), (-0.2, -0.28), (-0.42, -0.28)], (WINDOW, 1.36, z + 0.062), "can_orange")
    m.box((0.84, 0.04, 0.03), (WINDOW, 1.48, z + 0.06), "metal_light", bevel=0)
    parts.satellite_dish(m, (1.15, 2.35, z + 0.05), size=0.32, turn=(0, 20, 0))
    # Łata z papy i cegła, która ją trzyma.
    slope = 36.9
    with m.at((0, HIGH + RIDGE + 0.06, 0), (slope, 0, 0)):
        m.box((0.9, 0.03, 0.7), (-0.8, 0.06, 0.85), "grey_dark", bevel=0, turn=(0, 7, 0))
        m.box((0.24, 0.1, 0.13), (-0.8, 0.09, 0.8), "brick", bevel=0, turn=(0, 30, 0))


def door(m):
    """Drzwi balkonowe z szybą od góry do dołu, trochę za wysokie."""
    z = DEEP / 2
    parts.frame(m, 0.94, 1.94, (DOOR, 0.12, z + 0.03), "white", thick=0.1, depth=0.1, bevel=0)
    m.box((0.76, 0.62, 0.05), (DOOR, 0.2, z + 0.02), "white", bevel=0)
    m.tile((0.72, 1.12), (DOOR, 1.4, z + 0.04), "sky", tone=0.35, turn=(90, 0, 0))
    m.box((0.76, 0.08, 0.06), (DOOR, 0.8, z + 0.03), "white", bevel=0)
    m.box((0.05, 0.16, 0.06), (DOOR + 0.36, 0.95, z + 0.09), "gold", bevel=0)
    m.box((0.8, 0.12, 0.34), (DOOR, 0, z + 0.2), "block", bevel=0)
    # Wycieraczka z linoleum.
    m.box((0.7, 0.02, 0.3), (DOOR, 0.12, z + 0.21), "can_green_dark", bevel=0)
