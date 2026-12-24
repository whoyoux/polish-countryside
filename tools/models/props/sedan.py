"""Mały sedan z dawnych lat. Marka nieznana, bo znaczek ktoś odkręcił. Przodem do +Z.
Część Paint jest biała, a gra maluje ją na kolor podwórka."""


def build(m):
    m.part = "Paint"
    with m.shade(0.2, 1.4):
        m.box((1.52, 0.42, 3.7), (0, 0.32, 0), "tint", bevel=0.05)
        m.box((1.46, 0.16, 1.1), (0, 0.72, 1.24), "tint", bevel=0.03, top=(0.94, 0.94))
        m.box((1.46, 0.16, 0.8), (0, 0.72, -1.4), "tint", bevel=0.03, top=(0.94, 0.94))
        m.box((1.22, 0.07, 1.25), (0, 1.3, -0.22), "tint", bevel=0.02, top=(0.92, 0.9))
        for side in (-1, 1):
            for z, end in ((0.68, 0.36), (-0.24, -0.24), (-1.02, -0.82)):
                m.rod((side * 0.7, 0.74, z), (side * 0.58, 1.33, end), 0.035, "tint", sides=4, caps=False)
    m.part = "Body"
    m.box((1.36, 0.56, 1.66), (0, 0.74, -0.17), "blue_light", bevel=0, top=(0.84, 0.72))
    m.box((1.4, 0.2, 3.5), (0, 0.2, 0), "metal_dark", bevel=0)
    # Zderzaki, grill i światła.
    for z, side in ((1.9, 1), (-1.9, -1)):
        m.box((1.56, 0.1, 0.1), (0, 0.36, z), "metal_light", bevel=0.015)
        m.box((0.42, 0.11, 0.02), (0, 0.47, z - side * 0.02), "white", bevel=0)
    m.box((0.8, 0.16, 0.03), (0, 0.53, 1.86), "grey_dark", bevel=0)
    for side in (-1, 1):
        m.lathe([(0.11, 0), (0.09, 0.04)], (side * 0.57, 0.61, 1.84), "light_warm", sides=8, turn=(90, 0, 0))
        m.box((0.2, 0.14, 0.03), (side * 0.6, 0.55, -1.86), "red_bright", bevel=0)
        m.box((0.02, 0.03, 0.14), (side * 0.77, 0.68, 0.02), "metal_light", bevel=0)
        m.box((0.02, 0.03, 0.14), (side * 0.77, 0.68, -0.72), "metal_light", bevel=0)
        m.box((0.14, 0.1, 0.05), (side * 0.82, 0.82, 0.62), "black", bevel=0)
        for z in (1.15, -1.15):
            m.cylinder(0.29, 0.17, (side * 0.63, 0.29, z), "black", sides=11, bevel=0, turn=(0, 0, -90 * side))
            m.cylinder(0.16, 0.02, (side * 0.8, 0.29, z), "metal_light", sides=8, bevel=0, turn=(0, 0, -90 * side))
    m.box((0.3, 0.02, 0.34), (0.35, 0.885, 1.2), "rust", bevel=0)
