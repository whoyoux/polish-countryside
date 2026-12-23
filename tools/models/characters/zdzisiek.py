"""Pan Zdzisiek, gospodarz na jutro: ciężkie powieki, kaszkiet, kłos w zębach i ogrodniczki naprawione sznurkiem."""

import people


def build(m):
    people.body(m, top="denim", legs="denim_dark", shoes="green_dark", footwear="boots")
    people.dungarees(m, "denim_dark", straps=(False, True), pocket="denim_dark")
    people.rope_belt(m)
    _rope_strap(m)
    people.head(m, brows="hair_sandy", mood=-10, look="sleepy", nose=(0.19, 0.16, 0.18))
    people.stubble(m, "hair_sandy")
    people.hair(m, "hair_sandy", hat=True)
    people.flat_cap(m, "cap_olive")
    _straw(m)
    # Spodnie też są po naprawie.
    m.chain("y", people.HEM + people.SPINE[1:])
    people.stud(m, people.on_torso("slim", 0.03), 0.52, -30, (0.17, 0.15, 0.03), "red", square=0.7)


def _rope_strap(m):
    """Sznurek zamiast urwanej szelki."""
    m.chain("y", people.SPINE)
    surface = people.on_torso("slim", 0.035)
    points = [people.spot(surface, height, angle)[0] for height, angle in ((0.96, 24), (1.06, 26), (1.16, 30), (1.24, 36))]
    m.tube(points, 0.026, "straw", sides=6)
    x, y, z = points[0]
    m.ball((0.09, 0.08, 0.08), (x, y - 0.04, z), "straw", sides=6, rings=4)
    m.tube([(x, y, z + 0.01), (x + 0.05, y - 0.08, z + 0.02)], [0.02, 0.022], "straw", sides=5)


def _straw(m):
    m.bone("head")
    m.tube([(0.06, 1.33, 0.38), (0.16, 1.34, 0.52), (0.27, 1.37, 0.62)], 0.014, "straw", sides=5)
    m.ball((0.07, 0.2, 0.07), (0.25, 1.36, 0.6), "yellow", sides=6, rings=5, turn=(40, 0, -58))
    m.tube([(-0.06, 1.33, 0.4), (0.02, 1.325, 0.41), (0.09, 1.335, 0.4)], [0.012, 0.02, 0.012], "skin_red", sides=6)
