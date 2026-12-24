"""Sterta worków po tygodniu strajku śmieciarzy: czarne worki, jeden niebieski, karton i to, co z nich wypadło."""


def build(m):
    bags = [((-0.42, 0, 0.05), (0.72, 0.62, 0.66), "black", 10), ((0.3, 0, 0.12), (0.78, 0.56, 0.7), "black", -30),
            ((-0.05, 0, -0.34), (0.74, 0.7, 0.62), "grey_dark", 50), ((0.02, 0.44, -0.08), (0.66, 0.52, 0.6), "blue_bright", 80),
            ((0.78, 0, -0.22), (0.56, 0.46, 0.52), "black", 15)]
    for (x, y, z), size, color, turn in bags:
        m.ball(size, (x, y, z), color, sides=9, rings=6, turn=(0, turn, 0), wobble=0.045, square=0.25)
        # Zawiązany czubek.
        top = y + size[1] * 0.94
        m.cylinder(0.035, 0.09, (x + 0.02, top, z), color, top=0.075, sides=6, bevel=0, turn=(6, turn, 8))
    # Karton, który miał trafić do makulatury.
    m.box((0.42, 0.34, 0.36), (-0.78, 0, -0.3), "wood_light", bevel=0.01, turn=(0, 24, 0))
    m.box((0.4, 0.015, 0.2), (-0.88, 0.36, -0.1), "wood_light", bevel=0, turn=(38, 24, 0))
    # Butelka, puszki i skórka od banana.
    m.lathe([(0.045, 0), (0.045, 0.2), (0.016, 0.28), (0.016, 0.34)], (0.55, 0.05, 0.62), "bottle_green", sides=7, turn=(90, 35, 0))
    m.cylinder(0.04, 0.14, (-0.35, 0.04, 0.6), "red_bright", sides=8, bevel=0, turn=(90, -50, 0))
    m.cylinder(0.04, 0.14, (0.12, 0.04, 0.72), "yellow_bright", sides=8, bevel=0, turn=(90, 15, 0))
    for turn in (0, 120, 240):
        m.box((0.05, 0.015, 0.16), (-0.02, 0.005, 0.55), "yellow", bevel=0, turn=(0, turn, 0), top=(0.6, 0.9))
