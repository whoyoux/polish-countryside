"""Łaty i pęknięcia na asfalcie, 6 metrów wzdłuż X i 5 w poprzek. Każda gmina łata inaczej, ta akurat smołą."""

import parts


def build(m):
    pick = m.random.uniform
    for x, z, w, d, color, tone in ((-1.8, -1.2, 0.8, 0.55, "black", 0.55), (1.2, 1.3, 1.1, 0.45, "metal_dark", 0.35), (2.1, -0.6, 0.45, 0.6, "asphalt", 0.85)):
        parts.ground(m, [(x - w, z - d * 0.9), (x + w * 0.9, z - d), (x + w, z + d * 0.8), (x + w * 0.2, z + d), (x - w * 0.95, z + d * 0.9)], 0.0, color, tone)
    # Dziura z kałużą.
    ring = [(0.62, 0.0), (0.42, 0.3), (0.05, 0.4), (-0.36, 0.32), (-0.55, 0.02), (-0.3, -0.3), (0.14, -0.36), (0.5, -0.22)]
    parts.ground(m, [(-0.6 + x, 1.1 + z) for x, z in ring], 0.0, "dirt", 0.3)
    parts.ground(m, [(-0.58 + x * 0.66, 1.1 + z * 0.66) for x, z in ring], 0.004, "blue_light", 0.5)
    # Pęknięcia zalane smołą.
    for start, turn in (((-2.9, 0.4), 1), ((0.4, -2.2), -1)):
        x, z = start
        for _ in range(5):
            nx, nz = x + pick(0.3, 0.6), z + pick(-0.35, 0.35)
            parts.ground(m, [(x, z - 0.025), (nx, nz - 0.025), (nx, nz + 0.025), (x, z + 0.025)], 0.002, "black", 0.5)
            x, z = nx, nz
