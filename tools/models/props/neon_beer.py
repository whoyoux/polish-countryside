"""Neon z kuflem na boku sklepu. Wisi na dwóch prętach, tło jest po obu stronach takie samo. Ściana jest z tyłu (-Z), środek układu to dół tablicy."""


def build(m):
    m.box((0.14, 1.25, 0.95), (0, 0, 0.62), "navy", bevel=0.02)
    for y in (0.2, 1.05):
        m.rod((0, y, 0), (0, y, 0.2), 0.02, "metal_dark", sides=5, caps=False)
    for side in (-1, 1):
        x = side * 0.09
        # Kufel z uchem, piana i trzy pręgi.
        m.part = "LightMug"
        m.tube([(x, 0.62, 0.36), (x, 0.2, 0.4), (x, 0.2, 0.78), (x, 0.62, 0.82)], 0.02, "yellow_bright", sides=5)
        m.tube([(x, 0.56, 0.84), (x, 0.55, 0.98), (x, 0.3, 0.97), (x, 0.28, 0.82)], 0.018, "yellow_bright", sides=5)
        for z in (0.5, 0.59, 0.68):
            m.rod((x, 0.28, z), (x, 0.52, z), 0.014, "can_orange", sides=4)
        m.part = "LightFoam"
        m.tube([(x, 0.64, 0.33), (x, 0.74, 0.4), (x, 0.7, 0.5), (x, 0.78, 0.59), (x, 0.7, 0.68), (x, 0.74, 0.78), (x, 0.64, 0.85)], 0.022, "white", sides=5)
    m.part = "Body"
