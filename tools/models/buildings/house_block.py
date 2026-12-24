"""Dom z pustaków, budowany od dwunastu lat. Od ulicy ma już tynk, z boków jeszcze nie, a na piętrze straszą zbrojenia."""

import parts


def build(m):
    parts.path(m, "block")
    m.box((9.1, 0.4, 8.1), (0, 0, 0), "concrete", bevel=0.02)
    openings = [(-2.75, 0.95, 1.7, 1.35), (2.75, 0.95, 1.7, 1.35)]
    m.part = "Walls"
    parts.wall(m, 9, 3.0, 0.2, (0, 0, 3.9), [(3.0, "tint")], openings)
    m.part = "Body"
    with m.at((0, 0, 0), (0, 180, 0)):
        parts.wall(m, 9, 3.0, 0.2, (0, 0, 3.9), [(3.0, "block")], openings)
        for x, _, wide, tall in openings:
            parts.home_window(m, (x, 0.95, 4.0), wide, tall)
    parts.home_window(m, (-2.75, 0.95, 4.0), 1.7, 1.35, bars=(-0.25,))
    parts.home_window(m, (2.75, 0.95, 4.0), 1.7, 1.35, bars=(0.25,), flowers="yellow_bright")
    for side in (-1, 1):
        with m.at((side * 4.4, 0, 0), (0, side * 90, 0)):
            m.box((7.6, 3.0, 0.2), (0, 0, 0), "block", bevel=0)
            parts.blocks(m, 7.7, 2.55, (0, 0.42, 0.105))
    # Strop i zaczęte piętro.
    m.box((9.3, 0.24, 8.3), (0, 3.0, 0), "concrete", bevel=0.02)
    upper(m)
    parts.home_door(m, (0, 0.2, 4.02), color="brick", trim="wood_light", glass=False)
    parts.steps(m, (0, 0, 4.0), 1.6, count=2, rise=0.1)
    # Daszek nad drzwiami z tego, co zostało.
    with m.at((0, 2.55, 4.0), (14, 0, 0)):
        m.box((1.9, 0.05, 1.0), (0, 0, 0.5), "teal", bevel=0)
    for side in (-0.8, 0.8):
        m.rod((side, 2.1, 4.02), (side, 2.36, 4.8), 0.03, "wood", sides=4)
    # Taczka zaprawy na ścianie: granica tynku.
    with m.at((4.5, 0, 0), (0, 90, 0)):
        m.part = "Walls"
        m.prism([(-3.95, 0.4), (-3.1, 0.4), (-3.35, 1.0), (-2.9, 1.6), (-3.3, 2.2), (-3.05, 2.7), (-3.3, 3.0), (-3.95, 3.0)], 0.04, (0, 0, 0.01), "tint")
        m.part = "Body"
    parts.satellite_dish(m, (-4.15, 2.45, 4.0), turn=(0, -15, 0))


def upper(m):
    # Lewa połowa ma już dach, prawa czeka na lepsze czasy.
    m.part = "Body"
    parts.blocks(m, 4.8, 1.05, (-2.05, 3.24, 4.0), rows=3)
    for x, z, wide, deep in ((-2.05, 3.89, 4.8, 0.2), (-2.05, -3.9, 4.8, 0.2), (-4.35, 0, 0.2, 7.6), (0.25, 0, 0.2, 7.6)):
        m.box((wide, 1.05, deep), (x, 3.24, z), "block", bevel=0)
    with m.at((-4.45, 0, 0), (0, -90, 0)):
        parts.blocks(m, 7.7, 1.05, (0, 3.24, 0.01), rows=3)
    with m.at((0.35, 0, 0), (0, 90, 0)):
        parts.blocks(m, 7.7, 1.05, (0, 3.24, 0.01), rows=3)
    parts.gables(m, 4.8, 8, 1.7, (-2.05, 4.29, 0), color="block", part="Body")
    parts.gable_roof(m, 4.8, 8, 1.7, (-2.05, 4.29, 0), kind="sheet", over=(0.3, 0.45), trim="wood_light")
    # Okno zabite folią.
    m.box((1.5, 0.75, 0.06), (-2.4, 3.4, 4.02), "wood_light", bevel=0)
    m.tile((1.32, 0.58), (-2.4, 3.775, 4.055), "sky", tone=0.5, turn=(90, 0, 0))
    m.box((1.75, 0.09, 0.04), (-2.4, 3.72, 4.07), "wood", bevel=0, turn=(0, 0, 21))
    # Słupki ze zbrojeniem, w tym jeden z wiechą.
    for x, z in ((4.3, 3.8), (4.3, -3.8), (4.3, 0), (2.3, 3.8)):
        m.box((0.32, 0.6, 0.32), (x, 3.24, z), "concrete", bevel=0.015)
        for dx in (-0.09, 0.09):
            for dz in (-0.09, 0.09):
                m.rod((x + dx, 3.8, z + dz), (x + dx * 1.6, 4.55, z + dz * 1.3), 0.018, "rust", sides=3)
    m.box((0.9, 0.5, 0.75), (2.7, 3.24, 1.0), "block_dark", bevel=0)
    m.box((0.8, 0.25, 0.7), (2.75, 3.74, 1.0), "block", bevel=0, turn=(0, 14, 0))
    m.cylinder(0.32, 0.5, (3.4, 3.24, -1.4), "can_blue", sides=9, bevel=0)
    parts.chimney(m, (-1.2, 5.0, -1.2), 1.7)


