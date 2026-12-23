"""Śmietnik na kółkach: przepełniony, więc klapa się nie domyka i wystaje spod niej worek z butelką."""

import math

# Klapa kręci się na zawiasie z tyłu.
HINGE_Y = 0.955
HINGE_Z = -0.38
OPEN = 17


def on_lid(forward):
    """Punkt na spodzie klapy, `forward` metrów od zawiasu."""
    angle = math.radians(OPEN)
    return HINGE_Y + math.sin(angle) * forward, HINGE_Z + math.cos(angle) * forward


def build(m):
    # Pojemnik zwęża się ku dołowi, a przednia ścianka jest przez to pochylona o LEAN stopni.
    lean = 6.0
    m.box((0.64, 0.84, 0.6), (0, 0.08, 0.02), "green", bevel=0.05, top=(1.22, 1.24))
    m.box((0.86, 0.09, 0.82), (0, 0.87, 0.02), "green_dark", bevel=0.03)
    for x in (-0.17, 0.17):
        m.box((0.08, 0.36, 0.05), (x, 0.16, 0.335), "green", bevel=0.02, turn=(lean, 0, 0))
    m.box((0.36, 0.2, 0.02), (0, 0.6, 0.39), "white", bevel=0, turn=(lean, 0, -5))
    for y, width in ((0.725, 0.24), (0.655, 0.16)):
        m.box((width, 0.035, 0.012), (0, y, 0.402 + (y - 0.6) * 0.1), "green_dark", bevel=0, turn=(lean, 0, -5))

    for side in (-1, 1):
        m.cylinder(0.13, 0.09, (side * 0.33 + 0.045, 0.13, -0.3), "black", sides=10, bevel=0.022, turn=(0, 0, 90))
        m.cylinder(0.055, 0.11, (side * 0.33 + 0.055, 0.13, -0.3), "metal_light", sides=6, bevel=0, turn=(0, 0, 90))
        m.box((0.09, 0.1, 0.09), (side * 0.24, 0, 0.22), "black", bevel=0)
        m.box((0.06, 0.06, 0.16), (side * 0.25, 0.88, -0.45), "green_dark", bevel=0)
    m.cylinder(0.032, 0.62, (0.31, 0.91, -0.52), "green_dark", sides=6, bevel=0, turn=(0, 0, 90))

    # Ciemny prostokąt na wierzchu udaje wnętrze.
    m.box((0.72, 0.006, 0.68), (0, 0.958, 0.02), "black", bevel=0)
    m.ball((0.62, 0.3, 0.4), (-0.08, 0.82, 0.2), "black", sides=8, rings=5, wobble=0.06)
    m.lathe([(0.055, 0), (0.055, 0.19), (0.024, 0.27), (0.024, 0.36), (0.032, 0.365), (0.032, 0.4), (0, 0.4)],
            (0.24, 0.9, 0.18), "bottle_brown", sides=6, turn=(62, 0, -16))
    y, z = on_lid(0.43)
    m.box((0.9, 0.07, 0.88), (0, y, z), "green_dark", bevel=0.03, turn=(-OPEN, 0, 0), top=(0.94, 0.94))
    y, z = on_lid(0.8)
    m.box((0.34, 0.1, 0.07), (0, y, z), "green", bevel=0.014, turn=(-OPEN, 0, 0))
