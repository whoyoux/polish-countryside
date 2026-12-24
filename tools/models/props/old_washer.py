"""Pralka wirnikowa z wyżymaczką. Prała jeszcze pieluchy sołtysa. Bryła 0,7 na 0,65, wysoka na 0,85."""


def build(m):
    for x in (-0.24, 0.24):
        for z in (-0.2, 0.2):
            m.rod((x * 1.1, 0, z * 1.1), (x, 0.16, z), 0.03, "metal_dark", sides=4)
    m.lathe([(0.29, 0), (0.33, 0.05), (0.33, 0.56), (0.35, 0.58), (0.35, 0.63), (0.31, 0.64), (0.3, 0.5)], (0, 0.13, 0), "white", sides=12)
    m.lathe([(0.335, 0), (0.335, 0.1)], (0, 0.3, 0), "can_blue", sides=12, caps=False)
    m.loft([(0, 0.305, 0.305, 0), (0.01, 0.305, 0.305, 0)], (0, 0.68, 0), "denim", sides=10)
    # Mydliny, wieko zsunięte na bok i skarpeta w wyżymaczce.
    for x, z, size in ((-0.1, 0.1, 0.18), (0.08, 0.05, 0.14), (-0.02, -0.1, 0.16)):
        m.ball((size, size * 0.7, size), (x, 0.66, z), "white", sides=6, rings=3)
    m.lathe([(0.32, 0), (0.29, 0.04), (0.05, 0.05), (0.05, 0.09)], (0.3, 0.3, 0.27), "metal_light", sides=10, turn=(72, 44, 0))
    m.box((0.08, 0.34, 0.08), (-0.27, 0.72, -0.18), "grey_dark", bevel=0)
    m.box((0.08, 0.34, 0.08), (0.27, 0.72, -0.18), "grey_dark", bevel=0)
    for y in (0.9, 1.01):
        m.rod((-0.25, y, -0.18), (0.25, y, -0.18), 0.05, "beige", sides=7)
    m.tube([(0.3, 0.96, -0.18), (0.42, 0.96, -0.18), (0.42, 0.82, -0.18), (0.5, 0.82, -0.18)], 0.02, "metal_light", sides=4)
    m.box((0.12, 0.3, 0.03), (0.02, 0.72, -0.1), "can_red", bevel=0, turn=(18, 0, 4))
    m.box((0.06, 0.09, 0.05), (0.0, 0.5, 0.33), "black", bevel=0)
    m.tube([(0.1, 0.2, -0.32), (0.25, 0.06, -0.42), (0.1, 0.03, -0.5), (-0.1, 0.03, -0.44)], 0.018, "black", sides=4)
