"""Krzyż św. Andrzeja przy przejeździe. Rogatek nie ma, bo ktoś oddał je na złom. Przód to +Z, słupek jak w kolizji."""


def build(m):
    for i in range(5):
        m.box((0.11, 0.53, 0.11), (0, i * 0.53, 0), "white" if i % 2 else "red_bright", bevel=0)
    for side in (-1, 1):
        for part, (long, color, z) in enumerate(((1.36, "red_bright", 0.07), (1.2, "white", 0.085))):
            m.box((long, 0.2 if part == 0 else 0.1, 0.025), (0, 2.4 - (0.1 if part == 0 else 0.05), z + side * 0.004), color, bevel=0, turn=(0, 0, side * 33))
    # Dzwonek, który brzęczy tylko na wietrze.
    m.lathe([(0.03, 0), (0.09, 0.04), (0.07, 0.14), (0.02, 0.18)], (0, 2.64, 0), "metal_dark", sides=7)
    m.cylinder(0.24, 0.12, (0, 0, 0), "concrete", sides=8, bevel=0)
