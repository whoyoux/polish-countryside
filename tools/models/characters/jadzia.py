"""Babcia Jadzia: chustka w kropki, rumieńce, kapcie z pomponem i chochla od rosołu zawsze pod ręką."""

import people

BUILD = "stout"


def build(m):
    people.body(m, top="pink", legs="wall_pink", shoes="red", build=BUILD, footwear="slippers")
    people.skirt(m, "plum", build=BUILD, flare=0.06)
    people.apron(m, "cream", build=BUILD, out=0.035, trim="pink")
    people.head(m, brows="hair_white", mood=-12, look="happy", ears=False, nose=(0.17, 0.15, 0.16))
    people.smile(m, "skin_red", width=0.24)
    people.headscarf(m, "scarf_green", dots="cream", hair_color="hair_white")
    _ladle(m)


def _ladle(m):
    """Chochla zatknięta za pasek fartucha."""
    m.bone("spine")
    points = [people.spot(people.on_torso(BUILD, out), height, 27)[0] for height, out in ((0.53, 0.095), (0.66, 0.085), (0.75, 0.085), (0.83, 0.095))]
    m.tube(points, 0.022, "metal_light", sides=5)
    x, y, z = points[-1]
    turn = (72, 24, 0)
    m.lathe([(0.04, 0), (0.08, 0.025), (0.095, 0.07)], (x, y + 0.07, z - 0.015), "metal_light", sides=9, turn=turn)
    m.cylinder(0.075, 0.012, (x + 0.026, y + 0.09, z + 0.045), "metal", sides=9, bevel=0, turn=turn)
