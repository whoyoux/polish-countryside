"""Kładka nad stawem, z której łowi się głównie kalosze. Idzie od brzegu (z = 0) w głąb wody (+Z) na 5 metrów."""


def build(m):
    pick = m.random.uniform
    for z in (0.6, 2.7, 4.7):
        for side in (-1, 1):
            m.rod((side * 0.55, 0, z), (side * 0.55, 0.62 if z > 4 else 0.3, z), 0.07, "bark", sides=6)
    for side in (-1, 1):
        m.box((0.1, 0.1, 4.9), (side * 0.48, 0.16, 2.5), "wood_dark", bevel=0)
    for i in range(16):
        if i == 9:
            continue
        m.box((1.36 + pick(-0.08, 0.08), 0.05, 0.27), (pick(-0.04, 0.04), 0.26, 0.3 + i * 0.305), ("wood_grey", "wood", "wood_light")[int(pick(0, 2.99))],
              bevel=0, turn=(0, pick(-3, 3), 0))
    m.box((1.2, 0.05, 0.9), (0, 0.135, -0.2), "wood_grey", bevel=0, turn=(-18, 0, 0))
    # Wędka z kija, spławik i kalosz, czyli dzisiejszy połów.
    m.rod((0.4, 0.3, 4.4), (1.5, 1.5, 6.6), 0.02, "wood_light", sides=4, top=0.008)
    m.rod((1.5, 1.5, 6.6), (1.55, 0.05, 6.7), 0.006, "white", sides=3, caps=False)
    m.ball((0.1, 0.14, 0.1), (1.55, 0.0, 6.7), "red_bright", sides=5, rings=3)
    with m.at((-0.35, 0.31, 3.9), (0, 35, 0)):
        m.lathe([(0.075, 0), (0.07, 0.12), (0.09, 0.36), (0.075, 0.36), (0.06, 0.2)], (0, 0, 0), "green_dark", sides=7, caps=False)
        m.ball((0.15, 0.12, 0.28), (0, 0, 0.1), "green_dark", sides=6, rings=3)
    m.lathe([(0.12, 0), (0.15, 0.26), (0.13, 0.26), (0.11, 0.04)], (0.42, 0.31, 3.2), "metal_light", sides=8, caps=False)
