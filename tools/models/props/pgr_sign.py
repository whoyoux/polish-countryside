"""Szyld PGR z zardzewiałym kłosem. Wisi na ogrodzeniu, przodem do +Z. Napisy gra kładzie w (0, 1.5, 0.04) i (0, 1.12, 0.04)."""


def build(m):
    m.box((2.7, 0.95, 0.05), (0, 0.88, 0), "white", bevel=0)
    m.ring((2.8, 1.05), 0.06, 0.08, (0, 0.83, 0), "rust")
    for x in (-1.1, 1.1):
        m.rod((x, 0, -0.03), (x, 1.9, -0.03), 0.035, "metal", sides=5)
    for x, y, tall in ((-0.9, 1.78, 0.3), (0.6, 1.78, 0.4), (1.2, 1.78, 0.22)):
        m.prism([(-0.05, 0), (0.06, 0), (0.01, -tall)], 0.01, (x, y, 0.03), "rust")
    # Kłos w zębatce, na szczycie.
    m.lathe([(0.26, 0), (0.26, 0.05)], (0, 2.05, -0.02), "metal_dark", sides=10, turn=(90, 0, 0))
    m.rod((0, 1.85, 0.06), (0, 2.25, 0.06), 0.015, "gold", sides=3)
    for i in range(4):
        for side in (-1, 1):
            m.ball((0.07, 0.13, 0.05), (side * 0.05, 1.96 + i * 0.08, 0.06), "gold", sides=4, rings=3, turn=(0, 0, side * -32))
