"""Parasol, trzymany w ręku za rączkę. Początek układu to dolny koniec rączki."""

import math


def build(m):
    m.rod((0, 0.02, 0), (0, 1.36, 0), 0.016, "metal_dark", sides=5)
    m.tube([(0, 0.1, 0), (0, 0.03, 0.02), (0, 0.015, 0.06), (0, 0.05, 0.09)], 0.022, "wood_dark", sides=5)
    # Czasza w ośmiu klinach na przemian i czubek.
    for i in range(8):
        middle = 360 / 8 * i
        m.shell([(1.0, 0.68, 0.68, 0), (1.14, 0.58, 0.58, 0), (1.25, 0.36, 0.36, 0), (1.31, 0.02, 0.02, 0)], (0, 0, 0), "red" if i % 2 else "cream",
                arc=(middle - 22.5, middle + 22.5), sides=2, depth=0.02)
    m.cylinder(0.02, 0.09, (0, 1.3, 0), "metal_light", top=0.006, sides=5, bevel=0)
