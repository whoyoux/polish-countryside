"""Zielona tablica z nazwą miejscowości na dwóch słupkach. Napis kładzie gra, środek to (0, 1.95, 0.035).
Część Strike to czerwone przekreślenie na koniec wsi, gra zostawia je tylko przy wyjeździe."""


def build(m):
    for side in (-1, 1):
        m.rod((side * 0.95, 0, -0.05), (side * 0.95, 2.4, -0.05), 0.035, "metal", sides=6)
        m.box((0.22, 0.06, 0.22), (side * 0.95, 0, -0.05), "concrete", bevel=0, top=(0.7, 0.7))
    m.box((2.5, 0.8, 0.03), (0, 1.55, 0), "can_green", bevel=0.01)
    m.ring((2.44, 0.74), 0.035, 0.008, (0, 1.58, 0.019), "white")
    # Ziemia z pól i jedna wgnieciona kamieniem dziura.
    m.flat([(-1.2, 0.03), (-0.7, 0.03), (-0.85, 0.12), (-1.2, 0.2)], (0, 1.55, 0.022), "dirt")
    m.flat([(0.99, 0.62), (1.04, 0.58), (1.09, 0.63), (1.05, 0.69)], (0, 1.55, 0.024), "metal_dark")
    m.part = "Strike"
    m.prism([(-1.2, 0.04), (-1.1, 0.04), (1.2, 0.76), (1.1, 0.76)], 0.006, (0, 1.55, 0.034), "red_bright")
    m.part = "Body"
