"""Gracz 2, waciak: pikowana kurtka, uszanka z klapami na boki przez cały rok, szalik i walonki."""

import people

BUILD = "stout"


def build(m):
    people.body(m, top="quilt", legs="cloth_grey", shoes="wood_dark", build=BUILD, footwear="boots")
    people.padded(m, "quilt", build=BUILD, buttons="wood_dark")
    people.scarf(m, "teal", build=BUILD)
    people.head(m, brows="hair_brown", mood=-6, look="sleepy", nose=(0.22, 0.19, 0.2), nose_color="skin_red")
    people.hair(m, "hair_brown", bottom=1.4, hat=True)
    # Osobna część, bo gra zdejmuje ją, gdy gracz ma na głowie coś innego (Wardrobe).
    m.part = "Hat"
    people.ushanka(m, "khaki", "fur")
    m.part = "Body"
    people.stubble(m, "hair_brown")
    m.bone("head")
    # Szeroki uśmiech z jednym zębem.
    m.tube([(-0.13, 1.35, 0.355), (-0.06, 1.315, 0.37), (0.05, 1.31, 0.37), (0.13, 1.35, 0.355)], [0.018, 0.034, 0.034, 0.018], "wine", sides=6)
    m.box((0.04, 0.045, 0.03), (0.035, 1.3, 0.385), "white", bevel=0)
