"""Ławka spod sklepu: dwie betonowe nogi i trzy grube deski, każda z innego kompletu."""


def build(m):
    for x in (-0.7, 0.7):
        m.box((0.2, 0.09, 0.42), (x, 0, 0), "concrete", bevel=0.025)
        m.box((0.14, 0.27, 0.3), (x, 0.07, 0), "concrete", bevel=0.025, top=(0.9, 1.15))
        m.box((0.16, 0.1, 0.42), (x, 0.32, 0), "concrete", bevel=0.025)
    planks = [(-0.152, "wood", 1.8, 0.0, 0.5), (0.0, "wood_light", 1.74, 0.02, -0.4), (0.152, "wood", 1.8, 0.0, 0.3)]
    for z, color, length, shift, turn in planks:
        m.box((length, 0.08, 0.138), (shift, 0.42, z), color, bevel=0.018, turn=(0, turn, 0))
        for x in (-0.7, 0.7):
            m.cylinder(0.022, 0.012, (x, 0.498, z), "metal_dark", sides=6, bevel=0)
