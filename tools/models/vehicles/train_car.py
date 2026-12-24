"""Człon osobowego: żółto-niebieski, z zapachem ogrzewania. Długość 8.3 wzdłuż Z, kabina jest w train_cab. Drzwi w Z = ±2.2."""

LONG = 8.3
LOW, HIGH = 0.95, 3.4


def side_plate(m, side, size, pos, color, tone=0.6):
    m.tile(size, (side * 1.352, pos[0] + size[1] / 2, pos[1]), color, tone, turn=(90, side * 90, 0))


def shell(m, cab=False):
    m.part = "Body"
    with m.shade(0.4, 3.6):
        m.box((2.3, 0.45, LONG - 0.6), (0, 0.5, 0), "metal_dark", bevel=0)
        m.box((2.7, 0.62, LONG), (0, LOW, 0), "blue", bevel=0)
        m.box((2.7, 0.5, LONG), (0, LOW + 0.62, 0), "yellow", bevel=0)
        # Pas okien jest cofnięty, a słupki leżą na szybach.
        m.box((2.62, 0.82, LONG - 0.06), (0, 2.07, 0), "navy", bevel=0)
        m.box((2.7, 0.52, LONG), (0, 2.88, 0), "yellow", bevel=0)
        m.box((2.7, 0.22, LONG), (0, HIGH, 0), "metal_light", bevel=0, top=(0.72, 0.98))
    for side in (-1, 1):
        for z in (-4.0, -3.3, -1.1, 0.0, 1.1, 3.3, 4.0):
            m.box((0.05, 0.84, 0.16 if abs(z) < 3.9 else 0.3), (side * 1.325, 2.06, z), "yellow", bevel=0)
        for z in (-2.2, 2.2):
            side_plate(m, side, (1.24, 1.92), (0.98, z), "red", 0.55)
            for shift in (-0.3, 0.3):
                m.tile((0.42, 0.75), (side * 1.358, 2.4, z + shift), "sky", tone=0.35, turn=(90, side * 90, 0))
            m.box((0.012, 1.92, 0.04), (side * 1.355, 0.98, z), "black", bevel=0)
            m.box((0.24, 0.05, 1.1), (side * 1.3, 0.62, z), "metal", bevel=0)
        # Firanka wciągnięta przez uchylone okno i graffiti z miłości.
        m.box((0.03, 0.3, 0.24), (side * 1.36, 2.3, 0.55), "white", bevel=0, turn=(0, 0, side * 16))
        for i, color in enumerate(("shell_pink", "white", "shell_pink")):
            side_plate(m, side, (0.34, 0.34 - 0.06 * i), (1.12 + 0.05 * i, -0.5 + i * 0.44), color, 0.8)
    for x in (-0.75, 0.75):
        for z in (-2.9, -1.9, 1.9, 2.9):
            m.lathe([(0.42, 0), (0.42, 0.1)], (x - 0.05, 0.42, z), "rust", sides=9, turn=(0, 0, -90))
    m.box((0.9, 0.2, 1.4), (0, HIGH + 0.2, -1.0), "metal", bevel=0)
    m.part = "LightInside"
    for side in (-1, 1):
        for z in (-3.65, -0.55, 0.55, 3.65):
            side_plate(m, side, (0.5 if abs(z) > 1 else 0.8, 0.3), (2.5, z), "light_warm", 0.9)
    m.part = "Body"


def build(m):
    shell(m)
    # Harmonijka do następnego członu.
    for i in range(3):
        m.box((1.7 - 0.12 * (i % 2), 2.2, 0.16), (0, 0.95, LONG / 2 + 0.1 + i * 0.16), "black", bevel=0)
