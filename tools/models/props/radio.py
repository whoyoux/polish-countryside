"""Radio z drewnianą obudową. Antena jest z wieszaka, a gra tylko jedna stacja."""


def build(m):
    m.box((0.52, 0.3, 0.2), (0, 0.02, 0), "wood", bevel=0.03)
    for x in (-0.19, 0.19):
        m.box((0.05, 0.03, 0.16), (x, 0, 0), "black", bevel=0)
    m.box((0.46, 0.24, 0.02), (0, 0.05, 0.1), "beige", bevel=0.008)
    m.box((0.22, 0.2, 0.01), (-0.1, 0.07, 0.112), "wood_dark", bevel=0)
    for i in range(5):
        m.box((0.2, 0.014, 0.012), (-0.1, 0.085 + i * 0.037, 0.115), "bread", bevel=0)
    for x in (0.07, 0.165):
        m.cylinder(0.03, 0.03, (x + 0.01, 0.11, 0.11), "wood_dark", sides=8, bevel=0.005, turn=(90, 0, 0))
    m.rod((0.2, 0.3, -0.05), (0.24, 0.52, -0.05), 0.008, "metal_light", sides=4)
    m.rod((0.24, 0.52, -0.05), (0.1, 0.62, -0.05), 0.008, "metal_light", sides=4)
    m.rod((0.1, 0.62, -0.05), (0.33, 0.66, -0.05), 0.008, "metal_light", sides=4)
    m.part = "LightDial"
    m.box((0.17, 0.06, 0.006), (0.125, 0.19, 0.112), "light_warm", bevel=0)
    m.part = "Body"
    m.box((0.008, 0.06, 0.006), (0.15, 0.19, 0.116), "red", bevel=0)
