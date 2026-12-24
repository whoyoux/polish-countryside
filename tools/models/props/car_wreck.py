"""Wrak małego autka na cegłach. Silnika brak, za to rośnie w nim brzoza. Drzwi pożyczone od innego koloru."""

import math

BODY = "can_orange"


def build(m):
    for x in (-0.55, 0.55):
        for z in (-1.0, 1.0):
            m.box((0.25, 0.3, 0.32), (x, 0, z), "block", bevel=0)
    # Obrys z boku: x rysunku to przód (+Z), a grubość to szerokość auta.
    with m.at((0, 0, 0), (0, -90, 0)):
        m.prism([(-1.5, 0.3), (1.5, 0.3), (1.55, 0.58), (1.46, 0.76), (0.72, 0.9), (-1.2, 0.9), (-1.5, 0.78), (-1.56, 0.5)], 1.4, (0, 0, 0), BODY, bevel=0.035)
        m.prism([(-1.22, 0.86), (0.78, 0.86), (0.36, 1.34), (-0.82, 1.36)], 1.22, (0, 0, 0), BODY, bevel=0.035)
        for side in (-1, 1):
            sides(m, side)
    front(m)
    back(m)
    birch(m)


def sides(m, side):
    """Bok auta w układzie obrysu, na licu `side`."""
    with m.at((0, 0, side * 0.703), (0, 0 if side > 0 else 180, 0)):
        for x in (-0.98, 1.0):
            hole = [(math.cos(a) * 0.29, max(math.sin(a) * 0.29, -0.14)) for a in (i / 10 * math.tau for i in range(10))]
            m.flat(hole, (x * side, 0.44, 0.0), "black")
        # Drzwi z innego auta, tylko z jednej strony.
        if side > 0:
            m.box((0.86, 0.5, 0.03), (0.12, 0.36, 0), "blue_bright", bevel=0)
            m.box((0.12, 0.035, 0.05), (-0.18, 0.72, 0), "metal_light", bevel=0)
        m.box((1.1, 0.05, 0.03), (0.0, 0.31, 0), "rust", bevel=0)
        m.flat([(-0.16, 0), (0.1, 0.02), (0.17, 0.12), (0.03, 0.2), (-0.13, 0.14)], (1.28 * side, 0.58, 0.004), "rust")
    with m.at((0, 0, side * 0.612), (0, 0 if side > 0 else 180, 0)):
        for outline in ([(0.05, 0.95), (0.6, 0.95), (0.3, 1.27), (0.05, 1.27)], [(-0.98, 0.95), (-0.05, 0.95), (-0.05, 1.27), (-0.74, 1.28)]):
            m.flat([(x * side, y) for x, y in outline], (0, 0, 0.003), "navy")


def front(m):
    # Przednia szyba pęknięta, jedno oko wisi na kablu.
    with m.at((0, 1.1, 0.585), (-41, 0, 0)):
        m.tile((1.06, 0.5), (0, 0, 0.022), "sky", tone=0.3, turn=(90, 0, 0))
        for turn in (10, 55, 100, 150):
            m.tile((0.44, 0.016), (0.2, 0.02, 0.027), "white", tone=1, turn=(90, 0, turn))
    m.cylinder(0.12, 0.05, (-0.47, 0.64, 1.49), "metal_light", sides=9, bevel=0, turn=(82, 0, 0))
    m.cylinder(0.095, 0.02, (-0.47, 0.645, 1.535), "light_warm", sides=9, bevel=0, turn=(82, 0, 0))
    m.cylinder(0.12, 0.02, (0.47, 0.64, 1.5), "black", sides=9, bevel=0, turn=(82, 0, 0))
    m.tube([(0.47, 0.62, 1.5), (0.49, 0.5, 1.6), (0.5, 0.36, 1.6)], 0.014, "can_red", sides=3)
    m.ball((0.2, 0.2, 0.1), (0.5, 0.18, 1.61), "metal_light", sides=7, rings=4)
    m.box((1.34, 0.1, 0.09), (0.0, 0.28, 1.56), "metal_light", bevel=0, turn=(0, 0, -7))
    m.box((0.34, 0.09, 0.02), (0, 0.46, 1.55), "white", bevel=0, turn=(0, 0, 5))


def back(m):
    m.box((1.3, 0.1, 0.09), (0, 0.36, -1.55), "metal_light", bevel=0)
    for x in (-0.52, 0.52):
        m.box((0.2, 0.13, 0.04), (x, 0.56, -1.54), "can_red", bevel=0)
    # Klapa silnika otwarta na zawsze.
    m.box((0.92, 0.03, 0.5), (0, 0.9, -1.23), "black", bevel=0)
    m.box((0.95, 0.5, 0.04), (0, 0.9, -1.0), BODY, bevel=0, turn=(12, 0, 0))
    m.box((0.5, 0.05, 0.05), (0.1, 1.35, -0.3), "rust", bevel=0)


def birch(m):
    m.tube([(0.1, 0.8, -1.25), (0.14, 1.4, -1.3), (0.08, 2.05, -1.27)], [0.055, 0.045, 0.03], "birch", sides=5)
    for y in (1.15, 1.5, 1.75):
        m.box((0.1, 0.03, 0.1), (0.12, y, -1.285), "black", bevel=0, turn=(0, y * 90, 0))
    m.ball((0.95, 0.85, 0.9), (0.08, 1.7, -1.28), "leaves", sides=7, rings=5, wobble=0.09)
    for x, z in ((-0.62, 1.35), (0.66, -0.5), (-0.7, -0.55), (0.62, 0.3)):
        for lean in (-18, 0, 20):
            m.box((0.07, 0.34, 0.03), (x, 0, z), "grass", bevel=0, turn=(8, x * 90, lean), top=(0.1, 1))
