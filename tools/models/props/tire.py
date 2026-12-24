"""Łysa opona. W stosach rysuje je gra, przez B.many_models."""

import junk


def build(m):
    junk.tire(m, sides=12)
    m.lathe([(0.375, 0.222), (0.36, 0.224)], (0, 0, 0), "metal_light", sides=12, caps=False)
