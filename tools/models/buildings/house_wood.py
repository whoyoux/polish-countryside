"""Stary drewniany dom: podcień z furtką, malowane okiennice i dach z gontów, w którym paru już brakuje."""

import parts


def build(m):
    parts.path(m, "stone")
    m.box((9.1, 0.38, 8.1), (0, 0, 0), "stone", bevel=0.05)
    # Podcień: ściana z drzwiami jest cofnięta o 1.3 m, a z przodu zamyka go barierka.
    logs(m, 2.75, (-3.125, 0, 3.9), [(-0.05, 1.0, 1.2, 1.2)])
    logs(m, 2.75, (3.125, 0, 3.9), [(0.05, 1.0, 1.2, 1.2)])
    logs(m, 3.5, (0, 0, 2.6), [])
    with m.at((0, 0, 0), (0, 180, 0)):
        logs(m, 9, (0, 0, 3.9), [(-2.6, 1.0, 1.2, 1.2), (2.6, 1.0, 1.2, 1.2)])
    for side in (-1, 1):
        with m.at((side * 4.4, 0, 0), (0, side * 90, 0)):
            logs(m, 7.6, (0, 0, 0), [(0, 1.0, 1.1, 1.1)])
        with m.at((side * 1.75, 0, 3.3), (0, -side * 90, 0)):
            logs(m, 1.4, (0, 0, 0), [])
    for x in (-4.5, 4.5):
        for z in (-4.0, 4.0):
            m.box((0.26, 2.85, 0.26), (x * 0.985, 0.35, z * 0.985), "wood_dark", bevel=0)

    for x in (-3.175, 3.175):
        parts.home_window(m, (x, 1.0, 4.0), 1.2, 1.2, shutters="can_blue", flowers="can_red", sill="wood_light")
    with m.at((0, 0, 0), (0, 180, 0)):
        for x in (-2.6, 2.6):
            parts.home_window(m, (x, 1.0, 4.0), 1.2, 1.2, sill="wood_light")
    for side in (-1, 1):
        with m.at((0, 0, 0), (0, side * 90, 0)):
            parts.home_window(m, (0, 1.0, 4.5), 1.1, 1.1, sill="wood_light", shutters="can_blue")

    porch(m)
    parts.gables(m, 9, 8, 3.1, (0, 3.2, 0), color="wood_dark", part="Body", planks="wood")
    parts.gable_roof(m, 9, 8, 3.1, (0, 3.2, 0), kind="shingle", trim="wood_light")
    # Nowe gonty w miejscu starych i jedna łata z blachy.
    with m.at((0, 6.36, 0), (37.8, 0, 0)):
        for x, z in ((-3.1, 1.35), (-2.7, 1.35), (1.9, 3.4), (3.3, 2.4)):
            m.box((0.36, 0.05, 0.5), (x, 0.075, z), "wood_light", bevel=0, turn=(-5, 0, 0))
        m.box((0.95, 0.03, 0.8), (-0.9, 0.085, 2.95), "metal_light", bevel=0, turn=(-5, 4, 0))
    # Okienka na strychu i pazdury na szczytach.
    for side in (-1, 1):
        with m.at((side * 4.5, 0, 0), (0, side * 90, 0)):
            m.box((0.8, 0.8, 0.12), (0, 3.9, 0.08), "white", bevel=0)
            m.tile((0.62, 0.62), (0, 4.3, 0.145), "navy", tone=0.4, turn=(90, 0, 0))
            m.box((0.06, 0.62, 0.03), (0, 3.99, 0.15), "white", bevel=0)
            for lean in (-24, 24):
                m.box((0.12, 0.6, 0.06), (0, 6.2, 0.43), "wood_light", bevel=0, turn=(0, 0, lean))
    parts.chimney(m, (1.2, 5.3, -0.9), 1.8, color="white")


def logs(m, width, pos, openings):
    """Ściana z poziomych bali: tło w kolorze domu i jaśniejsze szpary uszczelnione wapnem."""
    x, y, z = pos
    m.part = "Walls"
    parts.wall(m, width, 3.2, 0.2, pos, [(3.2, "tint")], openings)
    m.part = "Body"
    for i in range(6):
        level = 0.72 + i * 0.44
        left = -width / 2
        for center, low, wide, tall in [*sorted(openings), (width, 0, width, 9)]:
            covered = low - 0.05 < level < low + tall + 0.05
            right = center - wide / 2 if covered else (left if center < width else width / 2)
            if center >= width:
                right = width / 2
            if covered or center >= width:
                if right - left > 0.05:
                    m.tile((right - left, 0.05), (x + (left + right) / 2, y + level, z + 0.104), "wood_dark", tone=0.35, turn=(90, 0, 0))
                left = center + wide / 2


def porch(m):
    parts.home_door(m, (0, 0.38, 2.72), color="can_blue", trim="white", glass=False)
    m.box((3.5, 0.06, 1.3), (0, 0.36, 3.35), "wood_light", bevel=0)
    m.box((3.6, 0.14, 1.5), (0, 3.06, 3.3), "wood_dark", bevel=0)
    for x in (-0.78, 0.78):
        m.box((0.17, 2.75, 0.17), (x, 0.36, 3.88), "white", bevel=0)
        for side in (-1, 1):
            m.rod((x, 2.55, 3.88), (x + side * 0.4, 2.98, 3.88), 0.045, "white", sides=4)
    m.box((3.5, 0.2, 0.16), (0, 2.94, 3.88), "white", bevel=0)
    for side in (-1, 1):
        center = side * 1.27
        m.box((0.92, 0.09, 0.1), (center, 1.2, 3.9), "white", bevel=0)
        m.box((0.92, 0.07, 0.08), (center, 0.5, 3.9), "white", bevel=0)
        for i in range(4):
            m.box((0.12, 0.62, 0.05), (center - 0.33 + i * 0.22, 0.56, 3.9), "white", bevel=0)
    # Furtka z serduszkiem.
    m.box((1.32, 0.75, 0.06), (0, 0.46, 3.95), "can_blue", bevel=0.012)
    m.prism([(0, -0.15), (0.15, 0.02), (0.13, 0.12), (0.06, 0.13), (0, 0.07), (-0.06, 0.13), (-0.13, 0.12), (-0.15, 0.02)], 0.02, (0, 0.86, 3.985), "white")
    parts.steps(m, (0, 0, 4.0), 1.5, count=2, rise=0.12)
    m.box((0.55, 0.42, 0.5), (1.25, 0.42, 3.2), "wood", bevel=0.02)
