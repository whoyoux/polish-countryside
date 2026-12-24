"""Wanna na deszczówkę, na czterech cegłach. Kąpie się w niej już tylko kaczuszka."""


def build(m):
    for x in (-0.5, 0.5):
        for z in (-0.18, 0.18):
            m.box((0.2, 0.14, 0.13), (x, 0, z), "brick", bevel=0)
    m.loft([(0, 0.55, 0.22, 0), (0.12, 0.74, 0.34, 0), (0.48, 0.84, 0.4, 0), (0.54, 0.9, 0.45, 0), (0.56, 0.86, 0.41, 0), (0.5, 0.78, 0.34, 0), (0.44, 0.77, 0.33, 0)],
           (0, 0.12, 0), "white", sides=12, square=0.45)
    m.loft([(0, 0.78, 0.335, 0), (0.01, 0.78, 0.335, 0)], (0, 0.57, 0), "denim", sides=12, square=0.45)
    # Zacieki po rdzy i kran, z którego nic nie leci.
    m.box((0.12, 0.3, 0.02), (0.36, 0.26, 0.395), "rust", bevel=0, turn=(9, 0, 0), top=(0.4, 1))
    m.tube([(-0.84, 0.62, 0), (-0.84, 0.86, 0), (-0.72, 0.92, 0), (-0.64, 0.84, 0)], 0.035, "metal_light", sides=5)
    for z, color in ((-0.11, "can_blue"), (0.11, "can_red")):
        m.cylinder(0.05, 0.05, (-0.84, 0.68, z), color, sides=6, bevel=0)
    # Kaczuszka i rzęsa.
    m.ball((0.24, 0.16, 0.18), (0.3, 0.55, 0.06), "yellow_bright", sides=7, rings=4)
    m.ball((0.13, 0.13, 0.12), (0.38, 0.67, 0.06), "yellow_bright", sides=6, rings=4)
    m.box((0.07, 0.03, 0.07), (0.46, 0.7, 0.06), "can_orange", bevel=0)
    for x, z, size in ((-0.35, 0.12, 0.2), (-0.1, -0.16, 0.16), (0.55, -0.12, 0.18)):
        m.cylinder(size / 2, 0.008, (x, 0.578, z), "leaves", sides=6, bevel=0)
