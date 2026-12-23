"""Regał za plecami pani Magdy: na dole szafki, wyżej trzy półki. Ich wierzch jest na 1.15, 1.85 i 2.55."""


def build(m):
    m.box((5.0, 2.95, 0.05), (0, 0, -0.17), "mint", bevel=0)
    for x in (-2.52, 0, 2.52):
        m.box((0.07, 2.98, 0.4 if x else 0.3), (x, 0, 0 if x else -0.04), "wood", bevel=0.012)
    m.box((5.0, 0.98, 0.36), (0, 0.08, 0), "wood_dark", bevel=0)
    for i in range(6):
        x = -2.08 + i * 0.832
        # Jedne drzwiczki opadły na zawiasie.
        with m.at((x, 0.12, 0.19), (0, 0, -3.5 if i == 4 else 0)):
            m.box((0.79, 0.88, 0.04), (0, 0, 0), "wood_light", bevel=0.012)
            m.box((0.12, 0.03, 0.03), (0.24, 0.74, 0.03), "metal_dark", bevel=0)
    for level in range(3):
        y = 1.1 + level * 0.7
        m.box((5.0, 0.05, 0.4), (0, y, 0), "wood_light", bevel=0.01)
        # Listwa na ceny pod krawędzią półki.
        m.box((5.0, 0.05, 0.015), (0, y - 0.045, 0.19), "white", bevel=0)
    m.box((5.2, 0.07, 0.46), (0, 2.95, 0.0), "wood", bevel=0.018)
