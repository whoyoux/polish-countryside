"""Wysoka trawa z wiechami, której nikt nie skosił."""

from math import cos, sin

from plants import blade, tuft


def build(m):
    m.part = "Leaves"
    tuft(m, 5, 0.14, 0.42, 0.03, ("olive", "grass", "leaves"))
    for i in range(3):
        angle, lean = i * 2.2 + 0.5, 0.12 + 0.05 * i
        x, z = cos(angle) * lean, sin(angle) * lean
        blade(m, (x * 0.2, 0, z * 0.2), (x, 0.62, z), 0.014, "olive")
        m.rod((x * 0.8, 0.46, z * 0.8), (x * 1.25, 0.76, z * 1.25), 0.03, "straw", sides=3, top=0, caps=False)
