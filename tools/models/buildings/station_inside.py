"""Środek komisariatu: cela z pryczą i kubłem po lewej, biurko dyżurnego po prawej. Kraty i meble muszą pasować
do kolizji w _build_station() w village.gd."""

import math

import parts

LAMPERIA = [(1.32, "mint"), (1.38, "wood_dark"), (3.2, "plaster")]
DOOR = (2.5, 0, 1.8, 2.4)
WINDOW = (-1.4, 1.0, 2.0, 1.4)


def build(m):
    with m.at((0, 0, 3.35), (0, 180, 0)):
        parts.wall(m, 8.8, 3.2, 0.1, (0, 0, 0), LAMPERIA, [(-x, y, wide, tall) for x, y, wide, tall in (DOOR, WINDOW)])
    parts.wall(m, 8.8, 3.2, 0.1, (0, 0, -3.35), LAMPERIA)
    for side in (-1, 1):
        with m.at((side * 4.35, 0, 0), (0, -side * 90, 0)):
            parts.wall(m, 6.6, 3.2, 0.1, (0, 0, 0), LAMPERIA)
    parts.tiles(m, (8.6, 6.8), (11, 9), (0, 0.03, 0), ("lino", "beige"), spread=0.12)
    m.tile((8.6, 6.6), (0, 3.18, 0), "white", tone=1.0, turn=(180, 0, 0))
    m.box((1.7, 0.08, 0.28), (2.3, 3.08, 0.6), "metal_light", bevel=0)
    m.part = "LightTube"
    m.cylinder(0.035, 1.55, (3.07, 3.05, 0.6), "light_cold", sides=6, bevel=0, turn=(0, 0, 90))
    m.part = "Body"
    cell(m)
    desk(m)
    walls(m)


def cell(m):
    # Kraty jak kolizje: wzdłuż x = -0.6 i z = 0.4.
    for i in range(12):
        z = -3.15 + i * 0.32
        m.rod((-0.6, 0.03, z), (-0.6, 3.18, z), 0.03, "metal", sides=5, caps=False)
    for i in range(11):
        x = -4.2 + i * 0.32
        m.rod((x, 0.03, 0.4), (x, 3.18, 0.4), 0.03, "metal", sides=5, caps=False)
    for y in (0.12, 1.15, 2.35):
        m.box((0.07, 0.07, 3.7), (-0.6, y, -1.45), "metal_dark", bevel=0)
        m.box((3.75, 0.07, 0.07), (-2.45, y, 0.4), "metal_dark", bevel=0)
    # Drzwi celi z zamkiem i kłódką, bo na zamek nie ma klucza.
    for x in (-2.3, -1.34):
        m.box((0.08, 2.3, 0.09), (x, 0.08, 0.4), "metal_dark", bevel=0)
    m.box((0.2, 0.28, 0.12), (-1.44, 1.05, 0.42), "uniform", bevel=0)
    m.box((0.11, 0.12, 0.05), (-1.44, 0.88, 0.5), "gold", bevel=0)
    # Prycza na łańcuchach, siennik w paski i koc.
    m.box((0.8, 0.09, 2.0), (-3.85, 0.26, -2.2), "wood", bevel=0)
    for z in (-3.0, -1.4):
        m.box((0.7, 0.26, 0.08), (-3.85, 0.03, z), "wood_dark", bevel=0)
    for i in range(6):
        m.box((0.72, 0.1, 0.31), (-3.85, 0.35, -3.01 + i * 0.32), ("white", "denim")[i % 2], bevel=0)
    m.ball((0.6, 0.18, 0.36), (-3.85, 0.42, -2.95), "wall_grey", sides=8, rings=4, square=0.5)
    m.box((0.76, 0.05, 0.8), (-3.82, 0.44, -1.72), "parka", bevel=0, turn=(0, 5, 2))
    # Kubeł. Lepiej nie zaglądać.
    m.lathe([(0.13, 0), (0.18, 0.34), (0.16, 0.34), (0.12, 0.06), (0, 0.06)], (-1.1, 0.03, -3.0), "can_blue", sides=9)
    m.tube([(-1.28, 0.36, -3.0), (-1.24, 0.5, -2.92), (-1.1, 0.55, -2.88), (-0.96, 0.5, -2.92), (-0.92, 0.36, -3.0)], 0.012, "metal_light", sides=3)
    # Kreski po poprzednich gościach.
    for group in range(4):
        for i in range(4):
            m.tile((0.02, 0.16), (-3.25 + group * 0.28 + i * 0.05, 1.98, -3.295), "grey_dark", tone=0.5, turn=(90, 0, 4))
        with m.at((-3.175 + group * 0.28, 1.98, -3.29), (0, 0, 62)):
            m.tile((0.02, 0.24), (0, 0, 0), "grey_dark", tone=0.5, turn=(90, 0, 0))


