"""Ursus z pegeeru, przodem do +Z. Koła to osobne części WheelFL, WheelFR, WheelBL i WheelBR z osią w swoim środku.
Gra składa go z części: Bricks (cegły pod przodem wraku), przednie koła, Hood (maska z silnikiem), Works (komin,
kierownica i światła). Wrak bez nich to sama rama z błotnikami i tylnymi kołami."""

BIG = 0.7
SMALL = 0.38
BACK_Z = -0.7
FRONT_Z = 1.15


def build(m):
    frame(m)
    m.part = "Bricks"
    for x in (-0.3, 0.3):
        for y in range(3):
            m.box((0.26, 0.11, 0.3), (x, y * 0.115, FRONT_Z), "brick" if y % 2 else "rust", bevel=0, turn=(0, 8 * y, 0))
    m.part = "Hood"
    hood(m)
    m.part = "Works"
    works(m)
    for side, x in (("L", 1), ("R", -1)):
        wheel(m, f"WheelF{side}", x * 0.55, FRONT_Z, SMALL, 0.2, 9)
        wheel(m, f"WheelB{side}", x * 0.72, BACK_Z, BIG, 0.34, 12)


def frame(m):
    m.part = "Body"
    m.box((0.36, 0.3, 2.1), (0, 0.42, 0.25), "metal_dark", bevel=0)
    m.box((0.5, 0.46, 0.8), (0, 0.4, BACK_Z), "metal_dark", bevel=0)
    m.box((1.0, 0.12, 0.14), (0, 0.34, FRONT_Z), "metal_dark", bevel=0)
    # Podłoga i blacha pod siedzeniem kierowcy.
    m.box((0.95, 0.05, 0.7), (0, 0.7, -0.1), "rust", bevel=0)
    m.box((0.2, 0.24, 0.2), (0, 0.8, BACK_Z), "metal", bevel=0)
    m.box((0.46, 0.07, 0.42), (0, 1.02, BACK_Z), "black", bevel=0)
    m.box((0.46, 0.28, 0.06), (0, 1.07, BACK_Z - 0.21), "black", bevel=0, turn=(-10, 0, 0))
    # Błotniki, na których siedzą kumple.
    for side in (-1, 1):
        m.box((0.42, 0.06, 0.8), (side * 0.72, 1.44, BACK_Z), "can_red", bevel=0)
        m.box((0.42, 0.06, 0.46), (side * 0.72, 1.24, BACK_Z + 0.55), "can_red", bevel=0, turn=(48, 0, 0))
        m.box((0.42, 0.06, 0.46), (side * 0.72, 1.24, BACK_Z - 0.55), "can_red", bevel=0, turn=(-48, 0, 0))
        m.box((0.05, 0.75, 0.9), (side * 0.5, 0.72, BACK_Z), "can_red", bevel=0)
    # Z tyłu paleta na zaczepie, czyli miejsce dla czwartego.
    m.box((0.14, 0.1, 0.8), (0, 0.44, -1.4), "metal_dark", bevel=0)
    for i in range(3):
        m.box((1.0, 0.05, 0.2), (0, 0.54, -1.4 - i * 0.23), "wood", bevel=0)


def hood(m):
    m.box((0.5, 0.5, 1.15), (0, 0.72, 0.95), "can_red", bevel=0.05)
    m.box((0.42, 0.42, 0.04), (0, 0.76, 1.53), "metal_dark", bevel=0)
    for i in range(4):
        m.tile((0.36, 0.035), (0, 0.84 + i * 0.09, 1.555), "metal_light", turn=(90, 0, 0))
    for side in (-1, 1):
        m.tile((0.7, 0.07), (side * 0.256, 1.06, 0.95), "white", turn=(90, side * 90, 0))
        m.box((0.07, 0.2, 0.6), (side * 0.25, 0.5, 0.95), "rust", bevel=0)


def works(m):
    m.rod((0.14, 1.2, 1.1), (0.14, 1.95, 1.1), 0.045, "metal_dark", sides=6)
    m.rod((0.14, 1.95, 1.1), (0.14, 2.06, 1.02), 0.045, "black", sides=6)
    m.rod((0, 1.05, 0.35), (0, 1.36, 0.02), 0.025, "metal_dark", sides=4)
    ring = ((1, 0), (0.5, 0.86), (-0.5, 0.86), (-1, 0), (-0.5, -0.86), (0.5, -0.86))
    m.tube([(x * 0.2, 1.37 + y * 0.13, 0.01 + y * 0.14) for x, y in ring], 0.02, "black", sides=3, closed=True)
    for side in (-1, 1):
        m.lathe([(0.1, 0), (0.12, 0.1)], (side * 0.36, 1.05, 1.32), "light_warm", sides=7, turn=(90, 0, 0))
        m.rod((side * 0.24, 1.02, 1.3), (side * 0.36, 1.02, 1.34), 0.02, "metal_dark", sides=3)


def wheel(m, part, x, z, radius, wide, sides):
    m.part = part
    m.pivots[part] = (x, radius, z)
    side = 1 if x > 0 else -1
    with m.at((x - side * wide / 2, radius, z), (0, 0, -90 * side)):
        m.lathe([(radius, 0), (radius, wide)], (0, 0, 0), "black", sides=sides)
        m.lathe([(radius * 0.58, 0), (radius * 0.2, 0.04), (0, 0.04)], (0, wide, 0), "can_red", sides=7, caps=False)
    m.part = "Body"
