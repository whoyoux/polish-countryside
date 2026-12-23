"""Pani Magda, sklepowa: rude włosy w koku z wetkniętym ołówkiem, czerwona bluza i biały fartuch."""

import people


def build(m):
    people.body(m, top="red", legs="navy", shoes="white", build="stout")
    people.head(m, brows="hair_red")
    people.smile(m, "red")
    people.hair(m, "hair_red")
    people.bun(m, "hair_red")
    people.apron(m, "white", build="stout")

    m.bone("head")
    for side in (1, -1):
        m.ball((0.08, 0.1, 0.08), (side * 0.5, 1.42, 0.0), "gold", sides=6, rings=4)
    # Ołówek do liczenia na zeszycie.
    m.rod((-0.36, 2.21, 0.06), (0.3, 2.35, 0.02), 0.03, "yellow")
    m.rod((0.3, 2.35, 0.02), (0.37, 2.365, 0.016), 0.03, "bread", top=0.008)
    m.rod((-0.42, 2.197, 0.064), (-0.36, 2.21, 0.06), 0.032, "pink")
