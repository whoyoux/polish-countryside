"""Lada z boazerii w kształcie litery L. Środek modelu to środek długiego boku, krótki idzie w tył z lewej.
Jedna deska została po remoncie, a narożnik blatu trzyma się na taśmie."""


def build(m):
    front(m, 6.3, (0, 0, 0), 21, odd=13)
    with m.at((-3.15, 0, -1.5), (0, -90, 0)):
        front(m, 2.3, (0, 0, -0.3), 8)
    # Blat: długi, krótki i metalowa listwa, o którą wszyscy się opierają.
    m.box((6.5, 0.07, 0.85), (0, 0.99, 0), "beige", bevel=0.02)
    m.box((6.5, 0.05, 0.03), (0, 1.0, 0.425), "metal_light", bevel=0)
    m.box((0.7, 0.07, 1.95), (-2.85, 0.99, -1.38), "beige", bevel=0.02)
    m.box((0.2, 0.012, 0.3), (3.14, 1.055, 0.3), "yellow", bevel=0, turn=(0, 12, 0))
    # Od strony pani Magdy: półki pod blatem.
    m.box((5.4, 0.04, 0.04), (0.35, 0.5, -0.34), "wood_light", bevel=0)
    # Gumowa mata na wydawanie reszty.
    m.box((0.5, 0.015, 0.34), (-0.15, 1.058, 0.16), "green", bevel=0)
    m.cylinder(0.12, 0.03, (0.62, 1.06, 0.2), "metal_light", top=0.15, sides=10, bevel=0)
    for x, z in ((0.58, 0.22), (0.66, 0.17)):
        m.cylinder(0.03, 0.012, (x, 1.088, z), "gold", sides=6, bevel=0)


def front(m, width, pos, count, odd=-1):
    x, y, z = pos
    step = width / count
    m.box((width, 0.99, 0.6), (x, y, z), "wood_dark", bevel=0)
    m.box((width + 0.02, 0.12, 0.04), (x, y, z + 0.33), "metal_dark", bevel=0)
    m.box((width + 0.02, 0.07, 0.05), (x, y + 0.9, z + 0.33), "wood_dark", bevel=0)
    for i in range(count):
        color = "wood_light" if i == odd else "wood"
        m.box((step - 0.018, 0.78, 0.04), (x - width / 2 + (i + 0.5) * step, y + 0.12, z + 0.315), color, bevel=0)
