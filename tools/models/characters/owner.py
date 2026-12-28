"""Właściciel posesji: wybiegł od telewizora w podkoszulku, spodniach na szelkach i kapciach, ze zwiniętą gazetą na złodzieja."""

import people

BUILD = "stout"


def build(m):
    people.body(m, top="white", legs="denim", shoes="wine", build=BUILD, sleeves="skin", footwear="slippers")
    m.chain("y", people.HEM + people.SPINE[1:])
    m.loft([people.torso(BUILD, y, out) for y, out in ((0.35, 0.0), (0.355, 0.02), (0.6, 0.022), (0.68, 0.02), (0.69, 0.0))], (0, 0, 0), "denim", sides=14, square=people.SQUARE)
    people.dungarees(m, "denim", build=BUILD)
    # Plama po obiedzie.
    people.stud(m, people.on_torso(BUILD, 0.006), 1.1, 14, (0.1, 0.08, 0.02), "orange", sides=7)
    people.head(m, brows="hair_brown", mood=16, nose=(0.2, 0.17, 0.2), nose_color="skin_red")
    people.comb_over(m, "hair_brown")
    people.big_mustache(m, "hair_brown")
    _newspaper(m)


def _newspaper(m):
    """W pozie wyjściowej ręka jest w bok, więc oś Z dłoni to potem przód."""
    m.bone("hand.r")
    m.rod((-0.83, 0.97, -0.16), (-0.83, 0.97, 0.52), 0.065, "white", sides=8)
    m.rod((-0.83, 0.97, 0.34), (-0.83, 0.97, 0.42), 0.069, "red", sides=8)
    m.rod((-0.83, 0.97, 0.515), (-0.83, 0.97, 0.525), 0.038, "grey_dark", sides=6)
