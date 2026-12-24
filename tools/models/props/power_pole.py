"""Żelbetowy słup z otworami, poprzeczka na 7 metrach i dwa izolatory. Druty zaczepia props/power_wire."""


def build(m):
    # Dwie nogi połączone szczeblami, bo taki słup jest pełen dziur.
    for side in (-1, 1):
        m.box((0.2, 7.5, 0.09), (0, 0, side * 0.1), "concrete", bevel=0.012, top=(0.75, 0.8))
    for i in range(9):
        m.box((0.13, 0.34, 0.14), (0, 0.05 + i * 0.9, 0), "concrete", bevel=0)
    m.box((0.3, 0.25, 0.42), (0, 0, 0), "stone", bevel=0.02, top=(0.85, 0.85))
    m.box((0.1, 0.1, 1.9), (0.1, 6.92, 0), "metal", bevel=0)
    for side in (-1, 1):
        m.rod((0.1, 6.94, side * 0.62), (0.08, 6.5, side * 0.1), 0.018, "metal", sides=4, caps=False)
        m.rod((0.1, 7.0, side * 0.8), (0.1, 7.08, side * 0.8), 0.02, "metal_dark", sides=4, caps=False)
        m.lathe([(0.03, 0), (0.065, 0.02), (0.04, 0.05), (0.06, 0.08), (0.03, 0.12)], (0.1, 7.05, side * 0.8), "white", sides=6)
    # Tabliczka z ostrzeżeniem i ogłoszenie, które już nikogo nie dotyczy.
    m.box((0.02, 0.26, 0.2), (0.11, 2.1, 0), "yellow_bright", bevel=0, turn=(0, 0, 1))
    with m.at((0.125, 2.23, 0), (0, 90, 0)):
        m.flat([(0.02, 0.1), (-0.05, -0.02), (0, -0.02), (-0.02, -0.1), (0.05, 0.02), (0, 0.02)], (0, 0, 0), "red_bright")
        m.flat([(-0.09, -0.62), (0.08, -0.6), (0.07, -0.86), (0.02, -0.84), (-0.1, -0.88)], (0, 0, -0.005), "white")
