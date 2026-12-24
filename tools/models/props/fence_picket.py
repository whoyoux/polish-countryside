"""Niski płotek przy ścieżce, półtora metra. Co druga sztacheta biała, bo farba się skończyła."""


def build(m):
    for y in (0.1, 0.3):
        m.box((1.5, 0.05, 0.03), (0, y, -0.02), "white", bevel=0)
    for i in range(7):
        x = -0.645 + i * 0.215
        high = (0.44, 0.47, 0.43, 0.46, 0.4, 0.46, 0.44)[i]
        m.prism([(-0.065, 0), (0.065, 0), (0.065, high - 0.08), (0, high), (-0.065, high - 0.08)], 0.035, (x, 0, 0.012),
                "white" if i % 2 == 0 else "wood_light", turn=(0, 0, 8 if i == 4 else 0))
