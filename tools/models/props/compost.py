"""Kompostownik ze starych palet: skorupki, obierki, widły i jeden kalosz, bo też się kiedyś rozłoży."""


def build(m):
    for x in (-0.62, 0.62):
        for z in (-0.6, 0.6):
            m.box((0.11, 0.92, 0.11), (x, 0, z), "wood_dark", bevel=0)
    for i, color in enumerate(("wood", "wood_grey", "wood_light", "wood")):
        y = 0.08 + i * 0.21
        for z in (-0.64, 0.64):
            m.box((1.34, 0.15, 0.05), (0, y, z), color if z > 0 or i != 1 else "teal", bevel=0, turn=(0, 0, (0, 1.5, -1, 3)[i]))
        m.box((0.05, 0.15, 1.24), (0.66, y, 0), color, bevel=0)
        if i < 2:
            m.box((0.05, 0.15, 1.24), (-0.66, y, 0), color, bevel=0)
    m.ball((1.24, 0.9, 1.16), (0, 0.12, 0), "fur", sides=9, rings=5, wobble=0.05, square=0.45)
    # To, co zostało z niedzielnego obiadu.
    for x, z, y, color, size in ((-0.3, 0.2, 0.93, "white", 0.13), (-0.12, 0.32, 0.9, "white", 0.11), (0.25, -0.2, 0.96, "leaves", 0.24), (-0.05, -0.25, 0.97, "can_orange", 0.12), (0.3, 0.25, 0.9, "grass", 0.2)):
        m.ball((size, size * 0.6, size), (x, y, z), color, sides=5, rings=3, wobble=0.1)
    m.tube([(0.1, 1.0, 0.0), (0.2, 1.05, 0.08), (0.32, 1.01, 0.05)], 0.03, "yellow_bright", sides=4)
    # Kalosz podeszwą do góry.
    with m.at((-0.33, 0.9, -0.22), (0, 30, 160)):
        m.cylinder(0.075, 0.26, (0, -0.1, 0), "can_green_dark", sides=6, bevel=0)
        m.box((0.13, 0.1, 0.27), (0, -0.2, 0.06), "can_green_dark", bevel=0)
    # Widły wbite na sztorc.
    m.rod((0.32, 0.9, 0.0), (0.5, 1.75, 0.02), 0.026, "wood_light", sides=5)
    m.rod((0.44, 1.75, 0.02), (0.58, 1.73, 0.02), 0.03, "black", sides=5)
    for z in (-0.11, 0, 0.11):
        m.rod((0.24, 0.62, z), (0.31, 0.94, z), 0.014, "metal", sides=3)
    m.rod((0.31, 0.94, -0.13), (0.31, 0.94, 0.13), 0.018, "metal", sides=4)
