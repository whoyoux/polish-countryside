"""Cztery metry żwirowego pobocza wzdłuż X. Równa krawędź przy asfalcie leży na z = 0, a poszarpana na około 0.65."""

import parts


def build(m):
    pick = m.random.uniform
    outer = [(-2, 0.62)] + [(-2 + i * 0.5, pick(0.48, 0.78)) for i in range(1, 8)] + [(2, 0.62)]
    # Asfalt też jest obgryziony.
    inner = [(-2, -0.06)] + [(-2 + i * 0.5, pick(-0.22, 0.02)) for i in range(1, 8)] + [(2, -0.06)]
    for i in range(8):
        parts.ground(m, [inner[i], inner[i + 1], outer[i + 1], outer[i]], 0.0, "wood_grey", tone=0.62)
    for _ in range(9):
        x, z, size = pick(-1.9, 1.9), pick(0.02, 0.6), pick(0.05, 0.1)
        m.ball((size * 1.3, size * 0.7, size), (x, -0.01, z), ("stone", "concrete", "wood_grey")[_ % 3], sides=4, rings=2, turn=(0, _ * 50, 0), wobble=0.15)
