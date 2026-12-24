"""Gablota na ogłoszenia z daszkiem. Gra pisze na pasku u góry (0, 1.99, 0.075) i na dużej kartce (-0.4, 1.4, 0.07)."""


def build(m):
    for x in (-0.92, 0.92):
        m.box((0.12, 2.1, 0.12), (x, 0, 0), "wood", bevel=0.01)
    m.box((1.76, 1.16, 0.08), (0, 0.92, 0), "wood_light", bevel=0)
    m.box((1.8, 0.24, 0.11), (0, 1.87, 0), "wood_dark", bevel=0)
    m.box((1.96, 0.08, 0.12), (0, 0.85, 0), "wood", bevel=0)
    for side in (-1, 1):
        m.box((2.3, 0.05, 0.36), (0, 2.12, side * 0.13), "roof_brown", bevel=0, turn=(side * 28, 0, 0))
    papers = ((-0.4, 1.4, 0.72, 0.86, "white", -1), (0.36, 1.66, 0.42, 0.3, "yellow_bright", 3), (0.62, 1.27, 0.3, 0.42, "white", -4), (0.24, 1.2, 0.34, 0.44, "sky", 2))
    for x, y, wide, tall, color, turn in papers:
        with m.at((x, y, 0.045), (0, 0, turn)):
            m.tile((wide, tall), (0, 0, 0.004), color, tone=0.75, turn=(90, 0, 0))
            m.ball((0.045, 0.045, 0.03), (0, tall / 2 - 0.05, 0.012), "can_red", sides=4, rings=3)
            for i in range(3 if x > 0 else 0):
                m.tile((wide * 0.7, 0.025), (0, tall * 0.18 - i * 0.08, 0.008), "grey_dark", tone=0.6, turn=(90, 0, 0))
