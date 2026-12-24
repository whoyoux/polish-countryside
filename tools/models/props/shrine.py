"""Kapliczka przy drodze: figurka za szybką, sztuczne kwiaty, znicze i wstążki, które ktoś wymienia co maj."""

from math import cos, pi, sin


def build(m):
    m.box((1.1, 0.24, 1.1), (0, 0, 0), "stone", bevel=0.03)
    m.box((0.96, 0.7, 0.96), (0, 0.22, 0), "white", bevel=0)
    m.box((1.08, 0.1, 1.08), (0, 0.92, 0), "stone", bevel=0)
    # Skrzynka z wnęką od frontu.
    m.box((0.8, 1.2, 0.3), (0, 1.02, -0.25), "white", bevel=0)
    for side in (-1, 1):
        m.box((0.14, 1.2, 0.5), (side * 0.33, 1.02, 0.15), "white", bevel=0)
    m.prism([(-0.27, 0), (-0.27, -0.28), *[(-cos(i / 6 * pi) * 0.27, -0.28 + sin(i / 6 * pi) * 0.24) for i in range(1, 6)], (0.27, -0.28), (0.27, 0)],
            0.5, (0, 2.22, 0.15), "white")
    m.tile((0.54, 1.1), (0, 1.56, -0.095), "navy", tone=0.8, turn=(90, 0, 0))
    for x, y in ((-0.17, 2.0), (0.18, 1.94), (0.2, 1.55), (-0.2, 1.6), (0.05, 2.06)):
        m.tile((0.045, 0.045), (x, y, -0.09), "yellow_bright", tone=1, turn=(90, 0, 45))
    figure(m)
    m.part = "Glass"
    m.tile((0.52, 1.08), (0, 1.56, 0.36), "blue_light", turn=(90, 0, 0))
    m.part = "Body"
    roof(m)
    flowers(m)


def figure(m):
    m.lathe([(0.13, 0), (0.16, 0.05), (0.12, 0.3), (0.13, 0.46), (0.07, 0.55)], (0, 1.02, 0.08), "white", sides=8)
    m.shell([(0.03, 0.175, 0.175, 0), (0.3, 0.15, 0.15, 0), (0.5, 0.15, 0.14, 0), (0.62, 0.1, 0.1, 0), (0.78, 0.05, 0.05, 0)], (0, 1.02, 0.08), "sky", (50, 310), sides=6)
    m.ball((0.14, 0.17, 0.14), (0, 1.57, 0.09), "skin", sides=6, rings=4)
    m.ball((0.1, 0.12, 0.08), (0, 1.4, 0.2), "skin", sides=4, rings=2)
    # Aureola z drutu.
    m.tube([(cos(i / 5 * 2 * pi) * 0.14, 1.67 + sin(i / 5 * 2 * pi) * 0.14, 0.0) for i in range(5)], 0.012, "gold", sides=3, closed=True)


def roof(m):
    for side in (-1, 1):
        m.box((0.76, 0.08, 1.06), (side * 0.29, 2.32, 0.06), "roof_red", bevel=0, turn=(0, 0, -side * 38))
    m.prism([(-0.42, 0), (0.42, 0), (0, 0.34)], 0.78, (0, 2.2, 0.0), "white")
    m.box((0.07, 0.6, 0.07), (0, 2.58, 0.06), "gold", bevel=0)
    m.box((0.34, 0.07, 0.07), (0, 2.94, 0.06), "gold", bevel=0)


def flowers(m):
    # Wstążki od krzyża do rogów cokołu.
    for i, (x, z) in enumerate(((-0.56, 0.52), (0.56, 0.52), (-0.56, -0.5), (0.56, -0.5))):
        color = ("can_blue", "white", "pink_bright", "yellow_bright")[i]
        points = [(x * 0.06, 2.86, 0.06), (x * 0.8, 2.34, z * 0.75), (x * 1.08, 1.7, z * 1.12), (x * 1.0, 1.0, z)]
        m.tube(points, [0.014, 0.02, 0.022, 0.02], color, sides=3)
        m.ball((0.12, 0.1, 0.12), (x * 0.98, 0.98, z), color, sides=4, rings=2)
    for side in (-1, 1):
        m.lathe([(0.05, 0), (0.08, 0.1), (0.05, 0.2)], (side * 0.3, 1.02, 0.44), "glass_clear" if side < 0 else "mustard_dark", sides=6)
        for i, color in enumerate(("can_red", "white", "yellow_bright", "pink_bright")):
            angle = i / 4 * 2 * pi + side
            m.ball((0.13, 0.12, 0.13), (side * 0.3 + cos(angle) * 0.075, 1.24 + 0.05 * (i % 2), 0.44 + sin(angle) * 0.07), color, sides=4, rings=3)
    for x, color in ((-0.07, "can_red"), (0.09, "can_yellow")):
        m.lathe([(0.05, 0), (0.05, 0.11)], (x, 1.02, 0.44), color, sides=5, caps=False)
        m.cylinder(0.055, 0.03, (x, 1.13, 0.44), "gold", top=0.03, sides=5, bevel=0)
