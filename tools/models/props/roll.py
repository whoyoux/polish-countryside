"""Bułka z trzema nacięciami."""


def build(m):
    m.ball((0.3, 0.16, 0.19), (0, 0, 0), "bread", sides=9, rings=5, square=0.12)
    m.ball((0.306, 0.09, 0.196), (0, -0.0, 0), "crust", sides=9, rings=4, square=0.12)
    for x, lean in ((-0.075, 14), (0, 14), (0.075, 14)):
        m.ball((0.032, 0.05, 0.13), (x, 0.118 - abs(x) * 0.16, 0), "plaster", sides=6, rings=3, turn=(0, lean, -x * 130))
