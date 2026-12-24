"""Polne kamienie, które wyszły z ziemi na wiosnę."""


def build(m):
    m.ball((0.62, 0.42, 0.5), (0, -0.01, 0), "stone", sides=6, rings=4, wobble=0.14)
    m.ball((0.32, 0.22, 0.28), (0.4, -0.01, 0.16), "concrete", sides=5, rings=3, wobble=0.14)
