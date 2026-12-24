"""Stolik do gry o puszki: odwrócona skrzynka po piwie, a na niej stare drzwiczki od szafki z gazetą zamiast obrusa."""

import parts

TOP = 0.3


def build(m):
    wide, tall, deep = parts.CRATE
    # Skrzynka do góry dnem: pełne dno jest u góry, obręcz przy ziemi.
    m.box((wide - 0.03, tall * 0.55, deep - 0.03), (0, tall * 0.45, 0), "blue_bright", bevel=0.012)
    for y in (0, tall - 0.07):
        for side in (-1, 1):
            m.box((wide, 0.07, 0.035), (0, y, side * (deep / 2 - 0.0175)), "blue_bright", bevel=0)
            m.box((0.035, 0.07, deep - 0.06), (side * (wide / 2 - 0.0175), y, 0), "blue_bright", bevel=0)
    for x in (-1, 1):
        for z in (-1, 1):
            m.box((0.05, tall - 0.1, 0.05), (x * (wide / 2 - 0.027), 0.05, z * (deep / 2 - 0.027)), "blue_bright", bevel=0)
    # Blat z trzech desek na dwóch listwach. Jedna deska jest z innej bajki.
    for i, color in enumerate(("wood_light", "wood", "wood_light")):
        m.box((0.92, 0.028, 0.235), (0.01 * (i - 1), TOP, (i - 1) * 0.24), color, bevel=0.006)
    for x in (-0.33, 0.33):
        for z in (-0.3, 0.0, 0.3):
            m.cylinder(0.011, 0.006, (x, TOP + 0.026, z), "metal", sides=6, bevel=0)
    # Gazeta, trochę krzywo.
    m.box((0.62, 0.004, 0.46), (0.02, TOP + 0.03, 0.01), "white", bevel=0, turn=(0, 5, 0))
    m.box((0.24, 0.001, 0.05), (-0.13, TOP + 0.034, 0.0), "red", bevel=0, turn=(0, 5, 0))
    for row in range(3):
        m.box((0.2, 0.001, 0.012), (0.15, TOP + 0.034, -0.03 + row * 0.03), "grey_dark", bevel=0, turn=(0, 5, 0))
    # Zakrętka jako popielniczka i niedopałek.
    m.cylinder(0.035, 0.02, (0.4, TOP + 0.028, 0.02), "metal_light", sides=10, bevel=0)
    m.rod((0.39, TOP + 0.052, 0.02), (0.44, TOP + 0.056, 0.035), 0.006, "white", sides=5)
