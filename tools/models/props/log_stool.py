"""Pieniek do siedzenia, wypolerowany spodniami. Promień 0,24, wysokość 0,42."""


def build(m):
    m.lathe([(0.27, 0), (0.24, 0.07), (0.235, 0.37), (0.245, 0.4)], (0, 0, 0), "bark", sides=11)
    m.lathe([(0.225, 0), (0.215, 0.02)], (0, 0.4, 0), "wood_light", sides=11)
    for radius, tone in ((0.15, "wood"), (0.12, "wood_light"), (0.06, "wood"), (0.035, "wood_light")):
        m.cylinder(radius, 0.004 + (0.16 - radius) * 0.06, (0.01, 0.418, 0), tone, sides=9, bevel=0)
    m.cylinder(0.055, 0.14, (0.21, 0.24, 0.06), "bark", top=0.045, sides=6, bevel=0, turn=(0, 0, -62))
    m.ball((0.16, 0.09, 0.14), (-0.2, 0.0, 0.17), "leaves", sides=6, rings=3)
