"""Kibic Orła: biało-czerwona czapka, szalik na każdą pogodę, bluza klubowa i herb wycięty z serwety."""

import people


def build(m):
    people.body(m, top="can_red", legs="denim_dark", shoes="white", build="stout", sleeves="white")
    m.chain("y", people.HEM + people.SPINE[1:])
    m.loft([people.torso("stout", y, out) for y, out in ((0.35, 0.0), (0.355, 0.03), (0.42, 0.03), (0.43, 0.0))], (0, 0, 0), "white", sides=14, square=people.SQUARE)
    people.scarf(m, "white", build="stout")
    # Pasy na wiszącym końcu szalika i na pętli z tyłu.
    m.bone("chest")
    for low in (0.8, 0.92):
        m.shell([people.torso("stout", y, 0.118) for y in (low, low + 0.06)], (0, 0, 0), "can_red", arc=(16, 40), sides=2, depth=0.02, square=people.SQUARE)
    for start in range(0, 360, 60):
        m.shell([people.torso("stout", y, out) for y, out in ((1.09, 0.1), (1.17, 0.145), (1.24, 0.11))], (0, 0, 0), "can_red", arc=(start, start + 26), sides=2, depth=0.02, square=people.SQUARE)
    surface = people.on_torso("stout", 0.012)
    people.stud(m, surface, 0.86, -32, (0.19, 0.21, 0.03), "white", sides=6)
    people.stud(m, people.on_torso("stout", 0.026), 0.87, -32, (0.1, 0.1, 0.03), "gold", sides=5)
    people.head(m, brows="hair_brown", mood=12, look="happy", nose=(0.18, 0.15, 0.18), nose_color="skin_red")
    people.hair(m, "hair_brown", hat=True)
    people.mustache(m, "hair_brown")
    people.beanie(m, "can_red", cuff="white")
    m.bone("head")
    m.ball((0.2, 0.2, 0.2), (0, 2.24, -0.15), "white", sides=8, rings=5)
