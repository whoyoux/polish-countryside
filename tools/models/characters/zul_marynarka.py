"""Gracz 4, marynarka: garnitur o trzy numery za duży, kapelusz, podkoszulek, krawat i mlecz w butonierce."""

import people

BUILD = "slim"


def build(m):
    people.body(m, top="white", legs="denim", shoes="wood_dark", build=BUILD, sleeves="suit")
    people.tie(m, "purple", build=BUILD, bottom=0.62)
    people.jacket(m, "suit", build=BUILD, lapels="beige", gap=13, open_to=0.72, out=0.08, bottom=0.5)
    _tails(m)
    _sleeves(m)
    people.head(m, brows="hair_grey", mood=-12, look="sleepy", nose=(0.23, 0.2, 0.22), nose_color="skin_red")
    people.hair(m, "hair_grey", bottom=1.24, hat=True)
    people.big_mustache(m, "hair_grey")
    # Osobna część, bo gra zdejmuje ją, gdy gracz ma na głowie coś innego (Wardrobe).
    m.part = "Hat"
    people.fedora(m, "wood", "wine")
    m.part = "Body"
    _dandelion(m)


def _tails(m):
    """Dół marynarki sięga kolan i rozchodzi się na boki."""
    m.chain("y", people.HEM)
    _, wide, deep, shift = people.torso(BUILD, 0.42, 0.08)
    m.shell([(0.24, wide + 0.05, deep + 0.06, shift), (0.28, wide + 0.05, deep + 0.06, shift), (0.42, wide + 0.01, deep + 0.01, shift), people.torso(BUILD, 0.5, 0.08)],
            (0, 0, 0), "suit", arc=[(24, 336), (22, 338), (16, 344), (13, 347)], sides=22, square=people.SQUARE)
    m.chain("y", people.HEM + people.SPINE[1:])
    for side in (1, -1):
        m.shell([people.torso(BUILD, y, 0.1) for y in (0.5, 0.56)], (0, 0, 0), "beige", arc=(38, 78) if side > 0 else (-78, -38), sides=4, depth=0.04, square=people.SQUARE)


def _sleeves(m):
    """Rękawy zjadają pół dłoni."""
    for side, name in ((1, "l"), (-1, "r")):
        out = (0, 0, -90 * side)
        m.chain("x", [(0.36, f"upperarm.{name}"), (0.52, f"lowerarm.{name}")] if side > 0 else [(-0.52, f"lowerarm.{name}"), (-0.36, f"upperarm.{name}")])
        m.lathe([(0.12, 0.2), (0.165, 0.24), (0.165, 0.4), (0.16, 0.5), (0.185, 0.72), (0.185, 0.76), (0.15, 0.765)], (0, 1.107, 0), "suit", sides=10, turn=out)
        m.ball((0.17, 0.15, 0.05), (side * 0.46, 1.04, -0.165), "wood", sides=8, rings=4, square=0.4)


def _dandelion(m):
    m.chain("y", people.SPINE)
    x, y, z = people.spot(people.on_torso(BUILD, 0.11), 1.0, 40)[0]
    m.tube([(x, y - 0.12, z), (x, y, z + 0.01)], 0.014, "green", sides=4)
    m.ball((0.13, 0.13, 0.09), (x, y - 0.03, z), "yellow_bright", sides=8, rings=4, turn=(10, 35, 0))
