"""Dom szczytem do drogi: poddasze obite deskami, balkonik i eternit na dachu. Okno na strychu jest od innego kompletu."""

import parts


def build(m):
    parts.path(m, "brick")
    m.box((9.12, 0.45, 8.12), (0, 0, 0), "roof_brown", bevel=0.03)
    openings = [(-2.75, 1.0, 1.5, 1.35), (2.75, 1.0, 1.5, 1.35)]
    m.part = "Walls"
    parts.wall(m, 9, 3.1, 0.2, (0, 0, 3.9), [(3.1, "tint")], openings)
    with m.at((0, 0, 0), (0, 180, 0)):
        parts.wall(m, 9, 3.1, 0.2, (0, 0, 3.9), [(3.1, "tint")], openings)
    for side in (-1, 1):
        with m.at((side * 4.4, 0, 0), (0, side * 90, 0)):
            parts.wall(m, 7.6, 3.1, 0.2, (0, 0, 0), [(3.1, "tint")], [(1.6, 1.0, 1.1, 1.2)])
    m.part = "Body"
    # Białe opaski wokół okien od ulicy.
    for x in (-2.75, 2.75):
        parts.frame(m, 1.9, 1.75, (x, 0.8, 4.0), "white", thick=0.2, depth=0.06, bevel=0)
        parts.home_window(m, (x, 1.0, 4.0), 1.5, 1.35, flowers="can_red", frame_color="wood")
        with m.at((0, 0, 0), (0, 180, 0)):
            parts.home_window(m, (x, 1.0, 4.0), 1.5, 1.35, frame_color="wood")
    for side in (-1, 1):
        with m.at((0, 0, 0), (0, side * 90, 0)):
            parts.home_window(m, (1.6, 1.0, 4.5), 1.1, 1.2, frame_color="wood")

    with m.at((0, 0, 0), (0, 90, 0)):
        parts.gables(m, 8, 9, 3.3, (0, 3.1, 0), color="wood_dark", part="Body", planks="wood_light")
        parts.gable_roof(m, 8, 9, 3.3, (0, 3.1, 0), kind="eternit", over=(0.45, 0.3), trim="wood_dark")
    attic(m)
    parts.home_door(m, (0, 0.2, 4.02), color="wine")
    parts.steps(m, (0, 0, 4.0), 1.6, count=2, rise=0.1)
    parts.chimney(m, (-1.4, 5.2, -1.6), 1.8, color="white")
    parts.antenna(m, (1.2, 5.4, -2.6), 1.8)
    # Winorośl na prawym rogu wspina się od dwudziestu lat.
    for i in range(13):
        high = 0.1 + i * 0.23
        m.ball((m.random.uniform(0.4, 0.75) * (1.15 - i * 0.045), 0.42, 0.3), (4.1 + m.random.uniform(-0.22, 0.18), high, 4.05), "leaves_dark" if i % 3 else "leaves",
               sides=6, rings=3, wobble=0.14)


def attic(m):
    # Drzwi na balkonik, na który nikt nie wychodzi, bo skrzypi.
    m.box((1.2, 1.75, 0.1), (0, 3.35, 4.1), "white", bevel=0)
    m.tile((0.98, 1.0), (0, 4.42, 4.155), "navy", tone=0.45, turn=(90, 0, 0))
    m.part = "LightWindows"
    m.tile((0.98, 1.0), (0, 4.42, 4.16), "window_light", tone=0.9, turn=(90, 0, 0))
    m.part = "Body"
    m.box((0.07, 1.0, 0.03), (0, 3.92, 4.165), "white", bevel=0)
    for side in (-1, 1):
        m.prism([(side * 0.49, 0), (side * 0.3, 0), (side * 0.16, 1.0), (side * 0.49, 1.0)][::side], 0.01, (0, 3.92, 4.165), "white")
    m.box((2.5, 0.12, 0.8), (0, 3.08, 4.4), "wood", bevel=0.015)
    for i in range(8):
        m.box((0.2, 0.68, 0.05), (-1.1 + i * 0.314, 3.24, 4.76), "wood", bevel=0)
    m.box((2.5, 0.09, 0.1), (0, 3.92, 4.76), "wood_light", bevel=0)
    for side in (-1, 1):
        m.box((0.08, 0.09, 0.75), (side * 1.2, 3.92, 4.42), "wood_light", bevel=0)
        m.box((0.09, 0.8, 0.09), (side * 1.2, 3.18, 4.76), "wood_light", bevel=0)
        m.rod((side * 1.05, 2.5, 4.02), (side * 1.05, 3.1, 4.65), 0.05, "wood", sides=4)
