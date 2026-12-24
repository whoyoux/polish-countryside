"""Słoik ogórków w kratkowanej czapeczce."""

import math


def build(m):
    m.lathe([(0.105, 0), (0.125, 0.02), (0.125, 0.2), (0.095, 0.235), (0.095, 0.26)], (0, 0, 0), "leaves", sides=10)
    for i in range(5):
        angle = i / 5 * math.tau + 0.3
        m.ball((0.085, 0.18, 0.06), (math.sin(angle) * 0.108, 0.025, math.cos(angle) * 0.108), "can_green_dark" if i % 2 else "green", sides=5, rings=3, turn=(0, math.degrees(angle), 0))
    m.lathe([(0.15, 0), (0.115, 0.045), (0.105, 0.065), (0, 0.075)], (0, 0.235, 0), "can_red", sides=8)
    m.tube([(math.sin(i / 8 * math.tau) * 0.12, 0.278, math.cos(i / 8 * math.tau) * 0.12) for i in range(8)], 0.012, "white", sides=3, closed=True)
