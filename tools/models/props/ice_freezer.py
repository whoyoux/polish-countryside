"""Zamrażarka na lody. Jedna szyba odsunięta, bo ktoś nie mógł się zdecydować. Na przedniej ściance jest miejsce na napis."""


def build(m):
    m.box((1.4, 0.1, 0.6), (0, 0, 0), "grey_dark", bevel=0)
    m.box((1.5, 0.72, 0.7), (0, 0.08, 0), "white", bevel=0.04)
    m.box((1.36, 0.07, 0.012), (0, 0.16, 0.35), "blue_bright", bevel=0)
    m.box((1.36, 0.03, 0.012), (0, 0.25, 0.35), "pink_bright", bevel=0)
    # Obramowanie otworu i ciemne dno.
    for z in (-0.32, 0.32):
        m.box((1.5, 0.09, 0.07), (0, 0.8, z), "metal_light", bevel=0.012)
    for x in (-0.715, 0.715):
        m.box((0.07, 0.09, 0.57), (x, 0.8, 0), "metal_light", bevel=0)
    m.tile((1.36, 0.57), (0, 0.804, 0), "light_cold", tone=0.3)
    # Rożki, patyki i kubki w środku.
    colors = ("pink_bright", "yellow_bright", "bread", "sky", "red_bright", "lime")
    for i in range(6):
        for j in range(2):
            x, z = -0.55 + i * 0.22, -0.13 + j * 0.27
            turn = (0, m.random.uniform(-14, 14), 0)
            m.box((0.17, 0.05 + 0.02 * ((i + j) % 2), 0.2), (x, 0.805, z), colors[(i * 2 + j) % 6], bevel=0.008, turn=turn)
    for x, y in ((-0.02, 0.885), (0.03, 0.9)):
        m.box((0.7, 0.012, 0.03), (x - 0.33, y, 0.27), "metal", bevel=0)
        m.box((0.7, 0.012, 0.03), (x - 0.33, y, -0.27), "metal", bevel=0)
    m.part = "Glass"
    m.box((0.7, 0.012, 0.56), (-0.35, 0.885, 0), "blue_light", bevel=0)
    m.box((0.7, 0.012, 0.56), (-0.29, 0.9, 0), "blue_light", bevel=0)
