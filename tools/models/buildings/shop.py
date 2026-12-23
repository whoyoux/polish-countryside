"""Sklep „Magda” z zewnątrz: pawilon z płaskim dachem, dobudowany po kawałku. Szyld ktoś przykręcił krzywo,
a jeden pas markizy jest z innego kompletu. Środek sklepu to shop_inside, a skrzydło drzwi to props/shop_door."""

import parts

WALLS = [(0.3, "concrete"), (0.97, "mint"), (1.03, "red"), (3.6, "plaster")]
# Otwory muszą pasować do kolizji w _build_shop() w village.gd.
DOOR = (-3.5, 0, 1.4, 2.4)
WINDOW = (1.5, 1.0, 3.2, 1.6)


def build(m):
    walls(m)
    roof(m)
    sign(m)
    front(m)
    door(m)
    sides(m)
    ground(m)


def walls(m):
    parts.wall(m, 11, 3.6, 0.1, (0, 0, 3.95), WALLS, [DOOR, WINDOW])
    parts.wall(m, 11, 3.6, 0.1, (0, 0, -3.95), WALLS)
    for side in (-1, 1):
        with m.at((side * 5.45, 0, 0), (0, side * 90, 0)):
            parts.wall(m, 7.8, 3.6, 0.1, (0, 0, 0), WALLS)
    parts.bare_brick(m, (-4.95, 1.3, 4.0), (0.7, 0.62))
    parts.bare_brick(m, (3.4, 0.12, 4.0), (0.8, 0.5))


def roof(m):
    m.box((11.7, 0.14, 8.8), (0, 3.6, 0), "metal", bevel=0.03)
    m.box((11.9, 0.2, 9.0), (0, 3.72, 0), "roof_brown", bevel=0.05)
    m.box((11.3, 0.03, 8.4), (0, 3.91, 0), "roof_grey", bevel=0)
    # Komin, wywietrznik i antena.
    m.box((0.7, 0.9, 0.7), (-3.9, 3.9, -2.2), "brick", bevel=0.03)
    m.box((0.86, 0.14, 0.86), (-3.9, 4.75, -2.2), "concrete", bevel=0.03)
    m.cylinder(0.14, 0.4, (3.8, 3.9, -1.6), "metal_light", sides=8)
    m.cylinder(0.24, 0.16, (3.8, 4.3, -1.6), "metal", top=0.05, sides=8)
    m.rod((4.7, 3.9, 0.6), (4.76, 6.0, 0.6), 0.03, "metal_dark", sides=4, caps=False)
    for y, wide in ((5.9, 0.35), (5.68, 0.5), (5.46, 0.65)):
        m.rod((4.75, y, 0.6 - wide), (4.75, y, 0.6 + wide), 0.016, "metal_light", sides=4, caps=False)
    m.rod((4.75, 5.4, 0.6), (4.75, 5.96, 0.6), 0.02, "metal_light", sides=4, caps=False)


def sign(m):
    # Środek tablicy: (0, 4.35, 4.42). Gra kładzie na niej napis pod tym samym kątem.
    with m.at((0, 4.35, 4.3), (0, 0, -1.2)):
        m.box((8.0, 0.96, 0.16), (0, -0.48, 0), "red", bevel=0.03)
        for y in (-0.52, 0.44):
            m.box((8.16, 0.08, 0.24), (0, y, 0), "white", bevel=0.02)
        for x in (-4.04, 4.04):
            m.box((0.08, 1.04, 0.24), (x, -0.52, 0), "white", bevel=0.02)
        for x in (-3.0, 3.0):
            m.rod((x, 0.3, -0.05), (x, -0.45, -0.9), 0.03, "metal_dark", sides=4, caps=False)
        # Lampki nad szyldem, jedna wisi na słowo honoru.
        for x, bend in ((-2.6, 0), (0, 0), (2.6, 28)):
            m.rod((x, 0.48, 0), (x, 0.74, 0.26), 0.02, "metal_dark", sides=4, caps=False)
            with m.at((x, 0.76, 0.3), (0, 0, bend)):
                m.cylinder(0.15, 0.15, (0, -0.12, 0), "metal_dark", top=0.05, sides=8, bevel=0)


