"""Dwa metry polnej drogi szerokiej na trzy, wzdłuż Z: koleiny i kępki trawy pośrodku. Kolejne kawałki pasują do siebie."""


def build(m):
    with m.shade(-0.6, 0.4), m.at((0, 0.012, 0), (-90, 0, 0)):
        m.flat([(-1.5, -1), (1.5, -1), (1.62, -0.45), (1.44, 0.1), (1.58, 0.6), (1.5, 1), (-1.5, 1), (-1.4, 0.45), (-1.6, -0.1), (-1.46, -0.6)], (0, 0, 0), "dirt")
    for x in (-0.75, 0.75):
        m.tile((0.42, 2.0), (x, 0.018, 0), "dirt", tone=0.38)
    for x, z, turn in ((0.12, -0.55, 0), (-0.16, -0.2, 60), (1.5, 0.75, 20)):
        for lean in (-24, 0, 24):
            m.box((0.07, 0.2, 0.03), (x + lean * 0.002, 0, z), "grass", bevel=0, turn=(6, turn, lean), top=(0.1, 1))
