"""Staw: poszarpany piaszczysty brzeg i dwie głębokości wody. Promień wody to około 12 metrów, a brzegu 13.
Woda jest w częściach Water, żeby gra mogła dać jej połysk."""

from math import cos, pi, sin

import parts

SIDES = 26


def ring(m, radius, wobble, shift=0.0):
    points = []
    for i in range(SIDES):
        angle = i / SIDES * 2 * pi
        far = radius + sin(angle * 3 + shift) * wobble + m.random.uniform(-0.4, 0.4) * wobble
        points.append((cos(angle) * far, sin(angle) * far))
    return points


def band(m, outer, inner, y, color, tone):
    for i in range(SIDES):
        j = (i + 1) % SIDES
        parts.ground(m, [outer[i], outer[j], inner[j], inner[i]], y, color, tone)


def build(m):
    shore = ring(m, 13.1, 0.45)
    edge = ring(m, 11.9, 0.35, 0.5)
    deep = ring(m, 9.6, 0.9, 1.2)
    band(m, shore, ring(m, 11.2, 0.0), 0.0, "dirt", 0.72)
    m.part = "Water"
    band(m, edge, ring(m, 7.4, 0.0), 0.02, "teal", 0.75)
    parts.ground(m, deep, 0.03, "denim", 0.42)
