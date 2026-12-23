"""Skrzynka pełna pustych butelek. Dwóch brakuje, ale pani Magda i tak je policzy."""

import parts


def build(m):
    parts.crate(m, (0, 0, 0), "red_bright", bottles=4, missing=((2, 2), (3, 0)))
