"""Garść kłosów z rzędu na polu."""

from math import sin

from plants import blade


def build(m):
    m.part = "Leaves"
    pick = m.random.uniform
    for i in range(6):
        x, z = -0.25 + i * 0.1, sin(i * 2.4) * 0.12
        lean, tall = pick(-0.1, 0.1), pick(0.84, 1.0)
        # Jaśniej od samego dolu, bo łan rośnie gęsto i sam sobie robi cień.
        with m.shade(-0.6, 0.9):
            blade(m, (x, 0.01, z), (x + lean, tall, z), 0.032, "straw")
        m.rod((x + lean * 0.75, tall - 0.24, z), (x + lean * 1.4, tall + 0.05, z * 1.2), 0.055, "hair_blond", sides=3, top=0, caps=False)
