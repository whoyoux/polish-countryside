"""Chorągiewka na rogu boiska, z kija od szczotki i dresu."""


def build(m):
    m.rod((0, 0, 0), (0.05, 1.45, 0), 0.02, "wood_light", sides=5)
    m.prism([(0, 0), (0.42, 0.13), (0, 0.32)], 0.02, (0.05, 1.12, 0), "shell_pink")
