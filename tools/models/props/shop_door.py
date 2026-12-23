"""Skrzydło drzwi sklepu: czerwona rama, szyba z prętami i tabliczka. Zawiasy są z lewej, na x = -0.6."""

import parts


def build(m):
    parts.frame(m, 1.2, 2.32, (0, 0, 0), "red", thick=0.16, depth=0.08)
    m.box((0.88, 0.72, 0.05), (0, 0.16, 0), "red", bevel=0)
    m.box((0.62, 0.46, 0.075), (0, 0.29, 0), "red", bevel=0.02)
    m.box((0.88, 0.1, 0.07), (0, 0.86, 0), "red", bevel=0.01)
    for i in range(3):
        m.box((0.03, 1.2, 0.03), (-0.22 + i * 0.22, 0.96, -0.025), "white", bevel=0)
    for side in (-1, 1):
        m.rod((0.52, 0.95, side * 0.085), (0.52, 1.3, side * 0.085), 0.022, "metal_light", sides=6)
        for y in (0.97, 1.28):
            m.rod((0.52, y, side * 0.03), (0.52, y, side * 0.085), 0.014, "metal_light", sides=4, caps=False)
    # Tabliczka, na której gra pisze: środek (0, 1.56, 0.04).
    m.box((0.6, 0.22, 0.02), (0, 1.45, 0.025), "white", bevel=0)
    for x in (-0.24, 0.24):
        m.rod((x, 1.66, 0.03), (0, 1.86, 0.02), 0.006, "wood_light", sides=3, caps=False)
    m.part = "Glass"
    m.box((0.88, 1.2, 0.015), (0, 0.96, 0), "blue_light", bevel=0)
