"""Flaszka na wieczór: czerwona nakrętka i gwiazda, żeby każdy wiedział, że to poważna sprawa."""

import math

import goods


def build(m):
    goods.bottle(m, 0.062, 0.21, 0.385, 0.024, "glass_clear", "red_bright", 0.055)
    goods.label(m, 0.062, 9, 0.04, 0.14, 0.15, "white")
    goods.label(m, 0.062, 9, 0.16, 0.14, 0.03, "red_bright", lift=0.003)
    star = [(math.sin(i / 10 * math.tau) * (0.034 if i % 2 == 0 else 0.015), math.cos(i / 10 * math.tau) * (0.034 if i % 2 == 0 else 0.015))
            for i in range(10)][::-1]
    m.wrap(star, (0, 0.108, 0), 0.062, 9, "red_bright", lift=0.003)
    goods.label(m, 0.062, 9, 0.054, 0.09, 0.008, "black", lift=0.003)
