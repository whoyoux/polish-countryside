"""Sam cień sosny: pień i spłaszczona korona. Gra rysuje ją tylko w mapie cieni."""


def build(m):
    m.lathe([(0.17, 0), (0.12, 4.3), (1.25, 4.6), (1.0, 5.6), (0, 6.0)], (0, 0, 0), "green", sides=7, caps=False)
