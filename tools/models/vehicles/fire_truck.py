"""Wóz strażacki OSP, dar od miasta partnerskiego z 1974. Przodem do +Z, stoi w miejscu. Napis kładzie gra na bokach."""

WHEEL = 0.5


def build(m):
    with m.shade(0.4, 2.8):
        m.box((2.0, 0.25, 6.0), (0, 0.45, 0), "metal_dark", bevel=0)
        # Kabina.
        m.box((2.2, 0.85, 1.7), (0, 0.6, 2.15), "red_bright", bevel=0.05)
        m.box((2.1, 0.8, 1.45), (0, 1.45, 2.05), "red_bright", bevel=0.04, top=(0.92, 0.86))
        m.box((2.0, 0.12, 1.3), (0, 2.22, 2.02), "white", bevel=0.03)
        # Zabudowa z żaluzjami.
        m.box((2.3, 1.7, 3.9), (0, 0.65, -0.95), "red_bright", bevel=0.03)
        m.box((2.34, 0.22, 3.94), (0, 1.05, -0.95), "white", bevel=0)
    m.tile((1.75, 0.55), (0, 1.86, 2.79), "navy", tone=0.6, turn=(82, 0, 0))
    for side in (-1, 1):
        m.tile((0.95, 0.5), (side * 1.035, 1.86, 2.12), "navy", tone=0.6, turn=(90, side * 90, side * -3))
        for z in (-2.1, -0.95, 0.2):
            m.tile((0.95, 0.85), (side * 1.155, 1.82, z), "metal_light", tone=0.5, turn=(90, side * 90, 0))
            for i in range(4):
                m.box((0.02, 0.025, 0.95), (side * 1.16, 1.45 + i * 0.2, z), "metal", bevel=0)
        # Lusterko, klamka i zwinięty wąż w skrytce.
        m.box((0.05, 0.3, 0.2), (side * 1.25, 1.6, 2.7), "black", bevel=0)
        m.rod((side * 1.0, 1.75, 2.7), (side * 1.25, 1.75, 2.7), 0.02, "black", sides=3)
        m.box((0.04, 0.04, 0.2), (side * 1.12, 1.3, 1.6), "metal_light", bevel=0)
    # Przód: atrapa, zderzak i reflektory.
    m.box((1.3, 0.4, 0.06), (0, 0.8, 3.0), "black", bevel=0)
    for i in range(4):
        m.box((1.2, 0.03, 0.03), (0, 0.86 + i * 0.09, 3.04), "metal_light", bevel=0)
    m.box((2.3, 0.22, 0.2), (0, 0.42, 3.05), "white", bevel=0.02)
    m.part = "LightFront"
    for side in (-1, 1):
        m.lathe([(0.15, 0), (0.12, 0.05)], (side * 0.85, 1.0, 3.0), "light_warm", sides=7, turn=(90, 0, 0))
    m.part = "Body"
    # Kogut, drabina i działko, które strzela rdzą.
    m.lathe([(0.12, 0), (0.12, 0.14), (0.07, 0.2)], (0.5, 2.34, 2.0), "blue_bright", sides=7)
    m.lathe([(0.06, 0), (0.17, 0.2)], (-0.45, 2.42, 2.1), "metal_light", sides=7, turn=(90, 0, 0))
    for x in (-0.62, -0.2):
        m.box((0.05, 0.07, 4.2), (x, 2.45, -0.8), "wood_light", bevel=0)
    for i in range(9):
        m.box((0.4, 0.04, 0.05), (-0.41, 2.47, -2.7 + i * 0.47), "wood_light", bevel=0)
    m.rod((0.55, 2.35, -1.0), (0.55, 2.75, -1.0), 0.06, "metal", sides=5)
    m.rod((0.55, 2.72, -1.2), (0.55, 2.85, -0.1), 0.05, "rust", sides=5, top=0.035)
    for x, z in ((1.0, 2.0), (-1.0, 2.0), (1.0, -1.7), (-1.0, -1.7)):
        side = 1 if x > 0 else -1
        m.lathe([(WHEEL, 0), (WHEEL, 0.32)], (x - side * 0.16, WHEEL, z), "black", sides=10, turn=(0, 0, -90 * side))
        m.lathe([(0.27, 0), (0.12, 0.05), (0, 0.05)], (x + side * 0.16, WHEEL, z), "white", sides=7, turn=(0, 0, -90 * side), caps=False)
    m.box((0.5, 0.12, 0.02), (0, 0.45, 3.16), "white", bevel=0)
    # Gniazdo wróbli w lufcie z tyłu i drabinka.
    for x in (0.4, 0.8):
        m.rod((x, 0.5, -2.98), (x, 2.4, -2.98), 0.025, "metal_light", sides=4, caps=False)
    for i in range(5):
        m.rod((0.4, 0.7 + i * 0.35, -2.98), (0.8, 0.7 + i * 0.35, -2.98), 0.02, "metal_light", sides=3, caps=False)
