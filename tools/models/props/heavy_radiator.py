"""Kaloryfer ze szkoły przyzakładowej, dwanaście żeberek. Ciepły był raz, na wizytację."""


def build(m):
    for i in range(12):
        x = -0.605 + i * 0.11
        m.box((0.085, 0.62, 0.2), (x, 0.1, 0), "beige", bevel=0.025)
    for y in (0.2, 0.6):
        m.rod((-0.7, y, 0), (0.7, y, 0), 0.045, "rust", sides=8)
    for x in (-0.5, 0.5):
        m.box((0.08, 0.12, 0.16), (x, 0, 0), "metal_dark", bevel=0)
