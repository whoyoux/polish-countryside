"""Sam cień drzewa liściastego: pień i okrągła korona. Gra rysuje ją tylko w mapie cieni."""


def build(m):
    m.lathe([(0.15, 0), (0.13, 2.4), (1.0, 2.9), (1.1, 4.0), (0.7, 5.4), (0, 5.9)], (0, 0, 0), "green", sides=7, caps=False)
