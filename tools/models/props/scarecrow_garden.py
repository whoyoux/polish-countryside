"""Strach na wróble w ortalionie po szwagrze. Działa też na dzielnicowego."""


def build(m):
    m.rod((0, 0, 0), (0, 1.5, 0), 0.05, "wood_dark", sides=5)
    m.rod((-0.78, 1.18, 0), (0.78, 1.24, 0), 0.04, "wood_dark", sides=5)
    # Bluza z paskami i zamkiem.
    m.loft([(0, 0.27, 0.16, 0), (0.12, 0.29, 0.18, 0), (0.45, 0.26, 0.17, 0), (0.6, 0.13, 0.11, 0)], (0, 0.74, 0), "shell_teal", sides=9, square=0.2)
    m.loft([(0, 0.3, 0.19, 0), (0.1, 0.29, 0.185, 0)], (0, 0.95, 0), "shell_pink", sides=9, square=0.2, caps=False)
    m.box((0.03, 0.42, 0.02), (0, 0.8, 0.175), "white", bevel=0)
    for side in (-1, 1):
        m.tube([(side * 0.2, 1.22, 0), (side * 0.45, 1.2, 0), (side * 0.68, 1.16, 0)], [0.12, 0.1, 0.12], "shell_teal", sides=6)
        m.tube([(side * 0.4, 1.2, 0), (side * 0.5, 1.19, 0)], 0.108, "yellow_bright", sides=6)
        # Rękawice robocze i słoma z rękawów.
        m.ball((0.17, 0.2, 0.09), (side * 0.78, 1.06, 0), "can_orange", sides=6, rings=3)
        for k in (-1, 0, 1):
            m.rod((side * 0.12, 0.78, 0), (side * (0.12 + 0.07 * k), 0.5 - 0.04 * abs(k), 0.05 * k), 0.022, "straw", sides=3)
    # Głowa z worka po ziemniakach.
    m.ball((0.36, 0.4, 0.34), (0, 1.36, 0), "khaki", sides=8, rings=5, wobble=0.03)
    for side in (-1, 1):
        for turn in (45, -45):
            m.box((0.1, 0.022, 0.012), (side * 0.075, 1.6, 0.163), "black", bevel=0, turn=(0, 0, turn))
    m.tube([(-0.09, 1.49, 0.158), (0, 1.455, 0.172), (0.1, 1.51, 0.158)], 0.012, "black", sides=3)
    m.cylinder(0.035, 0.16, (0, 1.545, 0.15), "can_orange", top=0.0, sides=5, bevel=0, turn=(90, 0, 0))
    # Czapka z daszkiem na bakier i wróbel, który się nie boi.
    m.lathe([(0.2, 0), (0.19, 0.09), (0.1, 0.16), (0, 0.17)], (0, 1.67, -0.01), "can_red", sides=8)
    m.box((0.24, 0.03, 0.18), (0.05, 1.68, 0.24), "can_red", bevel=0, turn=(10, 14, 0))
    with m.at((-0.55, 1.24, 0), (0, 30, 0)):
        m.ball((0.12, 0.13, 0.2), (0, 0.02, 0), "wood", sides=6, rings=4, turn=(-20, 0, 0))
        m.ball((0.11, 0.11, 0.11), (0, 0.12, 0.07), "dog_dark", sides=6, rings=4)
        m.box((0.03, 0.03, 0.05), (0, 0.16, 0.14), "yellow", bevel=0)
        m.box((0.06, 0.02, 0.12), (0, 0.06, -0.13), "dog_dark", bevel=0, turn=(18, 0, 0))
