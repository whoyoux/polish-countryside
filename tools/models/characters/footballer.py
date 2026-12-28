"""Napastnik Orła: czerwona koszulka z siódemką, wąs i papieros na drugą połowę."""

import people

SEVEN = [(0.0, 0.13, 0.24, 0.055, 0), (0.035, 0.0, 0.055, 0.27, 24)]


def build(m):
    people.body(m, top="can_red", legs="skin", shoes="black")
    people.football_kit(m, shorts="white", socks="can_red", trim="white", number=SEVEN)
    people.head(m, brows="hair_brown", mood=-6, nose=(0.17, 0.15, 0.18))
    people.hair(m, "hair_brown")
    people.mustache(m, "hair_brown")
    m.bone("head")
    m.rod((0.12, 1.335, 0.38), (0.2, 1.32, 0.52), 0.017, "white", sides=5)
    m.rod((0.2, 1.32, 0.52), (0.206, 1.319, 0.535), 0.019, "orange", sides=5)
