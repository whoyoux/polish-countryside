"""Jabłoń z pniem bielonym wapnem. Jabłka są kwaśne, ale i tak znikają."""

from plants import apples, crown


def build(m):
    m.tube([(0, 0, 0), (0.03, 1.1, 0)], [0.2, 0.16], "white", sides=6)
    m.tube([(0.03, 1.1, 0), (-0.05, 1.8, 0.03), (0.08, 2.8, 0)], [0.16, 0.14, 0.08], "bark", sides=6)
    for end in ((0.95, 2.6, 0.25), (-0.9, 2.5, -0.2)):
        m.rod((0, 1.6, 0), end, 0.08, "bark", sides=4, top=0.04, caps=False)
    m.part = "Leaves"
    crown(m, ((0, 2.35, 0, 2.6, 1.9), (0.95, 2.0, 0.25, 1.7, 1.35), (-0.95, 1.95, -0.15, 1.7, 1.4)), ("leaves", "grass"))
    apples(m, ((0.4, 2.45, 1.12), (-0.5, 2.9, 1.05), (1.35, 2.3, 0.9), (1.7, 2.75, 0.1), (-1.5, 2.35, 0.45), (-0.75, 2.4, -1.05), (0.6, 2.7, -1.1)))
