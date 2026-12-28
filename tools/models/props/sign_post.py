"""Tabliczka na jednym słupku. Pole na napis ma 1,2 na 0,46 metra, środek jest w (0, 1.55, 0.03), a słupek stoi za nią."""


def build(m):
    m.box((0.09, 1.9, 0.07), (0, 0, -0.05), "wood", bevel=0.012)
    m.box((1.3, 0.54, 0.035), (0, 1.28, 0), "wood_light", bevel=0.012)
    m.box((1.22, 0.46, 0.02), (0, 1.32, 0.012), "white", bevel=0)
    for x in (-0.56, 0.56):
        m.cylinder(0.02, 0.012, (x, 1.72, 0.022), "rust", sides=5, bevel=0, turn=(90, 0, 0))
    m.ball((0.34, 0.12, 0.3), (0.02, -0.02, -0.03), "dirt", sides=7, rings=4, wobble=0.1)
