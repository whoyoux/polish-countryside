"""Grządka z kapustą, marchewką i pomidorami przy tyczkach. Pilnuje jej płyta CD na sznurku."""


def build(m):
    for z in (-0.62, 0.62):
        m.box((2.5, 0.2, 0.06), (0, 0, z), "wood_grey", bevel=0)
    for x in (-1.25, 1.25):
        m.box((0.06, 0.2, 1.3), (x, 0, 0), "wood_grey", bevel=0)
    m.box((2.44, 0.14, 1.2), (0, 0, 0), "wood_dark", bevel=0)
    for z in (-0.4, 0, 0.4):
        m.box((2.3, 0.07, 0.24), (0, 0.13, z), "bark", bevel=0, top=(1, 0.5))
    for i in range(4):
        x = -0.95 + i * 0.36
        m.ball((0.27, 0.22, 0.27), (x, 0.17, 0.4), "lime", sides=7, rings=4)
        m.lathe([(0.08, 0), (0.2, 0.08)], (x, 0.17, 0.4), "leaves", sides=6, caps=False)
    for i in range(6):
        x = -1.02 + i * 0.26
        m.cylinder(0.035, 0.05, (x, 0.18, 0), "orange", sides=5, bevel=0)
        for turn in (0, 120, 240):
            with m.at((x, 0.2, 0), (0, turn, 0)):
                m.rod((0, 0, 0), (0.07, 0.2, 0), 0.02, "leaves", sides=3, top=0)
    for i in range(3):
        x = 0.62 + i * 0.24
        z = -0.4 + (i % 2) * 0.12
        m.rod((x, 0.1, z), (x, 1.05, z), 0.015, "wood_light", sides=4)
        m.ball((0.2, 0.6, 0.2), (x, 0.3, z), "leaves_dark", sides=6, rings=4, wobble=0.12)
        for k in range(2):
            m.ball((0.08, 0.08, 0.08), (x + 0.09 - k * 0.09, 0.42 + k * 0.15, z + 0.08), "red_bright", sides=5, rings=3)
    m.rod((-0.9, 0.1, -0.4), (-0.9, 1.0, -0.4), 0.018, "wood_light", sides=4)
    m.cylinder(0.09, 0.012, (-0.9, 0.78, -0.38), "sky", sides=10, bevel=0, turn=(90, 0, 0))
