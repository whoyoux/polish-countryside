"""Sześć metrów toru wzdłuż Z: tłuczeń, podkłady i zardzewiałe szyny. Gra układa go jeden za drugim. Rozstaw szyn jak w kolizji pociągu."""


def build(m):
    long = 6.0
    # Nasyp z niskim skosem, żeby nikt się nie potykał.
    m.box((3.4, 0.05, long), (0, 0, 0), "stone", bevel=0, top=(0.9, 1))
    for i in range(26):
        m.ball((0.24, 0.1, 0.2), (m.random.uniform(-1.6, 1.6), 0.02, m.random.uniform(-2.8, 2.8)), ("concrete", "stone", "wall_grey")[i % 3], sides=4, rings=2)
    for i in range(7):
        turn = m.random.uniform(-2.5, 2.5)
        m.box((2.4, 0.09, 0.3), (m.random.uniform(-0.04, 0.04), 0.02, -2.57 + i * 0.857), ("wood_dark", "bark", "wood_dark", "wood")[i % 4], bevel=0, turn=(0, turn, 0))
    for x in (-0.75, 0.75):
        m.box((0.16, 0.03, long), (x, 0.1, 0), "rust", bevel=0)
        m.box((0.05, 0.08, long), (x, 0.12, 0), "rust", bevel=0)
        m.box((0.085, 0.04, long), (x, 0.17, 0), "metal", bevel=0)
    for x, z in ((0.3, 1.7), (-1.35, -0.8)):
        for k in range(3):
            m.box((0.05, 0.28, 0.02), (x + k * 0.07 - 0.07, 0.03, z), "leaves_dark", bevel=0, turn=(0, k * 50, (k - 1) * 22), top=(0.2, 1))
