"""Jeden worek ze śmieciami i puszka, która z niego uciekła."""

import junk


def build(m):
    junk.bag(m, (0.74, 0.62, 0.68), (0, 0, 0), "grey_dark", sides=9, rings=5)
    m.cylinder(0.045, 0.15, (0.42, 0.045, 0.22), "can_red", sides=7, bevel=0, turn=(90, 40, 0))
