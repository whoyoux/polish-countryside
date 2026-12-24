"""Trzy szczapy porąbanego drewna, ułożone ciasno wzdłuż Z."""


def build(m):
    for i, (outline, color) in enumerate((([(-0.13, 0), (0.03, 0), (-0.05, 0.12)], "wood_light"),
                                          ([(-0.03, 0.12), (0.045, 0.005), (0.13, 0.12)], "straw"),
                                          ([(-0.1, 0.125), (0.1, 0.125), (0.02, 0.22)], "wood_light"))):
        m.prism(outline, 0.45 - i * 0.02, (0, 0, (i - 1) * 0.015), color)
        # Kora na jednym boku każdej szczapy.
        (ax, ay), (bx, by) = (outline[0], outline[2]) if i != 1 else (outline[2], outline[1])
        m.prism([(ax, ay), (bx, by), (bx + (-0.02 if i != 1 else 0.02), by - 0.005), (ax + (-0.02 if i != 1 else 0.02), ay + 0.005)], 0.45 - i * 0.02, (0, 0, (i - 1) * 0.015), "bark")
