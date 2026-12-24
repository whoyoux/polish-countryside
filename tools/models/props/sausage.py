"""Pęto kiełbasy na sznurku. Stoi na własnym łuku, a sznurek kończy się w (0, 0.42, 0), więc można je powiesić na haku."""

import math


def build(m):
    points, radii = [], []
    for i in range(9):
        angle = math.radians(-205 + i * 230 / 8)
        points.append((math.cos(angle) * 0.13, 0.172 + math.sin(angle) * 0.13, 0))
        radii.append(0.018 if i in (0, 8) else 0.036 if i in (1, 7) else 0.042)
    m.tube(points, radii, "sausage", sides=7)
    # Błysk tłuszczu po zewnętrznej stronie.
    for end in (points[0], points[-1]):
        m.rod(end, (end[0] * 0.55, end[1] + 0.05, 0), 0.012, "roof_red", sides=5, top=0.018)
        m.rod((end[0] * 0.6, end[1] + 0.04, 0), (0, 0.42, 0), 0.006, "straw", sides=3, caps=False)
