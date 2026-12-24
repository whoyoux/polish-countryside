"""Wieniec dożynkowy: korona ze słomy na czterech pałąkach, kłosy, wstążki i czerwone jabłka. Stoi na stołku."""

import math


def build(m):
    m.box((0.62, 0.06, 0.62), (0, 0.5, 0), "wood", bevel=0)
    for x in (-0.24, 0.24):
        for z in (-0.24, 0.24):
            m.rod((x * 1.15, 0, z * 1.15), (x, 0.5, z), 0.03, "wood_dark", sides=4, caps=False)
    ring = [(math.sin(a) * 0.42, 0.66, math.cos(a) * 0.42) for a in (math.tau * i / 10 for i in range(10))]
    m.tube(ring, 0.085, "straw", sides=5, closed=True)
    for i in range(4):
        a = math.pi / 4 * i * 2
        x, z = math.sin(a), math.cos(a)
        points = [(x * 0.42, 0.7, z * 0.42), (x * 0.5, 1.0, z * 0.5), (x * 0.36, 1.3, z * 0.36), (0, 1.46, 0)]
        m.tube(points, [0.06, 0.055, 0.05, 0.045], "yellow", sides=4)
        m.ball((0.12, 0.11, 0.12), (x * 0.5, 0.97, z * 0.5), "red_bright", sides=5, rings=3)
    m.ball((0.24, 0.24, 0.24), (0, 1.42, 0), "straw", sides=7, rings=4)
    # Pęk kłosów na czubku.
    for i in range(6):
        a = math.tau * i / 6
        x, z = math.sin(a) * 0.17, math.cos(a) * 0.17
        m.rod((0, 1.6, 0), (x, 1.88, z), 0.014, "straw", sides=3, caps=False)
        m.ball((0.06, 0.18, 0.06), (x, 1.84, z), "yellow", sides=4, rings=3)
    # Kwiaty i wstążki.
    for i in range(7):
        a = math.tau * (i + 0.5) / 7
        color = ("red", "white", "blue_bright")[i % 3]
        m.ball((0.12, 0.12, 0.12), (math.sin(a) * 0.5, 0.63, math.cos(a) * 0.5), color, sides=5, rings=3)
    for i, color in enumerate(("red", "white", "red", "blue_bright")):
        m.box((0.07, 0.46, 0.012), ((i - 1.5) * 0.12, 0.16, 0.36 + (i % 2) * 0.02), color, bevel=0, turn=(-6, 0, (i - 1.5) * 6))
