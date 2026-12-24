"""Obora PGR z zewnątrz: tynk schodzi płatami, eternit ma dziury, a na szczycie widać jeszcze hasło o wydajności mleka.
Otwory muszą pasować do kolizji w _build_pgr() w places_east.gd: dwa wjazdy od podwórza (+Z). Środek to cowshed_inside."""

import math

import parts

WIDE, DEEP, TALL, TOP = 28, 8, 3.2, 2.2
DOORS = [(-3.5, 0, 4.0, 3.2 - 0.35), (3.5, 0, 4.0, 3.2 - 0.35)]
OUTSIDE = [(0.6, "concrete"), (3.2, "white")]
WINDOWS = [(-12.5 + i * 5.0, 1.75, 1.3, 0.75) for i in range(6)]


def build(m):
    for z, turn, holes in ((DEEP / 2, 0, DOORS), (-DEEP / 2, 180, [(-x, y, w, h) for x, y, w, h in WINDOWS])):
        with m.at((0, 0, z), (0, turn, 0)):
            parts.wall(m, WIDE + 0.24, TALL, 0.12, (0, 0, 0.06), OUTSIDE, holes)
    for side in (-1, 1):
        with m.at((side * WIDE / 2, 0, 0), (0, 90 * side, 0)):
            parts.wall(m, DEEP, TALL, 0.12, (0, 0, 0.06), OUTSIDE)
            m.tile((1.0, 0.8), (0, TALL + 0.7, 0.13), "black", tone=0.2, turn=(90, 0, 0))
            m.ring((1.2, 1.0), 0.12, 0.08, (0, TALL + 0.2, 0.14), "wood_grey")
    parts.gables(m, WIDE + 0.24, DEEP + 0.24, TOP, (0, TALL, 0), color="white", part="Body")
    roof(m)
    shabby(m)
    doors(m)


def roof(m):
    parts.gable_roof(m, WIDE, DEEP, TOP, (0, TALL, 0), kind="eternit", over=(0.5, 0.5), trim="wood_grey", coarse=2.6)
    slope = math.degrees(math.atan2(TOP, DEEP / 2))
    for turn, holes in ((0, ((-8.6, 2.4), (6.2, 1.2))), (180, ((3.0, 2.8), (-10.0, 1.4)))):
        with m.at((0, TALL + TOP + 0.06, 0), (0, turn, 0)), m.at((0, 0, 0), (slope, 0, 0)):
            for along, down in holes:
                m.box((1.3, 0.03, 0.95), (along, 0.1, down), "black", bevel=0)
                m.box((0.09, 0.05, 1.1), (along + 0.1, 0.12, down), "wood", bevel=0)
            # Mech i papa przyciśnięta cegłą.
            m.box((1.7, 0.04, 1.4), (holes[0][0] + 4.2, 0.11, 2.6), "grey_dark", bevel=0, turn=(0, 7, 0))
            m.box((0.25, 0.12, 0.12), (holes[0][0] + 4.5, 0.15, 2.2), "brick", bevel=0)
            for i in range(2):
                m.ball((1.1, 0.1, 0.6), (-11.0 + i * 6.7, 0.07, 3.9 - (i % 3) * 0.5), "leaves_dark", sides=5, rings=3, wobble=0.12)
    # Wywietrzniki, a na jednym stare koło jako zachęta dla bociana.
    for x in (-9.0, 0.0, 9.0):
        m.box((0.8, 0.6, 0.8), (x, TALL + TOP - 0.05, 0), "wood_grey", bevel=0)
        m.box((1.1, 0.35, 1.1), (x, TALL + TOP + 0.6, 0), "roof_grey", bevel=0, top=(0.15, 0.15))


