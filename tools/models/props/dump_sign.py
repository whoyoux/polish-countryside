"""Tablica przed wysypiskiem. Napis dokłada gra na środku tablicy, na wysokości 1,6 metra."""


def build(m):
    m.box((0.12, 2.1, 0.12), (0, 0, -0.08), "wood_dark", bevel=0)
    m.box((1.86, 0.92, 0.04), (0, 1.14, -0.02), "metal", bevel=0, turn=(0, 0, -3))
    m.box((1.74, 0.8, 0.03), (0, 1.2, 0.0), "white", bevel=0, turn=(0, 0, -3))
    for x, y in ((-0.78, 1.93), (0.78, 1.85), (-0.8, 1.3), (0.76, 1.22)):
        m.cylinder(0.025, 0.02, (x, y, 0.01), "rust", sides=5, bevel=0, turn=(90, 0, 0))
    # Rdza w rogu, dziury po śrucie i worek podrzucony dokładnie pod zakazem.
    m.flat([(0, 0), (0.3, 0.0), (0.16, 0.12), (0.0, 0.26)], (-0.845, 1.255, 0.017), "rust")
    for x, y in ((0.78, 1.6), (0.73, 1.52), (0.81, 1.48)):
        m.cylinder(0.022, 0.006, (x, y, 0.014), "black", sides=5, bevel=0, turn=(90, 0, 0))
    m.ball((0.6, 0.5, 0.56), (0.42, 0, 0.12), "black", sides=8, rings=5, wobble=0.05, square=0.25)
    m.cylinder(0.03, 0.09, (0.43, 0.47, 0.12), "black", top=0.07, sides=5, bevel=0)
    m.box((0.5, 0.4, 0.36), (-0.45, 0, 0.1), "wood_light", bevel=0, turn=(0, 14, 0))
    m.box((0.08, 0.402, 0.37), (-0.45, 0, 0.1), "cream", bevel=0, turn=(0, 14, 0))
