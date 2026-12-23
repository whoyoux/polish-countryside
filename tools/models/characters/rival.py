"""Mietek Szybki: broda, czapka, każdy but z innej pary i reklamówka pełna puszek na plecach."""

import people


def build(m):
    people.body(m, top="white", legs="trousers_brown", shoes=("white", "orange"), sleeves="parka")
    m.chain("y", people.SPINE)
    for height in (0.52, 0.64, 0.76, 0.88, 1.0):
        m.shell([people.torso("slim", height + step, 0.012) for step in (-0.025, 0.025)], (0, 0, 0), "navy", arc=(-50, 50), sides=6, depth=0.02, square=people.SQUARE)
    people.jacket(m, "parka", gap=24, out=0.045, open_to=0.9)
    people.stud(m, people.on_torso("slim", 0.05), 0.55, 48, (0.17, 0.16, 0.03), "yellow", square=0.7)
    people.head(m, brows="beard_grey", mood=4, nose=(0.2, 0.17, 0.19), nose_color="skin_red", lift=(-0.01, 0.015))
    people.hair(m, "beard_grey", hat=True)
    people.beard(m, "beard_grey")
    people.beanie(m, "beanie")
    _bag(m)


def _bag(m):
    """Reklamówka z uszami na ramieniu. Na plecach nie lata w biegu na wszystkie strony."""
    m.bone("chest")
    m.loft([(0.42, 0.2, 0.12, 0), (0.46, 0.31, 0.2, 0), (0.62, 0.36, 0.23, 0), (0.82, 0.33, 0.2, 0), (0.96, 0.29, 0.16, 0), (0.97, 0.24, 0.12, 0)],
           (0.12, 0, -0.44), "plastic_bag", sides=12, square=0.3)
    m.loft([(0.6, 0.365, 0.236, 0), (0.7, 0.355, 0.226, 0)], (0.12, 0, -0.44), "blue", sides=12, square=0.3)
    for x, y, z, tilt, turn, color in ((-0.06, 0.9, -0.42, 0, 14, "red"), (0.12, 0.93, -0.48, -12, -4, "green"), (0.3, 0.9, -0.42, 6, -18, "orange"), (0.05, 0.86, -0.36, 0, 5, "blue_light")):
        m.lathe([(0.075, 0), (0.08, 0.02), (0.08, 0.17)], (x, y, z), color, sides=8, turn=(tilt, 0, turn))
        m.lathe([(0.08, 0.17), (0.062, 0.2)], (x, y, z), "metal_light", sides=8, turn=(tilt, 0, turn))
    for start, height in ((0.02, 0.06), (0.24, 0.0)):
        m.tube([(start, 0.93, -0.3), (0.16 + height, 1.12, -0.25), (0.2 + height, 1.27, -0.04), (0.2 + height * 0.6, 1.16, 0.2), (0.24, 0.98, 0.3), (0.31, 0.8, 0.22), (0.36, 0.72, 0.0), (0.34, 0.7, -0.26)],
               0.026, "plastic_bag", sides=5)
