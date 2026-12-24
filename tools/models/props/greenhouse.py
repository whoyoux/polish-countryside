"""Foliak na pomidory, 2 na 3 metry: rurki z budowy, folia na taśmę i wiadro z gnojówką przy wejściu."""

import math

RADIUS, LONG = 1.0, 3.0


def arch(z, radius=RADIUS, steps=6):
    return [(-radius, 0.0, z)] + [(-math.cos(i / steps * math.pi) * radius, 0.8 + math.sin(i / steps * math.pi) * radius, z) for i in range(steps + 1)] + [(radius, 0.0, z)]


def build(m):
    for z in (-1.47, 0, 1.47):
        m.tube(arch(z), 0.035, "metal_light", sides=3)
    m.rod((0, 1.82, -1.5), (0, 1.82, 1.5), 0.03, "metal_light", sides=4)
    points = arch(0, RADIUS + 0.03)
    m.part = "Glass"
    for (x0, y0, _), (x1, y1, _) in zip(points, points[1:]):
        length = math.hypot(x1 - x0, y1 - y0)
        with m.at(((x0 + x1) / 2, (y0 + y1) / 2, 0), (0, 0, math.degrees(math.atan2(y1 - y0, x1 - x0)))):
            m.tile((length, LONG), (0, 0, 0), "blue_light")
    m.part = "Body"
    # Tył z białej folii, dół obsypany ziemią, a z przodu podwinięta zasłona.
    m.flat([(x, y) for x, y, _ in arch(0, RADIUS)][::-1], (0, 0, -1.44), "plastic_bag")
    with m.at((0, 0, 0), (0, 180, 0)):
        m.flat([(x, y) for x, y, _ in arch(0, RADIUS)][::-1], (0, 0, 1.46), "plastic_bag")
    m.rod((-0.8, 1.42, 1.5), (0.8, 1.42, 1.5), 0.09, "plastic_bag", sides=6)
    for side in (-1, 1):
        m.box((0.1, 0.3, LONG), (side * 1.02, 0, 0), "plastic_bag", bevel=0)
        m.box((0.24, 0.12, LONG + 0.1), (side * 1.06, 0, 0), "fur", bevel=0, top=(0.4, 1))
        m.box((0.6, 0.12, 2.8), (side * 0.62, 0, 0), "fur", bevel=0)
        for i in range(3):
            z = -0.95 + i * 0.9
            m.ball((0.5, 0.95 + 0.12 * (i % 2), 0.6), (side * 0.6, 0.1, z), "green" if i % 2 else "leaves_dark", sides=6, rings=3, wobble=0.1)
            for k, y in enumerate((0.45, 0.75)):
                m.ball((0.17, 0.15, 0.17), (side * (0.36 + 0.05 * k), y, z + 0.16 - 0.28 * k), "can_red", sides=4, rings=3)
    # Dziury zaklejone taśmą na krzyż.
    for turn in (30, -50):
        m.box((0.05, 0.4, 0.02), (1.045, 0.42, 0.75), "yellow_bright", bevel=0, turn=(turn, 0, 0))
    m.cylinder(0.13, 0.26, (-0.72, 0, 1.75), "can_blue", top=0.16, sides=8, bevel=0)
    m.cylinder(0.14, 0.01, (-0.72, 0.255, 1.75), "bottle_brown", sides=8, bevel=0)
