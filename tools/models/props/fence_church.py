"""Dwa metry niskiego murku z polnych kamieni, z betonową czapą."""


def build(m):
    m.box((2.0, 0.62, 0.36), (0, 0, 0), "stone", bevel=0)
    m.box((2.02, 0.12, 0.5), (0, 0.62, 0), "concrete", bevel=0, top=(1, 0.75))
    for side in (-1, 1):
        for row in range(2):
            for i in range(4):
                x = -0.75 + i * 0.5 + (0.12 if row else -0.1) * (1 if i % 2 else 0.4)
                m.ball((m.random.uniform(0.36, 0.48), m.random.uniform(0.24, 0.32), 0.16), (x, 0.02 + row * 0.3, side * 0.15),
                       ("wall_grey", "stone", "concrete", "wood_grey")[(i * 3 + row + side) % 4], sides=5, rings=3, wobble=0.1)
