"""Peron 3,6 x 26 m: niskie płyty, każda osiadła po swojemu, żółta linia i chwasty. Tor jest po stronie +X."""


def build(m):
    rows = 9
    for i in range(rows):
        for k in range(2):
            low = m.random.uniform(-0.012, 0.012)
            m.box((1.62 if k else 1.92, 0.055 + low, 2.84), (0.98 if k else -0.82, 0, -11.55 + i * 2.89), ("concrete", "wall_grey", "stone")[(i * 2 + k) % 3], bevel=0)
    # Krawężnik i linia, za którą się nie staje.
    m.box((0.16, 0.075, 26), (1.75, 0, 0), "concrete", bevel=0)
    for i in range(13):
        if i not in (4, 9):
            m.tile((0.2, 1.8), (1.5, 0.074, -12.0 + i * 2.0), "yellow_bright", tone=0.4 + 0.3 * m.random.random())
    for i in range(9):
        x, z = m.random.uniform(-1.5, 1.2), -11.5 + i * 2.89 + 1.44
        for k in range(2):
            m.box((0.05, 0.2, 0.02), (x + k * 0.05, 0.03, z), "leaves" if i % 2 else "leaves_dark", bevel=0, turn=(0, k * 55, (k - 1) * 24), top=(0.2, 1))
    # Śmietnik i lampa, na której mieszka gołąb.
    m.lathe([(0.17, 0), (0.22, 0.55), (0.19, 0.55), (0.15, 0.1)], (-1.5, 0.05, 3.0), "can_green", sides=8)
    for z in (-11.6, 11.6):
        m.rod((-1.6, 0, z), (-1.6, 3.6, z), 0.05, "metal", sides=5)
        m.rod((-1.6, 3.55, z), (-0.7, 3.75, z), 0.035, "metal", sides=4)
        m.lathe([(0.24, 0), (0.1, 0.13), (0.04, 0.15)], (-0.7, 3.62, z), "metal_dark", sides=8)
        m.part = "LightLamp"
        m.ball((0.18, 0.12, 0.18), (-0.7, 3.6, z), "light_warm", sides=6, rings=3)
        m.part = "Body"