def front(m):
    x, y, wide, tall = WINDOW
    parts.window(m, (x, y, 3.93), wide, tall, bars=(-0.75,), sill="metal_light")
    parts.sun_grille(m, (x, y + 0.03, 4.05), wide - 0.06, tall - 0.06, color="green_dark")
    parts.awning(m, (x, 3.16, 4.0), 3.9, 0.6, 1.0, colors=("red_bright", "white"), stripes=11, patch=(8, "blue_bright"))
    # Tabliczka na godziny otwarcia.
    m.box((0.96, 0.62, 0.04), (-0.98, 1.5, 4.02), "white", bevel=0.015)
    m.box((0.88, 0.54, 0.01), (-0.98, 1.54, 4.045), "blue", bevel=0)
    # Skrzynka z licznikiem i kabel, który nikogo nie dziwi.
    m.box((0.42, 0.56, 0.16), (5.1, 1.32, 4.08), "metal", bevel=0.02)
    m.box((0.3, 0.2, 0.02), (5.1, 1.56, 4.165), "yellow_bright", bevel=0)
    for start, end in (((5.1, 1.86, 4.05), (5.02, 2.5, 4.03)), ((5.02, 2.5, 4.03), (5.14, 3.62, 4.03))):
        m.rod(start, end, 0.022, "black", sides=4, caps=False)
    parts.downpipe(m, 5.38, 4.0, 3.62)


def door(m):
    x, _, wide, tall = DOOR
    # Futryna, próg i blaszany daszek na wspornikach.
    parts.frame(m, wide, tall, (x, 0, 3.95), "white", thick=0.07, depth=0.24, bevel=0, sill=False)
    m.box((1.5, 0.035, 0.5), (x, 0, 4.1), "concrete", bevel=0.01)
    with m.at((x, 2.86, 4.0), (16, 0, 0)):
        m.box((2.1, 0.05, 1.0), (0, 0, 0.5), "metal", bevel=0.015)
        for i in range(8):
            m.box((0.05, 0.03, 1.0), (-0.92 + i * 0.263, 0.05, 0.5), "metal_light", bevel=0)
    for side in (-0.85, 0.85):
        m.rod((x + side, 2.35, 4.0), (x + side, 2.62, 4.85), 0.025, "metal_dark", sides=4, caps=False)
    # Lampa w koszyku nad wejściem.
    m.part = "LightDoor"
    m.ball((0.15, 0.18, 0.13), (-2.55, 2.3, 4.12), "light_warm", sides=8, rings=4)
    m.part = "Body"
    m.box((0.2, 0.06, 0.18), (-2.55, 2.46, 4.08), "metal_dark", bevel=0.01)


def sides(m):
    # Prawa ściana: okienko z luksferów i wypłowiała reklama, której napis domalowuje gra.
    with m.at((5.5, 0, 0), (0, 90, 0)):
        m.box((1.76, 1.16, 0.05), (1.2, 1.62, 0), "white", bevel=0.015)
        for i in range(5):
            for j in range(3):
                m.tile((0.29, 0.31), (0.56 + i * 0.32, 1.855 + j * 0.34, 0.03), "sky", tone=0.35 + 0.2 * ((i * 2 + j) % 4), turn=(90, 0, 0))
        m.box((1.5, 0.9, 0.006), (-1.7, 1.5, 0.003), "cream", bevel=0)
        parts.bare_brick(m, (-3.0, 1.1, 0), (0.8, 0.7))
    # Z tyłu drzwi na zaplecze z desek i kratka wentylacyjna.
    with m.at((0, 0, -4.0), (0, 180, 0)):
        parts.frame(m, 1.2, 2.2, (2.6, 0, 0), "wood_dark", thick=0.09, depth=0.12, bevel=0, sill=False)
        parts.planks(m, 1.02, 2.1, 0.08, (2.6, 0, 0), ("wood", "wood_light", "wood"), 5)
        m.box((1.0, 0.12, 0.05), (2.6, 0.4, 0.05), "wood_dark", bevel=0)
        m.box((1.0, 0.12, 0.05), (2.6, 1.6, 0.05), "wood_dark", bevel=0)
        for i in range(4):
            m.box((0.6, 0.05, 0.05), (-1.5, 2.6 + i * 0.09, 0), "metal", bevel=0, turn=(35, 0, 0))


def ground(m):
    # Płyty chodnikowe przed wejściem. W miejscu dwóch brakujących rośnie trawa.
    parts.tiles(m, (12, 4), (12, 4), (0, 0.02, 6), ("concrete",), spread=0.22, skip=((11, 3), (0, 3)))
    for x, z, wide, deep in ((0, 8.02, 10, 0.04), (-6.02, 5.5, 0.04, 3), (6.02, 5.5, 0.04, 3)):
        m.box((wide, 0.03, deep), (x, 0, z), "stone", bevel=0)
    # Krata do wycierania butów.
    m.box((1.0, 0.03, 0.5), (-3.45, 0.005, 5.0), "metal_dark", bevel=0)
    for i in range(6):
        m.box((0.94, 0.01, 0.03), (-3.45, 0.035, 4.8 + i * 0.08), "metal_light", bevel=0)