def desk(m):
    with m.at((2.5, 0.03, -1.8)):
        m.box((2.4, 0.07, 0.8), (0, 0.76, 0), "wood_light", bevel=0.012)
        for side in (-1, 1):
            m.box((0.62, 0.76, 0.7), (side * 0.82, 0, 0), "wood", bevel=0)
            for i in range(3):
                # Szuflady są od strony dyżurnego, petent widzi gładką deskę.
                m.box((0.52, 0.2, 0.02), (side * 0.82, 0.05 + i * 0.235, -0.355), "wood_light", bevel=0)
        m.box((1.1, 0.5, 0.05), (0, 0.24, 0.3), "wood", bevel=0)
        # Maszyna do pisania z protokołem.
        with m.at((-0.35, 0.83, 0), (0, 188, 0)):
            m.box((0.42, 0.1, 0.36), (0, 0, 0), "black", bevel=0)
            m.box((0.42, 0.1, 0.16), (0, 0.1, -0.1), "black", bevel=0)
            m.cylinder(0.04, 0.5, (0.25, 0.24, -0.1), "grey_dark", sides=6, bevel=0, turn=(0, 0, 90))
            m.box((0.26, 0.28, 0.01), (0, 0.22, -0.12), "white", bevel=0, turn=(-14, 0, 0))
            for i in range(3):
                m.box((0.32, 0.02, 0.035), (0, 0.1, 0.03 + i * 0.05), "metal_light", bevel=0)
        # Telefon, pieczątka, kubek i konfiskata.
        m.box((0.24, 0.09, 0.2), (0.75, 0.83, -0.08), "can_red", bevel=0, top=(0.8, 0.7))
        m.box((0.28, 0.05, 0.07), (0.75, 0.93, -0.08), "can_red", bevel=0)
        m.box((0.4, 0.02, 0.3), (0.22, 0.83, 0.04), "white", bevel=0, turn=(0, 14, 0))
        m.lathe([(0.04, 0), (0.025, 0.04), (0.02, 0.08), (0.03, 0.11)], (0.25, 0.85, 0.05), "wood_dark", sides=6)
        m.lathe([(0.05, 0), (0.05, 0.11), (0.04, 0.11), (0.04, 0.09), (0, 0.09)], (-0.85, 0.83, 0.12), "white", sides=7)
        for i, color in enumerate(("can_orange", "can_green", "can_red")):
            m.lathe([(0.055, 0), (0.055, 0.14), (0.045, 0.155)], (1.02 - i * 0.13, 0.83, 0.24), color, sides=7)
    # Krzesło obrotowe.
    m.box((0.48, 0.08, 0.46), (2.45, 0.48, -2.65), "wine", bevel=0.015)
    m.box((0.46, 0.5, 0.07), (2.45, 0.68, -2.88), "wine", bevel=0.015)
    m.rod((2.45, 0.1, -2.65), (2.45, 0.5, -2.65), 0.03, "metal_dark", sides=5, caps=False)
    for turn in (0, 90):
        m.box((0.5, 0.05, 0.06), (2.45, 0.03, -2.65), "metal_dark", bevel=0, turn=(0, turn + 20, 0))


def walls(m):
    # Szafa na akta w rogu, płytka, żeby nie zabierać przejścia.
    m.box((0.36, 1.35, 0.9), (4.12, 0.03, -2.75), "metal", bevel=0)
    for i in range(4):
        m.box((0.02, 0.28, 0.82), (3.93, 0.09 + i * 0.32, -2.75), "metal_light", bevel=0)
        m.box((0.03, 0.03, 0.16), (3.91, 0.24 + i * 0.32, -2.75), "metal_dark", bevel=0)
    m.lathe([(0.1, 0), (0.13, 0.17)], (4.1, 1.38, -2.55), "brick", sides=6)
    for i in range(6):
        angle = i / 6 * math.tau
        m.rod((4.1, 1.5, -2.55), (4.08 + math.cos(angle) * 0.16, 1.85, -2.55 + math.sin(angle) * 0.2), 0.012, "leaves", sides=3, top=0.04)
    # Mapa wsi z zaznaczonym sklepem i zegar, który stoi.
    with m.at((4.29, 1.45, 0.4), (0, -90, 0)):
        m.box((1.5, 1.05, 0.03), (0, 0, 0), "wood_dark", bevel=0)
        m.tile((1.4, 0.95), (0, 0.525, 0.02), "lime", tone=0.8, turn=(90, 0, 0))
        m.tile((1.4, 0.1), (0, 0.5, 0.022), "metal_light", turn=(90, 0, 0))
        m.tile((0.08, 0.42), (0.05, 0.74, 0.0225), "wall_orange", turn=(90, 0, 0))
        m.flat([(math.cos(i / 8 * math.tau) * 0.13, 0.22 + math.sin(i / 8 * math.tau) * 0.1) for i in range(8)], (0.38, 0, 0.023), "sky")
        for x, y in ((-0.5, 0.63), (-0.3, 0.36), (0.3, 0.63), (0.5, 0.37), (-0.12, 0.64)):
            m.tile((0.1, 0.08), (x, y, 0.024), "roof_red", turn=(90, 0, 0))
        m.ball((0.06, 0.06, 0.05), (-0.12, 0.66, 0.035), "can_red", sides=5, rings=3)
    face = [(math.cos(i / 12 * math.tau), math.sin(i / 12 * math.tau)) for i in range(12)]
    with m.at((1.1, 2.4, -3.3)):
        m.prism([(x * 0.22, y * 0.22) for x, y in face], 0.06, (0, 0, 0.03), "black")
        m.flat([(x * 0.18, y * 0.18) for x, y in face], (0, 0, 0.065), "white")
        m.box((0.02, 0.13, 0.01), (0, 0, 0.07), "black", bevel=0)
        m.box((0.1, 0.02, 0.01), (0.04, 0, 0.07), "black", bevel=0)
    # Ławka dla petentów pod oknem.
    m.box((1.6, 0.06, 0.32), (-1.6, 0.42, 3.05), "wood_light", bevel=0)
    for x in (-2.2, -1.0):
        m.box((0.07, 0.4, 0.28), (x, 0.03, 3.05), "metal_dark", bevel=0)
