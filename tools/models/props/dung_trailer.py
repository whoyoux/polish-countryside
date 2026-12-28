"""Rozrzutnik, czyli przyczepa na gnój: jedna burta z innego kompletu i widły na wierzchu. Ładunek (od y = 0,7) dokłada gra."""


def build(m):
    m.box((1.8, 0.12, 3.0), (0, 0.58, 0), "metal_dark", bevel=0)
    for side in (-1, 1):
        for i in range(2):
            m.box((0.07, 0.22, 3.05), (side * 0.9, 0.7 + i * 0.235, 0), "wood_light" if side > 0 and i == 1 else "blue", bevel=0)
        for z in (-1.35, 0, 1.35):
            m.box((0.05, 0.5, 0.09), (side * 0.955, 0.66, z), "metal", bevel=0)
        for z in (-0.85, 0.85):
            m.cylinder(0.36, 0.22, (side * 0.62, 0.36, z), "black", sides=10, bevel=0, turn=(0, 0, -90 * side))
            m.cylinder(0.19, 0.03, (side * 0.84, 0.36, z), "can_red", sides=8, bevel=0, turn=(0, 0, -90 * side))
    for z in (-1.5, 1.5):
        m.box((1.76, 0.46, 0.07), (0, 0.7, z), "blue", bevel=0.012)
    for side in (-1, 1):
        m.rod((side * 0.5, 0.55, 1.45), (0, 0.42, 2.25), 0.04, "metal_dark", sides=5)
    m.lathe([(0.05, 0), (0.1, 0), (0.1, 0.04), (0.05, 0.04)], (0, 0.4, 2.32), "metal_dark", sides=7, caps=False)
    # Widły oparte o burtę.
    m.rod((0.99, 0.32, -1.15), (0.99, 1.75, -0.75), 0.022, "wood_light", sides=5)
    m.rod((0.99, 0.3, -1.28), (0.99, 0.36, -1.02), 0.018, "metal", sides=4)
    for z in (-1.28, -1.15, -1.02):
        m.rod((0.99, 0.33 - (z + 1.28) * -0.2, z), (0.99, 0.02, z - 0.1), 0.014, "metal", sides=4)
