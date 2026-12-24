"""Stół weselny z remizy: 8,5 m desek na kozłach pod białym papierem. Miejsca na talerze są po stronie +Z, na wysokości 0.8."""


def build(m):
    long, wide = 8.5, 0.9
    m.box((long, 0.05, wide), (0, 0.73, 0), "wood_light", bevel=0)
    m.box((long + 0.08, 0.025, wide + 0.04), (0, 0.775, 0), "white", bevel=0)
    for side in (-1, 1):
        # Papier zwisa nierówno, bo ucinał go szwagier.
        points = [(-long / 2 - 0.04, 0.8), (-long / 2 - 0.04, 0.5)]
        points += [(-long / 2 + long * i / 8, 0.46 + 0.07 * m.random.random()) for i in range(1, 8)]
        points += [(long / 2 + 0.04, 0.5), (long / 2 + 0.04, 0.8)]
        m.prism(points, 0.012, (0, 0, side * (wide / 2 + 0.02)), "white")
    for i in range(5):
        x = -4.0 + i * 2.0
        for z in (-0.32, 0.32):
            m.rod((x, 0, z * 1.15), (x, 0.74, z * 0.7), 0.035, "wood", sides=4, caps=False)
        m.box((0.06, 0.06, 0.7), (x, 0.3, 0), "wood", bevel=0)
    for side in (-1, 1):
        m.box((long - 0.3, 0.05, 0.28), (0, 0.42, side * 0.82), "wood_light", bevel=0)
        for i in range(4):
            m.box((0.06, 0.42, 0.24), (-3.6 + i * 2.4, 0, side * 0.82), "wood_dark", bevel=0)
    # Kwiaty z plastiku, obrus w kratę na środku i popielniczka.
    for x in (-2.7, 0.2, 3.0):
        m.lathe([(0.05, 0), (0.07, 0.1), (0.04, 0.17)], (x, 0.8, -0.2), "blue_bright", sides=6)
        m.ball((0.24, 0.16, 0.2), (x, 0.96, -0.2), "leaves", sides=5, rings=3, wobble=0.12)
        for dx, color in ((-0.07, "can_red"), (0.07, "pink_bright"), (0, "yellow_bright")):
            m.ball((0.1, 0.09, 0.1), (x + dx, 1.09 - abs(dx), -0.18), color, sides=5, rings=3)
    m.lathe([(0.07, 0), (0.09, 0.03), (0.07, 0.015)], (1.6, 0.8, -0.1), "bottle_brown", sides=7)
