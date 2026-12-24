"""Dwa metry płotu z siatki na rurkach. Siatka jest rzadsza niż w życiu, żeby nie migotała z daleka."""


def build(m):
    for x in (-1, 1):
        m.cylinder(0.045, 1.1, (x, 0, 0), "can_green_dark", sides=6, bevel=0)
        m.cylinder(0.055, 0.04, (x, 1.09, 0), "grey_dark", sides=6, bevel=0)
    m.box((2.0, 0.14, 0.09), (0, 0, 0), "concrete", bevel=0)
    for y in (0.2, 0.98):
        m.rod((-1, y, 0), (1, y, 0), 0.014, "metal_light", sides=3, caps=False)
    # Skośne druty przycięte do prostokąta.
    low, high, step = 0.2, 0.98, 0.2
    tall = high - low
    for i in range(-3, 10):
        for side in (-1, 1):
            start, end = -1 + i * step, -1 + i * step + tall
            y0, y1 = low, high
            if start < -1:
                y0, start = low + (-1 - start), -1
            if end > 1:
                y1, end = high - (end - 1), 1
            if end - start > 0.05:
                m.rod((side * start, y0, 0), (side * end, y1, 0), 0.009, "metal_light", sides=3, caps=False)
