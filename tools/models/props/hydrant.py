"""Hydrant przy drodze: czerwony, krzywy i od lat pod opieką psów."""


def build(m):
    m.cylinder(0.26, 0.06, (0, 0, 0), "concrete", top=0.23, sides=8, bevel=0)
    with m.at((0, 0, 0), (0, 0, 3)):
        m.lathe([(0.15, 0.04), (0.15, 0.1), (0.1, 0.12), (0.095, 0.62), (0.13, 0.65), (0.13, 0.82), (0.1, 0.92), (0, 0.97)], (0, 0, 0), "red_bright", sides=10)
        m.box((0.07, 0.07, 0.07), (0, 0.95, 0), "red_bright", bevel=0.01)
        for side in (-1, 1):
            m.lathe([(0.055, 0), (0.055, 0.1), (0.075, 0.1), (0.075, 0.16), (0.04, 0.18)], (side * 0.09, 0.73, 0), "metal_light" if side < 0 else "red", sides=8, turn=(0, 0, -side * 90))
        m.lathe([(0.075, 0), (0.075, 0.06), (0.05, 0.09)], (0, 0.73, 0.1), "metal_light", sides=8, turn=(90, 0, 0))
        # Biały pasek, żeby strażacy go znaleźli.
        m.lathe([(0.103, 0.42), (0.103, 0.54)], (0, 0, 0), "white", sides=10, caps=False)
        m.tube([(0.24, 0.68, 0.02), (0.27, 0.56, 0.05), (0.2, 0.44, 0.09), (0.09, 0.4, 0.08)], 0.01, "metal_dark", sides=3)
    for x, z, size in ((0.3, 0.1, 0.14), (-0.27, 0.16, 0.18), (-0.1, -0.3, 0.16)):
        for lean in (-1, 0, 1):
            m.rod((x + lean * 0.03, 0, z), (x + lean * 0.09, size, z + lean * 0.03), 0.018, "grass", sides=3, top=0)
