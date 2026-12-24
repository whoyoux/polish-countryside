"""Plakat na dożynki: snopek, wstęga i chleb. Zwisa z niego jeden róg. Napisy kładzie gra, środek plakatu to (0, 0.55, 0)."""


def build(m):
    m.box((0.8, 1.1, 0.012), (0, 0, 0), "white", bevel=0)
    m.tile((0.8, 0.22), (0, 0.99, 0.009), "red", tone=0.7, turn=(90, 0, 0))
    m.tile((0.72, 0.5), (0, 0.28, 0.008), "yellow_bright", tone=0.9, turn=(90, 0, 0))
    m.flat([(-0.36, 0.0), (0.36, 0.0), (0.36, 0.07), (0.1, 0.13), (-0.15, 0.08), (-0.36, 0.12)], (0, 0.03, 0.01), "can_green")
    # Snopek z kłosami.
    for i in range(7):
        lean = (i - 3) * 0.045
        m.flat([(lean * 0.4 - 0.012, 0.06), (lean * 0.4 + 0.012, 0.06), (lean * 1.5 + 0.014, 0.36), (lean * 1.5 - 0.014, 0.36)], (0, 0.02, 0.012), "wood_light")
        m.flat([(lean * 1.5 - 0.03, 0.34), (lean * 1.6, 0.3), (lean * 1.5 + 0.03, 0.34), (lean * 1.7, 0.48)], (0, 0.02, 0.014), "mustard_dark" if i % 2 else "can_orange")
    m.flat([(-0.09, 0.17), (0.09, 0.17), (0.08, 0.22), (-0.08, 0.22)], (0, 0.02, 0.016), "can_red")
    # Taśma klejąca w rogach.
    for x, y, turn in ((-0.36, 1.04, 45), (0.36, 1.04, -45), (-0.36, 0.08, -45)):
        with m.at((x, y, 0.017), (0, 0, turn)):
            m.tile((0.16, 0.05), (0, 0, 0), "beige", tone=0.9, turn=(90, 0, 0))
