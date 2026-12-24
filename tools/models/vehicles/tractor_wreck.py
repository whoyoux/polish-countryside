"""Ciągnik, który już nie pojedzie: bez jednego przedniego koła, na pieńku, z krzakiem pod maską. Przodem do +Z.
Kolizje: maska 1.0 x 0.8 x 2.2 i buda 1.4 x 1.3 x 1.1 (places_east.gd)."""


def wheel(m, x, z, radius, wide):
    side = 1 if x > 0 else -1
    m.lathe([(radius * 0.92, 0), (radius, wide * 0.2), (radius, wide * 0.8), (radius * 0.92, wide)], (x - side * wide / 2, radius * 0.985, z), "black", sides=10, turn=(0, 0, -90 * side))
    m.lathe([(radius * 0.58, 0), (radius * 0.5, 0.03), (radius * 0.2, 0.03), (radius * 0.16, 0.1), (0, 0.1)], (x + side * wide / 2, radius * 0.985, z), "rust", sides=7, turn=(0, 0, -90 * side), caps=False)


def build(m):
    with m.shade(0.3, 1.7):
        m.box((0.36, 0.4, 2.5), (0, 0.42, 0.4), "metal_dark", bevel=0)
        m.box((0.72, 0.62, 1.75), (0, 0.78, 0.85), "rust", bevel=0.05, top=(0.88, 1))
        m.box((0.74, 0.12, 1.2), (0, 0.98, 0.75), "orange", bevel=0)
        for side in (-1, 1):
            m.box((0.38, 0.1, 1.15), (side * 0.72, 1.32, -0.85), "orange", bevel=0, turn=(0, 0, side * -4))
            m.box((0.36, 0.4, 0.09), (side * 0.72, 0.95, -0.32), "orange", bevel=0, turn=(24, 0, 0))
    m.box((0.6, 0.5, 0.05), (0, 0.84, 1.74), "metal_dark", bevel=0)
    for i in range(4):
        m.box((0.5, 0.03, 0.03), (0, 0.92 + i * 0.1, 1.77), "metal", bevel=0)
    for side in (-1, 1):
        m.lathe([(0.12, 0), (0.1, 0.12)], (side * 0.5, 1.2, 1.5), "metal", sides=7, turn=(90, 0, 0))
    m.tile((0.18, 0.18), (0.5, 1.2, 1.625), "glass_clear", turn=(90, 0, 0))
    # Komin, kierownica i fotel ze sprężyną.
    m.rod((0.2, 1.35, 1.1), (0.2, 2.15, 1.1), 0.05, "rust", sides=6)
    m.rod((0, 1.3, 0.0), (0, 1.62, -0.25), 0.025, "black", sides=4)
    m.lathe([(0.21, 0), (0.24, 0.02), (0.21, 0.04)], (0, 1.6, -0.26), "black", sides=9, turn=(-38, 0, 0), caps=False)
    m.box((0.5, 0.1, 0.42), (0, 1.12, -0.95), "black", bevel=0)
    m.box((0.5, 0.36, 0.09), (0, 1.2, -1.18), "black", bevel=0, turn=(-10, 0, 0))
    m.tube([(0.1, 1.2, -0.9), (0.16, 1.28, -0.9), (0.1, 1.33, -0.88), (0.16, 1.4, -0.86)], 0.012, "metal_light", sides=3)
    wheel(m, 0.86, -0.85, 0.72, 0.34)
    wheel(m, -0.86, -0.85, 0.72, 0.34)
    wheel(m, 0.6, 1.35, 0.38, 0.2)
    # Zamiast czwartego koła pieniek.
    m.cylinder(0.2, 0.42, (-0.52, 0, 1.35), "bark", sides=8, bevel=0)
    m.tile((0.24, 0.24), (-0.52, 0.425, 1.35), "wood_light")
    m.rod((-0.65, 0.42, 1.35), (0.5, 0.42, 1.35), 0.05, "metal_dark", sides=5)
    # Przyroda wzięła swoje.
    m.ball((0.7, 0.5, 0.6), (-0.25, 0.0, 1.95), "leaves", sides=6, rings=3, wobble=0.16)
    m.ball((0.5, 0.35, 0.45), (0.35, 0.0, -1.6), "leaves_dark", sides=6, rings=4, wobble=0.16)
    for x, z in ((-0.4, 2.1), (-0.05, 1.95), (0.4, -1.65)):
        m.ball((0.1, 0.08, 0.1), (x, 0.46 if z > 0 else 0.33, z), "yellow_bright", sides=4, rings=2)
