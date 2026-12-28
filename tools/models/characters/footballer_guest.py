"""Obrońca gości: wielki, łysiejący, w niebieskiej koszulce z czwórką i z opaską na włosach, których prawie nie ma."""

import people

FOUR = [(-0.075, 0.09, 0.055, 0.16, 0), (0.0, -0.01, 0.22, 0.055, 0), (0.055, 0.0, 0.055, 0.32, 0)]


def build(m):
    people.body(m, top="can_blue", legs="skin", shoes="white", build="broad")
    people.football_kit(m, shorts="black", socks="can_blue", trim="white", number=FOUR, build="broad")
    people.head(m, brows="hair_sandy", mood=14, nose=(0.21, 0.16, 0.19), nose_color="skin_red")
    people.comb_over(m, "hair_sandy")
    people.beard(m, "hair_sandy")
    m.bone("head")
    m.loft([people.skull(y, out) for y, out in ((1.79, 0.0), (1.8, 0.03), (1.87, 0.035), (1.88, 0.0))], (0, 0, 0), "white", sides=16, square=people.HEAD_SQUARE)
