"""Strach na wróble w starym garniturze, z puszkami na sznurku. Wróble go lubią."""


def build(m):
    m.rod((0, 0, 0), (0, 1.9, 0), 0.05, "wood_grey", sides=5)
    m.rod((-0.95, 1.42, 0), (0.95, 1.5, 0), 0.04, "wood_grey", sides=5)
    # Marynarka, koszula i krawat z dożynek.
    m.loft([(0, 0.36, 0.24, 0), (0.35, 0.27, 0.19, 0), (0.75, 0.32, 0.2, 0)], (0, 0.78, 0), "navy", sides=8)
    m.flat([(-0.11, 0.74), (0.11, 0.74), (0, 0.32)], (0, 0.78, 0.2), "white")
    m.flat([(-0.03, 0.7), (0.03, 0.7), (0.05, 0.42), (0, 0.36), (-0.05, 0.42)], (0, 0.78, 0.21), "red_bright")
    for side in (-1, 1):
        m.rod((side * 0.2, 1.43, 0), (side * 0.72, 1.46 + side * 0.02, 0), 0.13, "navy", sides=6, top=0.11)
        for i in range(4):
            m.rod((side * 0.7, 1.46, 0), (side * (0.98 + 0.04 * (i % 2)), 1.32 + i * 0.09, -0.12 + i * 0.08), 0.02, "straw", sides=3, top=0.006, caps=False)
    m.box((0.18, 0.16, 0.02), (-0.18, 0.86, 0.225), "wine", bevel=0, turn=(0, 0, 8))
    for i in range(7):
        x = -0.27 + i * 0.09
        m.rod((x, 0.82, 0.05), (x * 1.3, 0.55 + 0.05 * (i % 3), 0.08), 0.022, "straw", sides=3, top=0.005, caps=False)
    # Głowa z worka i kapelusz.
    m.ball((0.42, 0.46, 0.4), (0, 1.56, 0), "beige", sides=8, rings=5, wobble=0.05)
    for x in (-0.09, 0.09):
        m.flat([(-0.035, 0), (0, -0.035), (0.035, 0), (0, 0.035)], (x, 1.84, 0.205), "black")
    m.flat([(-0.12, 0), (-0.06, -0.05), (0.06, -0.05), (0.13, 0.01), (0.05, -0.02), (-0.05, -0.02)], (0, 1.71, 0.2), "black")
    m.lathe([(0.4, 0), (0.38, 0.03), (0.2, 0.05), (0.18, 0.26), (0, 0.3)], (0, 1.93, 0), "wood", sides=9, turn=(-6, 0, 7))
    # Puszki na sznurku brzęczą, gdy zawieje.
    for x, color, low in ((-0.78, "can_yellow", 0.92), (-0.6, "can_blue", 1.05), (0.72, "can_red", 0.96)):
        m.rod((x, 1.45, 0), (x, low + 0.16, 0), 0.008, "white", sides=3, caps=False)
        m.lathe([(0.045, 0), (0.05, 0.02), (0.05, 0.14), (0.04, 0.16)], (x, low, 0), color, sides=7)
