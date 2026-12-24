"""Furtka z prętów spawana przez szwagra, ze słońcem pośrodku. Zawiasy są na x = 0, skrzydło idzie w +X."""

import math


def build(m):
    with m.at((0.58, 0, 0)):
        m.ring((1.1, 0.95), 0.05, 0.05, (0, 0.02, 0), "can_green_dark")
        with m.at((0, 0, 0), (0, 180, 0)):
            m.ring((1.1, 0.95), 0.05, 0.05, (0, 0.02, 0), "can_green_dark")
        for i in range(8):
            angle = i / 8 * math.tau
            reach = min(0.52 / max(abs(math.cos(angle)), 1e-6), 0.45 / max(abs(math.sin(angle)), 1e-6))
            m.rod((math.cos(angle) * 0.12, 0.5 + math.sin(angle) * 0.12, 0), (math.cos(angle) * reach, 0.5 + math.sin(angle) * reach, 0),
                  0.018, "can_green_dark", sides=4, caps=False)
        m.cylinder(0.14, 0.04, (0, 0.5, -0.02), "yellow_bright", sides=10, bevel=0, turn=(90, 0, 0))
    m.box((0.05, 0.1, 0.14), (1.08, 0.5, 0), "metal_light", bevel=0)
