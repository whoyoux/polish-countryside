"""Świeczka w słoiku po ogórkach, na czas awarii prądu."""


def build(m):
    m.cylinder(0.035, 0.1, (0, 0.01, 0), "cream", sides=8, bevel=0.006)
    m.ball((0.05, 0.03, 0.05), (0.02, 0.095, 0.01), "cream", sides=6, rings=3)
    m.rod((0, 0.1, 0), (0, 0.125, 0), 0.004, "black", sides=4)
    m.cylinder(0.062, 0.012, (0, 0, 0), "metal_light", sides=10, bevel=0)
    m.part = "LightFlame"
    m.lathe([(0.004, 0), (0.017, 0.022), (0.012, 0.045), (0, 0.075)], (0, 0.12, 0), "light_warm", sides=7)
    m.part = "Glass"
    m.lathe([(0.06, 0), (0.06, 0.15), (0.05, 0.17), (0.05, 0.2)], (0, 0.012, 0), "bottle_clear", sides=10)