def shabby(m):
    """Odpadnięty tynk, zacieki i to, co zostało z hasła."""
    for turn, out, spots in ((0, DEEP / 2 + 0.125, ((-11.8, 0.7, 2.0, 1.3), (-7.0, 1.7, 1.3, 0.9), (0.4, 0.5, 1.4, 1.0), (8.2, 1.1, 1.9, 1.2), (12.9, 2.0, 1.2, 0.9))),
                             (180, DEEP / 2 + 0.125, ((-9.8, 0.4, 1.9, 1.1), (-0.2, 0.6, 2.2, 1.0), (5.2, 0.5, 1.4, 0.9), (10.0, 0.7, 1.9, 1.0)))):
        with m.at((0, 0, 0), (0, turn, 0)):
            for x, y, wide, tall in spots:
                parts.bare_brick(m, (x, y, out), (wide, tall), bricks=3)
    for side in (-1, 1):
        with m.at((side * (WIDE / 2 + 0.125), 0, 0), (0, 90 * side, 0)):
            parts.bare_brick(m, (side * 1.9, 0.7, 0), (1.8, 1.2), bricks=3)
            # Szopa na bańki po mleku.
            for i in range(3):
                m.lathe([(0.2, 0), (0.22, 0.45), (0.11, 0.58), (0.13, 0.68)], (-side * (1.6 + i * 0.5), 0, 0.35), "metal_light" if i else "rust", sides=8)
    parts.downpipe(m, 13.8, DEEP / 2 + 0.12, 3.1)
    # Okna z drobnymi szybami: jedne wybite, inne zabite dyktą.
    with m.at((0, 0, -DEEP / 2), (0, 180, 0)):
        for i, (x, y, wide, tall) in enumerate(WINDOWS):
            m.ring((wide, tall), 0.07, 0.2, (x, y, 0), "metal_dark")
            for bar in (-1, 1):
                m.box((0.04, tall, 0.06), (x + bar * wide / 6, y, 0), "metal_dark", bevel=0)
            m.box((wide, 0.04, 0.06), (x, y + tall / 2, 0), "metal_dark", bevel=0)
            if i % 3 == 1:
                m.box((wide * 0.7, tall * 0.9, 0.03), (x - 0.15, y, 0.1), "wood_light", bevel=0, turn=(0, 0, 4))
            else:
                m.part = "Glass"
                m.tile((wide / 3, tall), (x + (i % 2 - 0.5) * wide / 1.5, y + tall / 2, 0.02), "blue_light", turn=(90, 0, 0))
                m.part = "Body"


def doors(m):
    z = DEEP / 2 + 0.12
    m.rod((-7.6, 3.0, z + 0.1), (7.6, 3.0, z + 0.1), 0.04, "metal_dark", sides=4)
    for x, _, wide, tall in DOORS:
        side = 1 if x > 0 else -1
        m.box((wide, 0.35, 0.3), (x, tall, DEEP / 2), "concrete", bevel=0)
        # Skrzydło przesuwne odjechało na bok i tam już zostało.
        with m.at((x + side * 3.75, 0.05, z + 0.12), (0, 0, side * -1.5)):
            for i in range(5):
                m.box((0.62, 2.85, 0.05), (-1.3 + i * 0.65, 0, 0), ("green", "green_dark", "green", "wood_grey", "green")[i], bevel=0)
            for y in (0.3, 2.3):
                m.box((3.2, 0.18, 0.05), (0, y, 0.05), "wood_dark", bevel=0)
            m.box((3.3, 0.16, 0.04), (0, 1.3, 0.05), "wood_dark", bevel=0, turn=(0, 0, 32))
    # Tabliczka „krowa miesiąca”.
    m.box((0.9, 1.1, 0.05), (0, 1.35, z), "wood", bevel=0)
    m.tile((0.78, 0.98), (0, 1.9, z + 0.055), "cream", turn=(90, 0, 0))
    m.ball((0.42, 0.3, 0.06), (0, 1.62, z + 0.06), "white", sides=7, rings=4)
    m.ball((0.24, 0.3, 0.07), (0, 1.75, z + 0.07), "black", sides=6, rings=4)
    m.tile((0.5, 0.07), (0, 1.5, z + 0.06), "red", turn=(90, 0, 0))
