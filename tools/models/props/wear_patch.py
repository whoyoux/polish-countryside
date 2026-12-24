"""Opaska na oko. Oko jest zdrowe, ale historia lepsza."""

import people


def build(m):
    base = 1.4
    with m.at((0, -base, 0)):
        with m.at((0.185, 1.55, 0.44), (-4, 14, 0)):
            m.loft([(-0.03, 0.15, 0.15, 0), (0.0, 0.15, 0.15, 0), (0.02, 0.1, 0.1, 0)], (0, 0, 0), "black", sides=10, turn=(90, 0, 0), square=0.2)
        # Pasek idzie skosem dookoła głowy.
        surface = people.on_skull(0.055)
        m.tube([people.spot(surface, 1.66 + 0.13 * (1 if angle in range(150, 340) else 0.2), angle)[0] for angle in range(24, 385, 24)], 0.02, "black", sides=4)
