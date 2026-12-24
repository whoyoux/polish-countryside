"""Latarnia wieszana na słupie: wysięgnik i oprawa jak ze starej drogi. Początek układu to mocowanie do słupa, lampa wystaje w +Z."""


def build(m):
    for y in (0.0, 0.5):
        m.box((0.36, 0.07, 0.36), (0, y, 0), "metal_dark", bevel=0.01)
    m.tube([(0, 0.02, 0.12), (0, 0.42, 0.5), (0, 0.72, 1.1), (0, 0.82, 1.7)], 0.035, "metal", sides=6)
    m.rod((0, 0.52, 0.12), (0, 0.6, 0.86), 0.018, "metal_dark", sides=4, caps=False)
    # Oprawa: blaszany grzbiet i klosz od spodu.
    with m.at((0, 0.8, 1.95), (-6, 0, 0)):
        m.box((0.3, 0.14, 0.78), (0, 0.02, 0), "metal_light", bevel=0.03, top=(0.55, 0.8))
        m.part = "LightLamp"
        m.ball((0.24, 0.16, 0.6), (0, -0.06, 0), "light_warm", sides=8, rings=4)
