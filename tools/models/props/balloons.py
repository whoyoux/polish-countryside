"""Pęk balonów na sznurkach. Początek układu to supeł, za który ktoś je trzyma albo za który są przywiązane."""


def build(m):
    m.ball((0.06, 0.06, 0.06), (0, 0, 0), "white", sides=5, rings=4)
    for (x, y, z), color in (((-0.34, 1.25, 0.05), "red_bright"), ((0.3, 1.4, -0.08), "yellow_bright"), ((0.02, 1.78, 0.1), "blue_bright"), ((0.1, 1.12, 0.32), "lime")):
        m.tube([(0, 0.03, 0), (x * 0.35, y * 0.5, z * 0.35), (x, y, z)], 0.008, "white", sides=3)
        m.lathe([(0.03, -0.03), (0.012, 0.0), (0.1, 0.07), (0.19, 0.2), (0.215, 0.33), (0.18, 0.46), (0.1, 0.53), (0, 0.55)], (x, y, z), color, sides=10)
