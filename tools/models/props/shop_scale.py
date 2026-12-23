"""Waga uchylna z wachlarzem, taka jak w każdym sklepie. Wskazówka nie wraca do zera."""

import math


def fan(radius, start=38, end=142, steps=8):
    return [(math.cos(math.radians(a)) * radius, math.sin(math.radians(a)) * radius)
            for a in (start + (end - start) * i / steps for i in range(steps + 1))]


def build(m):
    m.box((0.56, 0.1, 0.3), (0, 0.03, 0), "red_bright", bevel=0.03)
    for x in (-0.22, 0.22):
        for z in (-0.1, 0.1):
            m.cylinder(0.025, 0.03, (x, 0, z), "black", sides=6, bevel=0)
    # Szalka z lewej, odważnik z prawej.
    m.cylinder(0.03, 0.07, (-0.14, 0.12, 0), "metal_dark", sides=8, bevel=0)
    m.lathe([(0.12, 0), (0.17, 0.03), (0.175, 0.045), (0.16, 0.045), (0.11, 0.012), (0, 0.012)], (-0.14, 0.18, 0), "metal_light", sides=10)
    # Wachlarz: czerwona obudowa i biała tarcza z obu stron.
    pivot = (0.13, 0.1, 0)
    m.prism([(0.05, 0), *fan(0.5), (-0.05, 0)], 0.09, pivot, "red_bright", bevel=0.012)
    for side in (-1, 1):
        face = [*fan(0.455, 45, 135), *reversed(fan(0.27, 45, 135))]
        m.prism(face, 0.01, (pivot[0], pivot[1], side * 0.047), "white")
        for i in range(7):
            angle = math.radians(51 + i * 13)
            low = 0.38 if i % 3 == 0 else 0.41
            m.rod((pivot[0] + math.cos(angle) * low, pivot[1] + math.sin(angle) * low, side * 0.053),
                  (pivot[0] + math.cos(angle) * 0.44, pivot[1] + math.sin(angle) * 0.44, side * 0.053), 0.005, "black", sides=3, caps=False)
        lean = math.radians(74)
        m.rod((pivot[0], pivot[1] + 0.08, side * 0.058), (pivot[0] + math.cos(lean) * 0.42, pivot[1] + math.sin(lean) * 0.42, side * 0.058),
              0.01, "black", sides=4, top=0.004, caps=False)
        m.cylinder(0.035, 0.02, (pivot[0], pivot[1] + 0.09, side * 0.045), "gold", sides=8, bevel=0, turn=(side * 90, 0, 0))
    # Odważniki, od największego.
    for x, size in ((0.32, 0.042), (0.41, 0.03)):
        m.cylinder(size, size * 1.6, (x, 0, 0.12), "gold", sides=8, bevel=0.006)
        m.cylinder(size * 0.5, size * 0.7, (x, size * 1.6, 0.12), "gold", sides=6, bevel=0)
