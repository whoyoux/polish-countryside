"""Skrzynka na listy na paliku. Gra pisze na niej numer domu: środek tabliczki to (0, 1.13, 0.125)."""


def build(m):
    m.box((0.09, 1.0, 0.09), (0, 0, -0.02), "wood_grey", bevel=0)
    m.box((0.32, 0.3, 0.2), (0, 0.98, 0), "can_green", bevel=0.015)
    m.box((0.36, 0.09, 0.26), (0, 1.27, 0), "can_green_dark", bevel=0, top=(1, 0.2))
    m.box((0.2, 0.02, 0.01), (0, 1.235, 0.1), "black", bevel=0)
    m.box((0.2, 0.16, 0.02), (0, 1.05, 0.105), "blue", bevel=0)
    # List, którego nikt nie chce otworzyć.
    m.box((0.14, 0.1, 0.008), (0.02, 1.2, 0.115), "white", bevel=0, turn=(0, 0, 9))
