"""Człon z kabiną, przodem do +Z: trzy szyby, trzy reflektory i mina, jakby jechał za karę. Tył jest taki sam jak train_car."""

from vehicles.train_car import HIGH, LONG, shell


def build(m):
    shell(m)
    z = LONG / 2
    with m.shade(0.4, 3.6):
        m.box((2.66, 0.62, 0.24), (0, 0.95, z + 0.1), "blue", bevel=0, top=(1, 0.9))
        m.box((2.66, 0.5, 0.22), (0, 1.57, z + 0.09), "yellow", bevel=0)
        m.box((2.66, 0.52, 0.22), (0, 2.88, z + 0.07), "yellow", bevel=0, top=(0.94, 1))
        for x, wide in ((-1.24, 0.18), (-0.42, 0.12), (0.42, 0.12), (1.24, 0.18)):
            m.box((wide, 0.84, 0.18), (x, 2.05, z + 0.08), "yellow", bevel=0)
    for x in (-0.83, 0, 0.83):
        m.tile((0.72, 0.8), (x, 2.47, z + 0.09), "sky", tone=0.35, turn=(90, 0, 0))
    for x in (-0.5, 0.5):
        m.rod((x, 2.08, z + 0.17), (x + 0.24, 2.5, z + 0.15), 0.014, "black", sides=3)
    # Zderzaki, sprzęg i zgarniacz.
    m.box((2.4, 0.24, 0.16), (0, 0.66, z + 0.14), "red", bevel=0)
    for x in (-0.82, 0.82):
        m.lathe([(0.07, 0), (0.07, 0.28), (0.2, 0.3), (0.2, 0.36)], (x, 0.78, z + 0.2), "metal", sides=8, turn=(90, 0, 0))
    m.box((2.0, 0.28, 0.06), (0, 0.28, z + 0.1), "metal_dark", bevel=0, turn=(-14, 0, 0))
    m.box((1.0, 0.28, 0.06), (0, 2.98, z + 0.19), "black", bevel=0)
    m.part = "LightFront"
    for x, y in ((-0.85, 1.4), (0.85, 1.4)):
        m.lathe([(0.17, 0), (0.13, 0.05)], (x, y, z + 0.2), "light_warm", sides=8, turn=(90, 0, 0))
    m.lathe([(0.13, 0), (0.1, 0.05)], (0, HIGH + 0.02, z + 0.16), "light_warm", sides=8, turn=(90, 0, 0))
    m.part = "Body"
