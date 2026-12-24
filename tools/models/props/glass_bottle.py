"""Pusta butelka z brązowego szkła. Ktoś już skubał etykietę."""

import goods


def build(m):
    goods.bottle(m, 0.076, 0.2, 0.44, 0.03, "bottle_brown", "bottle_brown", 0.03, cap_radius=0.037)
    m.wrap([(-0.075, 0), (0.05, 0), (0.075, 0.03), (0.06, 0.06), (0.075, 0.12), (-0.075, 0.12)], (0, 0.055, 0), 0.076, 9, "white")
    m.wrap([(-0.075, 0.045), (0.066, 0.045), (0.063, 0.07), (-0.075, 0.07)], (0, 0.055, 0), 0.076, 9, "can_green", lift=0.003)
