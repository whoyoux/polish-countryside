"""Dwie bańki po mleku związane drutem. Dzwonią przy każdym kroku."""


def build(m):
    for x, turn in ((-0.24, 0), (0.24, 25)):
        with m.at((x, 0, 0), (0, turn, 0)):
            m.lathe([(0.2, 0), (0.22, 0.03), (0.22, 0.48), (0.19, 0.55), (0.12, 0.62), (0.12, 0.7), (0.15, 0.72), (0.15, 0.78), (0.0, 0.8)], (0, 0, 0), "metal", sides=14)
            for side in (1, -1):
                m.tube([(side * 0.2, 0.52, 0), (side * 0.29, 0.56, 0), (side * 0.29, 0.66, 0), (side * 0.13, 0.67, 0)], 0.018, "metal_dark", sides=5)
    for y in (0.2, 0.42):
        m.tube([(-0.24, y, 0.235), (0.24, y, 0.235), (0.475, y, 0), (0.24, y, -0.235), (-0.24, y, -0.235), (-0.475, y, 0)], 0.012, "rust", sides=4, closed=True)
