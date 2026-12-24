"""Dom z dobudówką: wyższa część pod eternitem, a obok kuchnia, którą szwagier dostawił w dwa weekendy."""

import parts

MAIN = -1.45
ANNEX = 3.05


def build(m):
    parts.path(m, "concrete")
    m.box((9.1, 0.4, 8.1), (0, 0, 0), "concrete", bevel=0.03)
    front = [(-1.65, 1.0, 1.3, 1.3)]
    m.part = "Walls"
    parts.wall(m, 6.1, 3.5, 0.2, (MAIN, 0, 3.9), [(3.5, "tint")], front)
    with m.at((0, 0, 0), (0, 180, 0)):
        parts.wall(m, 6.1, 3.5, 0.2, (-MAIN, 0, 3.9), [(3.5, "tint")], [(-1.3, 1.0, 1.3, 1.3), (1.3, 1.0, 1.3, 1.3)])
    with m.at((-4.4, 0, 0), (0, -90, 0)):
        parts.wall(m, 7.6, 3.5, 0.2, (0, 0, 0), [(3.5, "tint")], [(-1.4, 1.0, 1.1, 1.2), (1.4, 1.0, 1.1, 1.2)])
    m.box((0.2, 3.5, 7.6), (1.5, 0, 0), "tint", bevel=0)
    m.part = "Body"
    parts.home_window(m, (MAIN - 1.65, 1.0, 4.0), 1.3, 1.3, flowers="pink_bright")
    with m.at((0, 0, 0), (0, 180, 0)):
        for x in (-1.3, 1.3):
            parts.home_window(m, (-MAIN + x, 1.0, 4.0), 1.3, 1.3)
    with m.at((0, 0, 0), (0, -90, 0)):
        for z in (-1.4, 1.4):
            parts.home_window(m, (z, 1.0, 4.5), 1.1, 1.2)
    parts.gables(m, 6.1, 8, 2.5, (MAIN, 3.5, 0), planks="wood_light")
    parts.gable_roof(m, 6.1, 8, 2.5, (MAIN, 3.5, 0), kind="eternit", over=(0.35, 0.5), trim="wood_dark")
    parts.chimney(m, (-2.6, 4.7, -1.3), 1.9)
    parts.antenna(m, (0.6, 5.2, -0.4), 1.6)
    parts.home_door(m, (0, 0.2, 4.02), color="can_green_dark")
    parts.steps(m, (0, 0, 4.0), 1.5, count=2, rise=0.1)
    with m.at((0, 2.62, 4.0), (18, 0, 0)):
        for i in range(5):
            m.box((0.4, 0.04, 1.0), (-0.8 + i * 0.4, 0.0, 0.5), "sky" if i % 2 else "teal", bevel=0)
    for side in (-0.85, 0.85):
        m.rod((side, 2.1, 4.02), (side, 2.38, 4.8), 0.03, "metal_dark", sides=4)
    annex(m)
    parts.gutter(m, 6.7, (MAIN, 3.22, 4.52))
    parts.downpipe(m, -4.38, 4.0, 3.2)


def annex(m):
    # Dobudówka z cegły, każda ściana z innej palety.
    wide = 2.95
    m.box((wide, 2.5, 7.4), (ANNEX, 0, -0.1), "brick", bevel=0.02)
    for i in range(6):
        for j in range(5):
            if (i + j * 2) % 3:
                m.tile((0.42, 0.17), (ANNEX - 1.2 + i * 0.47 + (j % 2) * 0.13, 0.62 + j * 0.44, 3.606), "sausage", tone=0.35 + 0.1 * (i % 3), turn=(90, 0, 0))
    m.box((1.15, 1.0, 0.1), (ANNEX + 0.1, 1.08, 3.6), "white", bevel=0)
    with m.at((0, 0, 0.0)):
        m.tile((0.95, 0.8), (ANNEX + 0.1, 1.58, 3.66), "navy", tone=0.5, turn=(90, 0, 0))
        m.part = "LightWindows"
        m.tile((0.95, 0.8), (ANNEX + 0.1, 1.58, 3.665), "window_light", tone=0.9, turn=(90, 0, 0))
        m.part = "Body"
        m.box((0.95, 0.22, 0.02), (ANNEX + 0.1, 1.76, 3.675), "white", bevel=0)
        m.box((0.06, 0.8, 0.03), (ANNEX + 0.1, 1.18, 3.675), "white", bevel=0)
    # Dach jednospadowy z blachy, przyciśnięty oponą i cegłą.
    with m.at((1.6, 3.12, -0.1), (0, 90, 0)), m.at((0, 0, 0), (12, 0, 0)):
        parts.roof_side(m, 8.0, 3.25, "sheet", color="metal")
        m.box((1.3, 0.03, 1.2), (2.2, 0.03, 1.7), "rust", bevel=0)
        m.lathe([(0.2, 0), (0.33, 0.02), (0.36, 0.09), (0.33, 0.16), (0.2, 0.18)], (-1.4, 0.03, 1.9), "black", sides=10)
        m.box((0.4, 0.14, 0.2), (0.6, 0.04, 2.6), "brick", bevel=0, turn=(0, 25, 0))
    m.prism([(-1.475, 0), (1.475, 0), (-1.475, 0.62)], 7.38, (ANNEX, 2.5, -0.1), "brick")
    # Rura od kozy wychodzi przez ścianę.
    m.rod((4.4, 2.0, -1.8), (4.85, 2.0, -1.8), 0.08, "metal_dark", sides=6)
    m.rod((4.8, 1.95, -1.8), (4.8, 3.6, -1.8), 0.08, "metal_dark", sides=6)
    m.cylinder(0.16, 0.1, (4.8, 3.6, -1.8), "metal_dark", top=0.03, sides=6, bevel=0)
