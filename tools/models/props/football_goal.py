"""Bramka na boisku LZS: słupki malowane co roku na mecz z sąsiadami i siatka po firankach. Środek linii bramkowej w (0, 0, 0),
boisko jest po stronie -X, a siatka wisi w +X. Słupki w Z = ±2.2, wysokość 2.1."""


def build(m):
    for z in (-2.2, 2.2):
        m.box((0.12, 2.1, 0.12), (0, 0, z), "white", bevel=0.01)
        m.box((0.125, 0.3, 0.125), (0, 0, z), "rust", bevel=0)
        m.rod((0, 2.12, z), (0.7, 2.05, z), 0.03, "metal_light", sides=4)
        m.rod((0.7, 2.05, z), (1.35, 0, z), 0.03, "metal_light", sides=4)
    m.box((0.12, 0.12, 4.52), (0, 2.1, 0), "white", bevel=0.01)
    m.rod((1.35, 0.03, -2.2), (1.35, 0.03, 2.2), 0.03, "metal_light", sides=4)

    def back(t):
        """Punkt siatki: t od 0 (poprzeczka) do 1 (ziemia z tyłu)."""
        return (0.7 * t / 0.3, 2.12 - 0.07 * t / 0.3) if t < 0.3 else (0.7 + 0.65 * (t - 0.3) / 0.7, 2.05 * (1 - (t - 0.3) / 0.7))

    for i in range(12):
        z = -2.0 + i * 0.3636
        # Tu ktoś kiedyś trafił.
        stops = (0, 0.3, 0.42) if i in (7, 8) else (0, 0.3, 0.65, 1)
        points = [back(t) for t in stops]
        m.tube([(x + (0.08 if 0 < k < len(points) - 1 else 0), max(y - (0.05 if k else 0), 0.02), z) for k, (x, y) in enumerate(points)], 0.012, "white", sides=3)
    for t in (0.18, 0.42, 0.56, 0.7, 0.85):
        x, y = back(t)
        for low, high in ((-2.2, 0.4), (1.0, 2.2)) if t in (0.56, 0.7) else ((-2.2, 2.2),):
            m.tube([(x, y, low), (x + 0.07, y - 0.05, (low + high) / 2), (x, y, high)], 0.012, "white", sides=3)
    for side in (-1, 1):
        for t in (0.42, 0.7):
            x, y = back(t)
            m.rod((0, y, side * 2.2), (x, y, side * 2.2), 0.01, "white", sides=3, caps=False)
