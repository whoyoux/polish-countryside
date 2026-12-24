"""Drewutnia: trzy ścianki, dach z blachy i opał na dwie zimy albo jeden kominek u sołtysa. Przodem do +Z."""


def build(m):
    for x in (-1.3, 1.3):
        m.box((0.1, 1.95, 0.1), (x, 0, 0.55), "wood_dark", bevel=0)
        m.box((0.1, 1.7, 0.1), (x, 0, -0.55), "wood_dark", bevel=0)
        for i in range(3):
            m.box((0.05, 0.44, 1.1), (x, 0.12 + i * 0.5, 0), "wood" if i % 2 else "wood_grey", bevel=0)
    for i in range(3):
        m.box((2.6, 0.48, 0.05), (0, 0.08 + i * 0.52, -0.6), "wood_grey" if i % 2 else "wood", bevel=0)
    m.box((3.0, 0.05, 1.6), (0, 1.82, 0), "rust", bevel=0, turn=(-10, 0, 0))
    for x in (-1.0, -0.33, 0.33, 1.0):
        m.box((0.05, 0.04, 1.58), (x, 1.86, 0), "metal", bevel=0, turn=(-10, 0, 0))
    # Polana w stosie. Rząd na górze jest krótszy, bo ktoś już brał.
    for row in range(5):
        count = 9 if row < 3 else (7 if row == 3 else 4)
        for i in range(count):
            x = -1.12 + i * 0.27 + (row % 2) * 0.09
            m.lathe([(0.125, 0), (0.125, 0.75)], (x, 0.13 + row * 0.225, -0.42), "bark" if (i + row) % 3 else "birch", sides=6, turn=(90, 0, 0), caps=False)
            m.tile((0.15, 0.15), (x, 0.13 + row * 0.225, 0.335), "wood_light", turn=(90, 0, 45))
