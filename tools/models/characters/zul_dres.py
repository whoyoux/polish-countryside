"""Gracz 1, dres: ortalion z bazaru, czeski piłkarz na głowie, złoty łańcuch i białe adidasy bez marki."""

import people


def build(m):
    people.body(m, top="shell_teal", legs="shell_teal", shoes="white")
    # Góra bluzy z innego koloru, jak to w ortalionie. Rękawy zostają morskie.
    m.chain("y", people.SPINE)
    m.loft([people.torso("slim", y, out) for y, out in ((0.86, 0.004), (0.88, 0.018), (1.06, 0.018), (1.18, 0.018), (1.26, 0.01))], (0, 0, 0), "shell_pink", sides=14,
           square=people.SQUARE)
    m.loft([people.torso("slim", y, out) for y, out in ((0.81, 0.004), (0.815, 0.022), (0.875, 0.022), (0.88, 0.004))], (0, 0, 0), "white", sides=14, square=people.SQUARE)
    m.chain("y", people.HEM + people.SPINE[1:])
    m.loft([people.torso("slim", y, out) for y, out in ((0.355, 0.0), (0.36, 0.04), (0.42, 0.04), (0.5, 0.03), (0.505, 0.004))], (0, 0, 0), "shell_pink", sides=14, square=people.SQUARE)
    m.chain("y", people.SPINE)
    m.shell([people.torso("slim", y, 0.03) for y in (0.5, 0.72, 0.9, 0.99, 1.08)], (0, 0, 0), "white", arc=(-3, 3), sides=1, depth=0.03, square=people.SQUARE)
    people.stripes(m, "white")
    people.head(m, brows="hair_sandy", mood=10, nose=(0.16, 0.14, 0.17), nose_color="skin_red", lift=(-0.055, -0.075))
    people.hair(m, "hair_blond", bottom=1.34)
    people.mullet(m, "hair_blond")
    people.mustache(m, "hair_blond")
    _chain(m)


def _chain(m):
    m.chain("y", people.SPINE)
    surface = people.on_torso("slim", 0.045)
    points = [people.spot(surface, height, angle)[0] for height, angle in ((1.22, -52), (1.11, -34), (1.02, -14), (0.99, 0), (1.02, 14), (1.11, 34), (1.22, 52))]
    m.tube(points, 0.024, "gold", sides=5)
    x, y, z = points[3]
    m.cylinder(0.065, 0.025, (x, y - 0.06, z), "gold", sides=8, bevel=0, turn=(90, 0, 0))
