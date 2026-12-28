"""Tablica gminna na dwóch słupkach, z daszkiem. Lico jest przy z = 0,03: tytuł gra pisze w (0, 1.8, 0.05), a treść w (0, 1.38, 0.05)."""


def build(m):
    for x, tall in ((-0.86, 2.04), (0.86, 2.0)):
        m.box((0.12, tall, 0.12), (x, 0, -0.04), "wood", bevel=0.015)
    m.box((1.72, 1.1, 0.04), (0, 0.93, -0.01), "wood_light", bevel=0)
    m.box((1.6, 0.98, 0.02), (0, 0.99, 0.015), "white", bevel=0)
    m.box((1.86, 0.07, 0.1), (0, 0.88, 0), "wood_dark", bevel=0.01)
    for side in (-1, 1):
        m.box((2.1, 0.05, 0.27), (0, 2.03, -0.04 + side * 0.1), "roof_brown", bevel=0, turn=(side * 28, 0, 0))
    # Jeden narożnik trzyma się na taśmie.
    for x, y in ((-0.76, 1.92), (0.76, 1.92), (-0.76, 1.03)):
        m.cylinder(0.022, 0.012, (x, y, 0.024), "rust", sides=5, bevel=0, turn=(90, 0, 0))
    m.box((0.2, 0.06, 0.008), (0.75, 1.02, 0.026), "metal_light", bevel=0, turn=(0, 0, 45))
