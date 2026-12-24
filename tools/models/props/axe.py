"""Siekiera do drewna. Trzonek stoi, ostrze patrzy w +Z."""


def build(m):
    m.rod((0, 0, 0), (0, 0.78, 0), 0.026, "wood_light", sides=7, top=0.024)
    m.rod((0, 0, 0), (0, 0.05, 0), 0.034, "wood_dark", sides=7, top=0.028)
    m.box((0.055, 0.12, 0.13), (0, 0.65, 0.0), "metal_dark", bevel=0.01)
    m.prism([(0.05, -0.05), (0.19, -0.1), (0.21, 0.0), (0.19, 0.11), (0.05, 0.06)], 0.045, (0, 0.71, 0), "metal_dark", turn=(0, -90, 0))
    m.prism([(0.175, -0.105), (0.215, -0.11), (0.235, 0.0), (0.215, 0.12), (0.175, 0.112)], 0.028, (0, 0.71, 0), "metal_light", turn=(0, -90, 0))
