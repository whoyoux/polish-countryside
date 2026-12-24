"""Dwa druty na 20 metrów, od słupa do słupa wzdłuż X. Zwisają łukiem, najniżej w środku na y = 0, a końce są na 0.75."""

SPAN, SAG, STEPS = 20.0, 0.75, 8


def build(m):
    for side in (-1, 1):
        points = []
        for i in range(STEPS + 1):
            along = i / STEPS * 2 - 1
            points.append((along * SPAN / 2, SAG * along * along + 0.012, side * 0.8))
        m.tube(points, 0.016, "black", sides=3)
