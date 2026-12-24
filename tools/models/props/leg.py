"""Noga gracza widziana własnymi oczami przy kopniaku: wielki but i nogawka. But stoi na zerze, czubkiem w +Z."""


def build(m):
    # Nogawka rozszerza się ku górze i kończy zgniecionym mankietem.
    m.part = "Leg"
    m.loft([(0, 0.125, 0.135, 0.0), (0.05, 0.14, 0.15, 0.0), (0.11, 0.128, 0.138, 0.0), (0.5, 0.145, 0.155, -0.02), (0.95, 0.175, 0.185, -0.05)],
           (0, 0.2, -0.05), "tint", sides=10, square=0.15)
    m.part = "Shoe"
    m.loft([(0, 0.135, 0.26, 0.05), (0.07, 0.15, 0.275, 0.05), (0.13, 0.145, 0.25, 0.035), (0.2, 0.12, 0.15, -0.04), (0.28, 0.105, 0.115, -0.05)],
           (0, 0.05, 0.0), "tint", sides=12, square=0.25)
    m.part = "Sole"
    m.loft([(0, 0.145, 0.275, 0.05), (0.055, 0.158, 0.29, 0.05)], (0, 0, 0), "trousers", sides=12, square=0.25)
    # Bieżnik: jedna guma już odpadła.
    for z, wide in ((0.24, 0.17), (0.15, 0.22), (-0.02, 0.2), (-0.11, 0.17)):
        m.box((wide, 0.02, 0.045), (0, -0.016, z), "black", bevel=0)
    m.part = "Laces"
    for i in range(3):
        y, z = 0.215 - i * 0.026, 0.09 + i * 0.05
        m.rod((-0.065, y, z), (0.065, y + 0.008, z), 0.012, "white", sides=5)
    m.tube([(0.0, 0.235, 0.075), (0.06, 0.262, 0.1), (0.075, 0.225, 0.14)], 0.01, "white", sides=5)
    m.tube([(0.0, 0.235, 0.075), (-0.055, 0.255, 0.105), (-0.09, 0.205, 0.13)], 0.01, "white", sides=5)
