"""Sam cień świerka: uproszczona bryła schowana w środku modelu. Gra rysuje ją tylko w mapie cieni."""


def build(m):
    m.lathe([(0.16, 0), (0.14, 2.0), (1.3, 2.05), (0.75, 4.2), (0, 6.8)], (0, 0, 0), "green", sides=6, caps=False)
