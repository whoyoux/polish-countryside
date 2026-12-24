"""Gitara z wersalki. Struny są cztery i pół. Stoi pionowo, przodem do +Z, spód pudła na zerze."""

import math


def build(m):
    outline = []
    for i in range(20):
        a = i / 20 * math.tau
        y = -math.cos(a)
        wide = 0.17 if y < 0 else 0.13
        waist = 1 - 0.28 * math.exp(-((y - 0.15) / 0.28) ** 2)
        outline.append((math.sin(a) * wide * waist, 0.22 + y * 0.22))
    m.prism(outline, 0.09, (0, 0, 0), "wood_light", bevel=0.008)
    m.cylinder(0.045, 0.004, (0, 0.27, 0.045), "wood_dark", sides=12, bevel=0, turn=(90, 0, 0))
    m.box((0.1, 0.018, 0.015), (0, 0.12, 0.052), "wood_dark", bevel=0)
    m.box((0.045, 0.46, 0.025), (0, 0.42, 0.04), "wood", bevel=0.004)
    m.box((0.07, 0.13, 0.02), (0, 0.87, 0.035), "wood_dark", bevel=0.004)
    for i in range(4):
        x = -0.015 + i * 0.01
        m.rod((x, 0.13, 0.066), (x, 0.9, 0.068), 0.0012, "metal_light", sides=3, caps=False)
    for side in (-1, 1):
        for i in range(3):
            m.rod((side * 0.03, 0.9 + i * 0.035, 0.045), (side * 0.055, 0.9 + i * 0.035, 0.045), 0.007, "metal_light", sides=5)
    # Taśma klejąca trzyma pudło w całości.
    m.box((0.27, 0.035, 0.094), (0, 0.33, 0), "plastic_bag", bevel=0, turn=(0, 0, 9))
