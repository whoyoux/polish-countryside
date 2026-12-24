"""Wróbel. Skrzydła to osobne części WingL i WingR, a macha nimi gra. Przód to +Z."""


def build(m):
    m.ball((0.13, 0.12, 0.19), (0, 0.035, 0), "hen_light", sides=7, rings=5, turn=(-14, 0, 0))
    m.ball((0.1, 0.07, 0.15), (0, 0.025, 0.02), "cream", sides=6, rings=4)
    m.ball((0.1, 0.095, 0.1), (0, 0.115, 0.085), "wood", sides=7, rings=5)
    m.ball((0.07, 0.04, 0.05), (0, 0.115, 0.115), "black", sides=5, rings=3)
    m.loft([(0, 0.016, 0.014, 0), (0.035, 0, 0, 0)], (0, 0.155, 0.13), "grey_dark", sides=4, turn=(95, 0, 0))
    for x in (0.036, -0.036):
        m.ball((0.014, 0.02, 0.02), (x, 0.16, 0.115), "black", sides=4, rings=3)
        m.rod((x * 0.8, 0.045, 0), (x * 0.8, 0, 0.01), 0.005, "wood_dark", sides=3, caps=False)
    m.box((0.05, 0.012, 0.11), (0, 0.09, -0.13), "wood_dark", bevel=0, turn=(12, 0, 0))
    for part, x in (("WingL", 1), ("WingR", -1)):
        m.part = part
        m.ball((0.14, 0.022, 0.12), (0.1 * x, 0.11, -0.01), "wood_dark", sides=6, rings=3)
        m.ball((0.09, 0.026, 0.05), (0.08 * x, 0.108, 0.03), "hen_light", sides=5, rings=3)
