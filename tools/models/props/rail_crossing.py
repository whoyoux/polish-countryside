"""Przejazd: płyty między szynami na szerokość drogi (6 m wzdłuż Z)."""


def build(m):
    for x, wide in ((-1.27, 0.86), (0, 1.3), (1.27, 0.86)):
        for i in range(3):
            m.box((wide, 0.17, 1.94), (x, 0, -2.0 + i * 2.0), "asphalt" if (i + int(x)) % 2 else "concrete", bevel=0.015)
    for x in (-0.75, 0.75):
        m.box((0.1, 0.18, 6.0), (x, 0, 0), "metal", bevel=0)
