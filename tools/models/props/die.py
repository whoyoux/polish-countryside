"""Kość do gry, większa niż w życiu, żeby oczka było widać znad stołu.

Jedynka jest u góry (+Y), dwójka z przodu (+Z), trójka z prawej (+X), a na przeciwnych ściankach dopełnienie do 7.
"""

SIZE = 0.09
FAR = SIZE * 0.27
CORNERS = [(-1, -1), (1, 1)]
OTHER = [(-1, 1), (1, -1)]
MIDDLE = [(0, 0)]
SIDES = [(-1, 0), (1, 0)]
PIPS = {1: MIDDLE, 2: CORNERS, 3: CORNERS + MIDDLE, 4: CORNERS + OTHER, 5: CORNERS + OTHER + MIDDLE, 6: CORNERS + OTHER + SIDES}
# Oczka -> obrót, który przenosi górną ściankę na właściwe miejsce.
TURNS = {1: (0, 0, 0), 6: (180, 0, 0), 2: (90, 0, 0), 5: (-90, 0, 0), 3: (0, 0, -90), 4: (0, 0, 90)}


def build(m):
    m.box((SIZE, SIZE, SIZE), (0, 0, 0), "white", bevel=SIZE * 0.12)
    for value, turn in TURNS.items():
        with m.at((0, SIZE / 2, 0), turn):
            for x, z in PIPS[value]:
                big = value == 1
                m.cylinder(SIZE * (0.15 if big else 0.095), 0.0025, (x * FAR, SIZE / 2 - 0.001, z * FAR),
                    "red" if big else "black", sides=8, bevel=0)
