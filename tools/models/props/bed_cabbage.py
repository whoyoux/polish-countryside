"""Grządka z kapustą, 1,5 na 5 metrów, w ramie z desek. Jedną główkę ktoś już napoczął i dalej tam siedzi."""

import garden


def build(m):
    garden.bed(m)
    for i in range(9):
        x = -0.36 if i % 2 else 0.36
        z = -2.1 + i * 0.525
        if i == 4:
            stump(m, x, z)
            continue
        size = 1.0 + 0.14 * ((i * 5) % 3 - 1)
        with m.at((x, 0.13, z), (0, i * 50, 0)):
            m.lathe([(0.08, 0), (0.3 * size, 0.09), (0.37 * size, 0.22 * size)], (0, 0, 0), "grass" if i % 3 else "green", sides=7, caps=False)
            m.ball((0.46 * size, 0.4 * size, 0.46 * size), (0, 0.03, 0), "leaves" if i % 2 else "lime", sides=7, rings=4, wobble=0.03)


def stump(m, x, z):
    m.cylinder(0.05, 0.1, (x, 0.12, z), "leaves", sides=5, bevel=0)
    # Ślimak z muszlą.
    m.tube([(x - 0.2, 0.15, z), (x - 0.02, 0.15, z + 0.05), (x + 0.12, 0.17, z + 0.05), (x + 0.15, 0.27, z + 0.05)], [0.02, 0.045, 0.045, 0.03], "skin", sides=5)
    m.ball((0.2, 0.2, 0.13), (x - 0.03, 0.17, z + 0.04), "crust", sides=7, rings=4)
