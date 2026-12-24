"""Wersalka, która wyszła przez okno trzeciego piętra. Dwa metry na 0,9."""

import math


def build(m):
    for x in (-0.85, 0.85):
        for z in (-0.3, 0.3):
            m.box((0.1, 0.14, 0.1), (x, 0, z), "wood_dark", bevel=0)
    m.box((1.96, 0.2, 0.82), (0, 0.12, 0), "wood", bevel=0.02)
    for x, sink in ((-0.47, 0.0), (0.47, -0.04)):
        m.box((0.92, 0.2, 0.74), (x, 0.31 + sink, 0.04), "olive", bevel=0.045, turn=(0, 0, 2 if x > 0 else 0))
        m.box((0.92, 0.52, 0.2), (x, 0.42, -0.33), "olive", bevel=0.045, turn=(-12, 0, 0))
        # Kwiaty z tapicerki.
        for k in range(3):
            m.tile((0.13, 0.13), (x - 0.26 + k * 0.26, 0.518 + sink * (0.9 if x > 0 else 1) + (0.008 * (k - 1) if x > 0 else 0), 0.1 + 0.13 * (k % 2)), "can_orange" if k % 2 else "wine", tone=0.7, turn=(0, 45, 0))
    for side in (-1, 1):
        m.box((0.16, 0.48, 0.84), (side * 0.99, 0.13, 0), "wood_light", bevel=0.03)
    # Sprężyna i pilot, którego wszyscy szukali.
    for x, z in ((0.55, 0.2), (0.35, -0.05)):
        m.tube([(x + math.cos(i * 1.57) * 0.06, 0.46 + i * 0.03, z + math.sin(i * 1.57) * 0.06) for i in range(8)], 0.013, "metal_light", sides=3)
    m.box((0.07, 0.03, 0.2), (-0.5, 0.515, 0.22), "black", bevel=0, turn=(0, 35, 0))
    m.box((0.02, 0.012, 0.02), (-0.47, 0.545, 0.26), "can_red", bevel=0)
    # Ręcznik plażowy przewieszony przez poręcz.
    for wide, color in ((0.52, "can_blue"), (0.3, "white"), (0.12, "can_blue")):
        out = (0.52 - wide) * 0.02
        m.box((0.2 + out, 0.03 + out, wide), (-0.99, 0.6, 0.06), color, bevel=0)
        m.box((0.03 + out, 0.36, wide), (-1.085, 0.26, 0.06), color, bevel=0)
