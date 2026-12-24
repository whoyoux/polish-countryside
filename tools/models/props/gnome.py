"""Krasnal ogrodowy. Widział wszystko i nic nie powie, chyba że za piwo. Przodem do +Z."""


def build(m):
    m.lathe([(0.13, 0), (0.14, 0.03), (0.11, 0.04)], (0, 0, 0), "grass", sides=9)
    for side in (-1, 1):
        m.box((0.07, 0.05, 0.12), (side * 0.045, 0.03, 0.03), "black", bevel=0.01)
        m.rod((side * 0.1, 0.25, 0), (side * 0.13, 0.15, 0.08), 0.03, "blue_bright", sides=6)
        m.ball((0.05, 0.05, 0.05), (side * 0.13, 0.115, 0.09), "skin", sides=6, rings=4)
    m.loft([(0, 0.09, 0.08, 0), (0.1, 0.11, 0.1, 0.01), (0.22, 0.07, 0.07, 0)], (0, 0.07, 0), "blue_bright", sides=9)
    m.lathe([(0.112, 0), (0.112, 0.025)], (0, 0.14, 0.005), "wood_dark", sides=9, caps=False)
    m.box((0.04, 0.035, 0.02), (0, 0.137, 0.115), "gold", bevel=0)
    m.ball((0.15, 0.14, 0.14), (0, 0.27, 0), "skin", sides=8, rings=5)
    m.loft([(0, 0.015, 0.01, 0.08), (0.08, 0.06, 0.03, 0.055), (0.14, 0.07, 0.04, 0.035)], (0, 0.18, 0), "white", sides=7)
    m.ball((0.045, 0.04, 0.045), (0, 0.32, 0.075), "skin_red", sides=6, rings=4)
    for side in (-1, 1):
        m.ball((0.016, 0.02, 0.01), (side * 0.032, 0.355, 0.062), "black", sides=5, rings=3)
    m.lathe([(0.088, 0), (0.07, 0.07), (0.035, 0.17), (0, 0.25)], (0, 0.365, -0.005), "red_bright", sides=9, turn=(-7, 0, 4))
