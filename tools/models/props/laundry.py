"""Pranie na sznurku: 5 metrów wzdłuż X. Każda rzecz to osobna część Cloth1..6 zaczepiona na sznurku, a wiatrem rusza gra."""

ROPE = 1.86


def build(m):
    for x in (-2.5, 2.5):
        m.cylinder(0.05, 2.0, (x, 0, 0), "metal", sides=6, bevel=0)
        m.box((0.06, 0.06, 0.5), (x, 1.9, 0), "metal", bevel=0)
    m.tube([(-2.5, 1.95, 0), (-1.2, ROPE + 0.02, 0), (0, ROPE, 0), (1.2, ROPE + 0.02, 0), (2.5, 1.95, 0)], 0.01, "white", sides=3)
    things = ((sheet, -1.75), (pants, -0.85), (vest, -0.15), (sock, 0.4), (sock, 0.62), (shirt, 1.45))
    for i, (thing, x) in enumerate(things):
        m.part = f"Cloth{i + 1}"
        m.pivots[m.part] = (x, ROPE, 0)
        thing(m, x)
        for side in (-1, 1):
            m.box((0.03, 0.09, 0.05), (x + side * (0.05 if thing is sock else 0.2), ROPE - 0.04, 0), "yellow_bright", bevel=0)
    m.part = "Body"


def cloth(m, x, outline, color, thick=0.03):
    m.prism([(px, py - thick) for px, py in outline], thick, (x, ROPE, 0), color)


def sheet(m, x):
    cloth(m, x, [(-0.5, -1.15), (0.48, -1.1), (0.5, 0), (-0.5, 0)], "sky")
    for i in range(3):
        m.box((0.98, 0.09, 0.036), (x, ROPE - 0.95 + i * 0.32, 0), "white", bevel=0)


def pants(m, x):
    # Gacie z kalesonami, duma suszarni.
    cloth(m, x, [(-0.27, -0.95), (-0.06, -0.95), (0, -0.38), (0.06, -0.95), (0.27, -0.95), (0.25, 0), (-0.25, 0)], "white")
    m.box((0.5, 0.06, 0.04), (x, ROPE - 0.09, 0), "can_blue", bevel=0)


def vest(m, x):
    cloth(m, x, [(-0.25, -0.72), (0.25, -0.72), (0.25, -0.25), (0.17, -0.18), (0.17, 0), (0.1, 0), (0.08, -0.16), (-0.08, -0.16), (-0.1, 0), (-0.17, 0), (-0.17, -0.18), (-0.25, -0.25)], "cream")


def sock(m, x):
    color = "red_bright" if x < 0.5 else "can_green"
    cloth(m, x, [(-0.05, -0.36), (0.13, -0.36), (0.15, -0.28), (0.06, -0.24), (0.06, 0), (-0.05, 0)], color)


def shirt(m, x):
    cloth(m, x, [(-0.27, -0.8), (0.27, -0.8), (0.27, -0.3), (0.45, -0.42), (0.52, -0.25), (0.28, 0), (-0.28, 0), (-0.52, -0.25), (-0.45, -0.42), (-0.27, -0.3)], "can_red")
    for i in range(3):
        m.box((0.54, 0.06, 0.036), (x, ROPE - 0.72 + i * 0.2, 0), "white", bevel=0)
