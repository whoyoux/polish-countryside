"""Dmuchana kaczka do pływania w stawie, w którym nikt nie pływa."""

import math


def build(m):
    points = [(math.sin(i / 16 * math.tau) * 0.6, 0.16, math.cos(i / 16 * math.tau) * 0.58) for i in range(16)]
    m.tube(points, 0.155, "yellow_bright", sides=8, closed=True)
    m.ball((0.24, 0.42, 0.24), (0, 0.2, 0.72), "yellow_bright", sides=8, rings=6)
    m.ball((0.36, 0.34, 0.36), (0, 0.5, 0.76), "yellow_bright", sides=10, rings=7)
    m.ball((0.2, 0.08, 0.2), (0, 0.6, 0.98), "can_orange", sides=8, rings=4)
    for side in (1, -1):
        m.ball((0.06, 0.08, 0.05), (side * 0.11, 0.69, 0.9), "black", sides=6, rings=4)
    m.ball((0.2, 0.2, 0.2), (0, 0.24, -0.76), "yellow_bright", sides=7, rings=5, turn=(40, 0, 0))
