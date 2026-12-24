"""Wspólne części działek: grządki w ramie z desek."""


def bed(m, width=1.5, length=5.0):
    """Ziemia w ramie z desek, z których jedna jest z innej szafy. Wierzch ziemi jest na wysokości 0,13."""
    m.box((width - 0.06, 0.13, length - 0.06), (0, 0, 0), "fur", bevel=0, top=(0.92, 0.97))
    for side in (-1, 1):
        m.box((0.07, 0.17, length), (side * width / 2, 0, 0), "wood_grey" if side < 0 else "wood", bevel=0)
        m.box((width, 0.19, 0.07), (0, 0, side * length / 2), "wood_light" if side < 0 else "white", bevel=0, turn=(0, 0, side))
