"""Kostka słomy przewiązana sznurkiem, z odstającymi źdźbłami."""


def build(m):
    m.box((1.0, 0.46, 0.5), (0, 0, 0), "straw", bevel=0.04)
    for x in (-0.26, 0.26):
        m.box((0.03, 0.475, 0.515), (x, 0, 0), "wood", bevel=0)
    for i in range(14):
        x, side = m.random.uniform(-0.45, 0.45), m.random.choice((-1, 1))
        y = m.random.uniform(0.06, 0.4)
        m.rod((x, y, side * 0.24), (x + m.random.uniform(-0.08, 0.08), y + m.random.uniform(-0.05, 0.08), side * m.random.uniform(0.29, 0.34)),
              0.009, "yellow", sides=3, caps=False)
    for i in range(6):
        x = m.random.uniform(-0.45, 0.45)
        m.rod((x, 0.45, m.random.uniform(-0.2, 0.2)), (x + 0.06, 0.52, m.random.uniform(-0.2, 0.2)), 0.009, "yellow", sides=3, caps=False)
